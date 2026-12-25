import AppIntents
import ActivityKit
import Foundation
import WidgetKit

struct StartFocusWidgetIntent: LiveActivityIntent {
    static var title: LocalizedStringResource = "开始专注"
    static var description = IntentDescription("直接从桌面启动计时，并同步灵动岛与 App。")
    static var openAppWhenRun: Bool = false

    func perform() async throws -> some IntentResult {
        await FocusWidgetIntentController.start()
        return .result()
    }
}

struct ToggleFocusWidgetIntent: LiveActivityIntent {
    static var title: LocalizedStringResource = "暂停或继续"
    static var description = IntentDescription("直接从桌面暂停或继续计时。")
    static var openAppWhenRun: Bool = false

    func perform() async throws -> some IntentResult {
        await FocusWidgetIntentController.toggle()
        return .result()
    }
}

struct EndFocusWidgetIntent: LiveActivityIntent {
    static var title: LocalizedStringResource = "结束专注"
    static var description = IntentDescription("结束当前专注，并在下次打开 App 时补全记录。")
    static var openAppWhenRun: Bool = false

    func perform() async throws -> some IntentResult {
        await FocusWidgetIntentController.finish()
        return .result()
    }
}

// LiveActivityIntent deliberately executes in the app process, even when
// initiated by the WidgetKit button while the app is not foregrounded.
@MainActor
private enum FocusWidgetIntentController {
    static func start() async {
        guard FocusWidgetSharedStore.storageDefaults != nil else { return }
        var snapshot = FocusWidgetSharedStore.load()
        let now = Date()
        let expiredCountdown = snapshot.hasExpiredCountdown(at: now)
        if expiredCountdown {
            // Reconcile a naturally expired countdown before allowing a restart.
            // Otherwise the widget could overwrite the finished session snapshot
            // before the app has a chance to persist its completion record.
            await finish()
            return
        }
        guard !snapshot.isRunning && !snapshot.isPaused else { return }

        snapshot.start(at: now)

        FocusWidgetSharedStore.save(snapshot)
        FocusWidgetSharedStore.postCommand("sync")
        WidgetCenter.shared.reloadAllTimelines()
        await FocusWidgetActivityBridge.publish(snapshot, startIfMissing: true)
    }

    static func toggle() async {
        guard FocusWidgetSharedStore.storageDefaults != nil else { return }
        var snapshot = FocusWidgetSharedStore.load()
        guard snapshot.isRunning || snapshot.isPaused else { return }
        let now = Date()

        // Fallback controls (and cached widget timelines) can still show
        // pause/resume after zero. Settle the durable natural completion here
        // even if the app is not foregrounded, rather than leaving 00:00 stuck.
        if snapshot.hasExpiredCountdown(at: now) {
            await finish()
            return
        }
        guard snapshot.toggle(at: now) else {
            FocusWidgetSharedStore.postCommand("sync")
            WidgetCenter.shared.reloadAllTimelines()
            return
        }
        FocusWidgetSharedStore.save(snapshot)
        FocusWidgetSharedStore.postCommand("sync")
        WidgetCenter.shared.reloadAllTimelines()
        await FocusWidgetActivityBridge.publish(snapshot, startIfMissing: snapshot.isRunning)
    }

    static func finish() async {
        guard FocusWidgetSharedStore.storageDefaults != nil else { return }
        var snapshot = FocusWidgetSharedStore.load()
        guard snapshot.isRunning || snapshot.isPaused else { return }
        // Older decoded snapshots may not yet carry a logical identity.
        // Publish it before journaling the end so a process interruption
        // between queue and idle writes is recoverable by that exact ID.
        if snapshot.sessionID == nil {
            snapshot.sessionID = UUID()
            FocusWidgetSharedStore.save(snapshot)
        }
        let completedNaturally = snapshot.finish(at: Date())
        // Preserve this finished session even if a subsequent widget Start
        // replaces the current snapshot/command before the app is reopened.
        FocusWidgetSharedStore.enqueuePendingCompletion(
            FocusWidgetPendingCompletion(snapshot: snapshot, completedNaturally: completedNaturally)
        )
        FocusWidgetSharedStore.save(snapshot.idleAfterOneTimeFocus())
        FocusWidgetSharedStore.postCommand(completedNaturally ? "finishCompleted" : "finish")
        WidgetCenter.shared.reloadAllTimelines()
        await FocusWidgetActivityBridge.endAll()
    }
}

private enum FocusWidgetActivityBridge {
    static func endAll() async {
        guard #available(iOS 16.2, *) else { return }
        for activity in Activity<FocusActivityAttributes>.activities {
            await activity.end(nil, dismissalPolicy: .immediate)
        }
    }

    static func publish(_ snapshot: FocusWidgetSnapshot, startIfMissing: Bool) async {
        guard #available(iOS 16.2, *),
              ActivityAuthorizationInfo().areActivitiesEnabled else { return }

        let state = FocusActivityAttributes.ContentState(
            modeRaw: snapshot.modeRaw,
            title: snapshot.title,
            colorHex: snapshot.colorHex,
            isPaused: snapshot.isPaused,
            isCompleted: false,
            totalSeconds: snapshot.totalSeconds,
            endDate: snapshot.isPaused ? nil : snapshot.endDate,
            startDate: snapshot.isPaused ? nil : snapshot.startDate,
            frozenSeconds: snapshot.frozenSeconds,
            langRaw: snapshot.languageRaw ?? "zh-Hans"
        )
        let content = ActivityContent(state: state, staleDate: snapshot.isPaused ? nil : snapshot.endDate)

        let activities = Activity<FocusActivityAttributes>.activities
        if let activity = activities.first {
            await activity.update(content)
            for duplicate in activities.dropFirst() {
                await duplicate.end(nil, dismissalPolicy: .immediate)
            }
        } else if startIfMissing && snapshot.isRunning {
            let attributes = FocusActivityAttributes(sessionID: snapshot.sessionID?.uuidString ?? UUID().uuidString)
            do {
                _ = try Activity.request(attributes: attributes, content: content, pushType: nil)
            } catch {
                // The shared timer state remains valid even if Live Activities are disabled.
            }
        }
    }
}
