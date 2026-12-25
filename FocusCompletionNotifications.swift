import Foundation

#if FOCUS_WIDGET_EXTENSION
// A LiveActivityIntent executes in the application process. The extension
// target never asks permission or manages a local-only notification store.
@MainActor
enum FocusCompletionNotificationCoordinator {
    @discardableResult
    static func reconcile() -> Task<Void, Never> { Task {} }
    @discardableResult
    static func finish(sessionID: UUID) -> Task<Void, Never> { Task {} }
}
#else
import SwiftUI
import Combine
import UIKit
import UserNotifications

enum FocusCompletionNotificationAuthorization: Equatable {
    case unknown, notDetermined, denied, allowed, quiet, unavailable
    var canSchedule: Bool { self == .allowed || self == .quiet }
}

/// This application-process manager uses the same persisted timer owner as
/// LiveActivityIntent. It never starts a timer, edits records, or requests
/// notification permission except from the explicit settings action.
@MainActor
final class FocusCompletionNotificationManager: ObservableObject {
    static let shared = FocusCompletionNotificationManager()
    private let queue = FocusActivitySerialQueue()
    private var refreshTask: Task<Void, Never>?
    private var refreshGeneration: UInt64 = 0
    private let defaults = UserDefaults.standard
    private let planKey = "focusclock.reminder.plan"
    private var inMemoryTerminals: [UUID] = []
    private var systemSoundAllowed = false
    private var foregroundSoundWindow = FocusForegroundSoundWindow()

    @Published private(set) var authorization: FocusCompletionNotificationAuthorization = .unknown
    @Published private(set) var schedulingIssue = false

    private var inAppProcess: Bool { Bundle.main.bundleURL.pathExtension != "appex" }

    private func updateAuthorization(_ settings: UNNotificationSettings) {
        systemSoundAllowed = settings.soundSetting == .enabled
        let state: FocusCompletionNotificationAuthorization
        switch settings.authorizationStatus {
        case .notDetermined: state = .notDetermined
        case .denied: state = .denied
        case .authorized: state = .allowed
        case .provisional, .ephemeral: state = .quiet
        @unknown default: state = .unavailable
        }
        if authorization != state { authorization = state }
    }

    private func setIssue(_ value: Bool) {
        if schedulingIssue != value { schedulingIssue = value }
    }

    private var hasOptedInPreviously: Bool {
        defaults.bool(forKey: FocusCompletionReminderPolicy.enabledKey) ||
        defaults.bool(forKey: FocusCompletionReminderPolicy.everEnabledKey) ||
        defaults.object(forKey: FocusCompletionReminderPolicy.acceptedKey) != nil
    }

    func refreshAuthorization() async {
        guard inAppProcess else { return }
        updateAuthorization(await UNUserNotificationCenter.current().notificationSettings())
    }

    /// Only the user's explicit permission-confirmation action calls this.
    func requestPermission() async -> Bool {
        guard inAppProcess else { return false }
        let center = UNUserNotificationCenter.current()
        updateAuthorization(await center.notificationSettings())
        if authorization == .notDetermined {
            do { _ = try await center.requestAuthorization(options: [.alert, .sound]) }
            catch {
                authorization = .unavailable
                return false
            }
            updateAuthorization(await center.notificationSettings())
        }
        if authorization.canSchedule { defaults.set(true, forKey: FocusCompletionReminderPolicy.everEnabledKey) }
        return authorization.canSchedule
    }

    @discardableResult
    func reconcile() -> Task<Void, Never> {
        guard hasOptedInPreviously else { return Task {} }
        refreshGeneration &+= 1
        if let running = refreshTask { return running }
        let task = queue.enqueue {
            var observed: UInt64
            repeat {
                observed = self.refreshGeneration
                await self.reconcileActual()
            } while observed != self.refreshGeneration
            self.refreshTask = nil
        }
        refreshTask = task
        return task
    }

    /// A real durable terminal event, not a mere tap or failed write. Record
    /// bounded logical IDs in this app's own preferences to prevent a later
    /// stale raw clock from restaging a finished reminder.
    @discardableResult
    func finish(sessionID: UUID) -> Task<Void, Never> {
        guard inAppProcess, hasOptedInPreviously else { return Task {} }
        if defaults.bool(forKey: FocusCompletionReminderPolicy.enabledKey) || lastAcceptedPlan()?.sessionID == sessionID {
            let updated = FocusCompletionReminderPolicy.retainingTerminal(sessionID, in: terminalIDs())
            inMemoryTerminals = updated
            defaults.set(updated.map(\.uuidString), forKey: FocusCompletionReminderPolicy.terminalKey)
        }
        return queue.enqueue {
            let center = UNUserNotificationCenter.current()
            let identifier = FocusCompletionReminderPolicy.identifier(for: sessionID)
            // Removal is asynchronous. Never remove another session or the
            // user's already received notification history.
            for _ in 0..<3 {
                let pending = await center.pendingNotificationRequests()
                guard pending.contains(where: { $0.identifier == identifier }) else { break }
                center.removePendingNotificationRequests(withIdentifiers: [identifier])
                try? await Task.sleep(for: .milliseconds(30))
            }
            await self.reconcileActual()
        }
    }

    private func terminalIDs() -> [UUID] {
        let stored = (defaults.stringArray(forKey: FocusCompletionReminderPolicy.terminalKey) ?? []).compactMap(UUID.init(uuidString:))
        return inMemoryTerminals.reduce(stored) { FocusCompletionReminderPolicy.retainingTerminal($1, in: $0) }
    }

    private func currentDesire() -> FocusCompletionReminderDesire {
        FocusCompletionReminderPolicy.desire(
            enabled: defaults.bool(forKey: FocusCompletionReminderPolicy.enabledKey),
            authorized: authorization.canSchedule, observation: FocusWidgetSharedStore.readForMutation(),
            terminalIDs: Set(terminalIDs()), sound: defaults.bool(forKey: FocusCompletionReminderPolicy.soundKey) && systemSoundAllowed && authorization == .allowed,
            now: Date())
    }

    private func metadata(_ request: UNNotificationRequest) -> FocusCompletionReminderEntry {
        let plan = (request.content.userInfo[planKey] as? Data)
            .flatMap { try? JSONDecoder().decode(FocusCompletionReminderPlan.self, from: $0) }
        return FocusCompletionReminderEntry(identifier: request.identifier,
            plan: plan?.identifier == request.identifier ? plan : nil)
    }

    private func lastAcceptedPlan() -> FocusCompletionReminderPlan? {
        defaults.data(forKey: FocusCompletionReminderPolicy.acceptedKey)
            .flatMap { try? JSONDecoder().decode(FocusCompletionReminderPlan.self, from: $0) }
    }

    private func rememberAccepted(_ plan: FocusCompletionReminderPlan) {
        if let data = try? JSONEncoder().encode(plan) {
            defaults.set(data, forKey: FocusCompletionReminderPolicy.acceptedKey)
        }
    }

    // Only actual scene foreground/background changes alter this in-memory
    // window; system permission sheets and transient .inactive do not.
    func noteForeground(at now: Date = Date()) {
        foregroundSoundWindow.becameActive(at: now)
    }

    func noteBackground() {
        foregroundSoundWindow.enteredBackground()
    }

    func shouldPlayForegroundSound(enabled: Bool, sessionID: UUID, completedAt: Date?) -> Bool {
        let useAccepted = defaults.bool(forKey: FocusCompletionReminderPolicy.enabledKey) && authorization != .denied
        return FocusCompletionReminderPolicy.shouldPlayForegroundSound(enabled: enabled, sessionID: sessionID,
            completedAt: completedAt, now: Date(), accepted: useAccepted ? lastAcceptedPlan() : nil,
            foregroundSince: foregroundSoundWindow.since)
    }

    private func reconcileActual() async {
        guard inAppProcess, hasOptedInPreviously else { return }
        let center = UNUserNotificationCenter.current()
        // Read current state after each suspension, rather than capture an
        // old view or optimistic command. Bounded attempts verify actual
        // pending requests and cannot delay the user's clock transaction.
        for _ in 0..<5 {
            updateAuthorization(await center.notificationSettings())
            let pending = await center.pendingNotificationRequests()
            let delivered = await center.deliveredNotifications()
            let desire = currentDesire()
            let changes = FocusCompletionReminderPolicy.changes(desire: desire,
                pending: pending.map { metadata($0) },
                delivered: delivered.map { metadata($0.request) })
            if !changes.remove.isEmpty {
                center.removePendingNotificationRequests(withIdentifiers: changes.remove)
                // Re-observe before a new add; don't race an asynchronous
                // removal of the same logical identifier with its resume.
                try? await Task.sleep(for: .milliseconds(30))
                continue
            }
            if let plan = changes.schedule {
                guard currentDesire() == desire else { continue }
                let remaining = plan.deadline.timeIntervalSinceNow
                guard remaining > 0 else { continue }
                let content = UNMutableNotificationContent()
                content.title = plan.title
                content.body = plan.body
                content.sound = plan.sound ? .default : nil
                content.threadIdentifier = "focusclock.countdown"
                guard let encoded = try? JSONEncoder().encode(plan) else {
                    setIssue(true); return
                }
                content.userInfo = [planKey: encoded]
                // This one-shot system request carries no task title or
                // health information; the OS owns actual delivery timing.
                let trigger = UNTimeIntervalNotificationTrigger(timeInterval: max(1, remaining), repeats: false)
                do {
                    try await center.add(UNNotificationRequest(identifier: plan.identifier, content: content, trigger: trigger))
                    rememberAccepted(plan)
                } catch {
                    setIssue(true)
                    return
                }
                // Confirm the actual current pending plan in the next pass.
                continue
            }
            guard currentDesire() == desire else { continue }
            if case .holdUncertain = desire {
                setIssue(true)
            } else {
                setIssue(false)
            }
            return
        }
        setIssue(true)
    }
}

@MainActor
enum FocusCompletionNotificationCoordinator {
    @discardableResult
    static func reconcile() -> Task<Void, Never> { FocusCompletionNotificationManager.shared.reconcile() }
    @discardableResult
    static func finish(sessionID: UUID) -> Task<Void, Never> {
        FocusCompletionNotificationManager.shared.finish(sessionID: sessionID)
    }
}

/// Suppress the foreground presentation of our own completion reminder.
/// The existing app sound and timer-completion UI remain the foreground
/// feedback. No permission is requested during application launch.
final class FocusCompletionNotificationAppDelegate: NSObject, UIApplicationDelegate, UNUserNotificationCenterDelegate {
    func application(_ application: UIApplication,
                     didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]? = nil) -> Bool {
        UNUserNotificationCenter.current().delegate = self
        return true
    }

    nonisolated func userNotificationCenter(_ center: UNUserNotificationCenter,
                                            willPresent notification: UNNotification) async -> UNNotificationPresentationOptions {
        if FocusCompletionReminderPolicy.isOwned(notification.request.identifier) {
            return []
        }
        return [.banner, .list, .sound]
    }
}
#endif
