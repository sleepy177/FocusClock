import AppIntents
import ActivityKit
import Foundation
import WidgetKit

struct StartFocusWidgetIntent: LiveActivityIntent {
    static var title: LocalizedStringResource = "开始专注"
    static var description = IntentDescription("开始一轮专注。可共享计时数据时同步 App；灵动岛取决于系统的可用性。")
    static var openAppWhenRun: Bool = false

    func perform() async throws -> some IntentResult {
        await FocusWidgetIntentController.start()
        return .result()
    }
}

/// Only a timeline-owned Start uses this hidden intent. The existing
/// discoverable Start shortcut and explicit free-signing fallback remain
/// unbound current-plan actions. Never turn malformed old tokens into those.
struct StartDisplayedFocusWidgetIntent: LiveActivityIntent {
    static var title: LocalizedStringResource = "开始专注"
    static var description = IntentDescription("开始一轮专注。可共享计时数据时同步 App；灵动岛取决于系统的可用性。")
    static var openAppWhenRun: Bool = false
    static var isDiscoverable: Bool = false

    @Parameter(title: "Displayed Plan", default: "") var displayedPlanToken: String

    init() {}
    init(snapshot: FocusWidgetSnapshot) {
        displayedPlanToken = FocusWidgetIdleStartExpectation(snapshot: snapshot).token
    }

    func perform() async throws -> some IntentResult {
        await FocusWidgetIntentController.start(displayedPlanToken: displayedPlanToken)
        return .result()
    }
}

struct ToggleFocusWidgetIntent: LiveActivityIntent {
    static var title: LocalizedStringResource = "暂停或继续"
    static var description = IntentDescription("暂停或继续当前专注，需要可用的计时状态。")
    static var openAppWhenRun: Bool = false
    // Timeline-owned parameters are internal widget controls, not a Shortcut form.
    static var isDiscoverable: Bool = false

    @Parameter(title: "Session ID", default: "") var expectedSessionID: String
    @Parameter(title: "Session State", default: "") var expectedPhase: String
    @Parameter(title: "Current Timer", default: false) var currentFallback: Bool

    init() {}
    init(snapshot: FocusWidgetSnapshot) {
        expectedSessionID = snapshot.sessionID?.uuidString ?? ""
        expectedPhase = snapshot.isPaused ? "paused" : "running"
        currentFallback = false
    }
    init(currentFallback: Bool) { self.currentFallback = currentFallback }

    func perform() async throws -> some IntentResult {
        await FocusWidgetIntentController.toggle(expectedID: expectedSessionID,
            expectedPhase: expectedPhase, currentFallback: currentFallback)
        return .result()
    }
}

struct EndFocusWidgetIntent: LiveActivityIntent {
    static var title: LocalizedStringResource = "结束专注"
    static var description = IntentDescription("结束当前专注；打开 App 后可补全尚未同步的记录。")
    static var openAppWhenRun: Bool = false
    // Timeline-owned parameters are internal widget controls, not a Shortcut form.
    static var isDiscoverable: Bool = false

    @Parameter(title: "Session ID", default: "") var expectedSessionID: String
    @Parameter(title: "Current Timer", default: false) var currentFallback: Bool

    init() {}
    init(snapshot: FocusWidgetSnapshot) {
        expectedSessionID = snapshot.sessionID?.uuidString ?? ""
        currentFallback = false
    }
    init(currentFallback: Bool) { self.currentFallback = currentFallback }

    func perform() async throws -> some IntentResult {
        await FocusWidgetIntentController.finishFromWidget(expectedID: expectedSessionID,
            currentFallback: currentFallback)
        return .result()
    }
}

// LiveActivityIntent deliberately executes in the app process, even when
// initiated by the WidgetKit button while the app is not foregrounded.
@MainActor
private enum FocusWidgetIntentController {
    static func start(displayedPlanToken: String? = nil) async {
        guard let observed = FocusWidgetSharedStore.readForMutation() else {
            WidgetCenter.shared.reloadAllTimelines()
            return
        }
        var snapshot = observed.snapshot
        // The exact signed timeline plan is checked before even settling an
        // expired active timer: a stale Start must not touch a newer owner.
        // Reload the actual widget plan for a fresh tap instead of silently
        // starting a different duration/task. A missing/invalid token never
        // falls through to the explicitly current, unbound action.
        if let displayedPlanToken {
            guard FocusWidgetSharedStore.isSharedContainerAvailable,
                  let expectation = FocusWidgetIdleStartExpectation.decode(displayedPlanToken),
                  expectation.matches(snapshot) else {
                WidgetCenter.shared.reloadAllTimelines()
                return
            }
        }
        let now = Date()
        let expiredCountdown = snapshot.hasExpiredCountdown(at: now)
        if expiredCountdown {
            // Reconcile a naturally expired countdown before allowing a restart.
            // Otherwise the widget could overwrite the finished session snapshot
            // before the app has a chance to persist its completion record.
            await finish(expected: observed)
            return
        }
        guard !snapshot.isRunning && !snapshot.isPaused else { return }

        snapshot.start(at: now)
        guard FocusWidgetSharedStore.commit(snapshot, basedOn: observed) else {
            WidgetCenter.shared.reloadAllTimelines()
            return
        }
        FocusWidgetSharedStore.postCommand("sync")
        WidgetCenter.shared.reloadAllTimelines()
        let reminder = FocusCompletionNotificationCoordinator.reconcile()
        if let id = snapshot.sessionID {
            await FocusLiveActivityCoordinator.refresh(sessionID: id, startIfMissing: true).value
        }
        await reminder.value
    }

    private static func accepts(_ snapshot: FocusWidgetSnapshot, expectedID: String,
                                expectedPhase: String = "", currentFallback: Bool) -> Bool {
        let accepted = FocusActivitySessionPolicy.acceptsWidgetCommand(snapshot,
            expectedID: expectedID, expectedPhase: expectedPhase,
            currentFallback: currentFallback, hasSharedContainer: FocusWidgetSharedStore.isSharedContainerAvailable)
        if !accepted { WidgetCenter.shared.reloadAllTimelines() }
        return accepted
    }

    static func toggle(expectedID: String, expectedPhase: String, currentFallback: Bool) async {
        guard let observed = FocusWidgetSharedStore.readForMutation() else {
            WidgetCenter.shared.reloadAllTimelines()
            return
        }
        var snapshot = observed.snapshot
        guard accepts(snapshot, expectedID: expectedID, expectedPhase: expectedPhase,
                      currentFallback: currentFallback) else { return }
        let now = Date()

        // Fallback controls (and cached widget timelines) can still show
        // pause/resume after zero. Settle the durable natural completion here
        // even if the app is not foregrounded, rather than leaving 00:00 stuck.
        if snapshot.hasExpiredCountdown(at: now) {
            await finish(expected: observed)
            return
        }
        // Legacy snapshots can predate the immutable logical identity.
        // Persist the normalized ID with the new clock state before ActivityKit.
        if snapshot.sessionID == nil { snapshot.sessionID = UUID() }
        guard snapshot.toggle(at: now) else {
            FocusWidgetSharedStore.postCommand("sync")
            WidgetCenter.shared.reloadAllTimelines()
            return
        }
        guard FocusWidgetSharedStore.commit(snapshot, basedOn: observed) else {
            WidgetCenter.shared.reloadAllTimelines()
            return
        }
        FocusWidgetSharedStore.postCommand("sync")
        WidgetCenter.shared.reloadAllTimelines()
        let reminder = FocusCompletionNotificationCoordinator.reconcile()
        if let id = snapshot.sessionID {
            await FocusLiveActivityCoordinator.refresh(sessionID: id, startIfMissing: true).value
        }
        await reminder.value
    }

    static func finishFromWidget(expectedID: String, currentFallback: Bool) async {
        guard let observed = FocusWidgetSharedStore.readForMutation() else {
            WidgetCenter.shared.reloadAllTimelines()
            return
        }
        guard accepts(observed.snapshot, expectedID: expectedID,
                      currentFallback: currentFallback) else { return }
        await finish(expected: observed)
    }

    private static func finish(expected: FocusWidgetMutationRead) async {
        guard let observed = FocusWidgetSharedStore.readForMutation() else { return }
        var snapshot = observed.snapshot
        // A call that yields before entering this function may no longer own
        // the timer. Verify precise bytes and effective logical owner first.
        guard observed.matches(expected), snapshot.isRunning || snapshot.isPaused else {
            WidgetCenter.shared.reloadAllTimelines()
            return
        }
        // Older decoded snapshots may not yet carry a logical identity.
        // Publish it before journaling the end so a process interruption
        // between queue and idle writes is recoverable by that exact ID.
        if snapshot.sessionID == nil {
            snapshot.sessionID = UUID()
            guard FocusWidgetSharedStore.commit(snapshot, basedOn: observed),
                  let normalized = FocusWidgetSharedStore.readForMutation(),
                  normalized.snapshot.sessionID == snapshot.sessionID else {
                WidgetCenter.shared.reloadAllTimelines()
                return
            }
            snapshot = normalized.snapshot
        }
        let completedNaturally = snapshot.finish(at: Date())
        // The exact first end must be recoverable before resetting the
        // live plan. On storage failure leave the active identity intact;
        // a later tap can retry without fabricating a successful finish.
        guard let committed = FocusWidgetSharedStore.enqueuePendingCompletion(
            FocusWidgetPendingCompletion(snapshot: snapshot, completedNaturally: completedNaturally)
        ) else {
            WidgetCenter.shared.reloadAllTimelines()
            return
        }
        snapshot = committed.snapshot
        // This exact journal is durable even if the later idle write fails.
        let reminder = FocusCompletionNotificationCoordinator.finish(sessionID: committed.id)
        // The journal changes the effective read to idle even if the same
        // raw bytes remain active. Re-observe that terminal owner before
        // publishing the future plan, not an unrelated newer start.
        guard let idleBase = FocusWidgetSharedStore.readForMutation(),
              idleBase.knownIdle, idleBase.snapshot.sessionID == committed.id,
              FocusWidgetSharedStore.commit(snapshot.idleAfterOneTimeFocus(), basedOn: idleBase) else {
            // The exact journal still owns the completion. Do not leave a
            // running Island/Lock Screen projection awaiting app foreground
            // simply because publishing the next idle plan failed.
            FocusWidgetSharedStore.postCommand("sync")
            WidgetCenter.shared.reloadAllTimelines()
            await FocusLiveActivityCoordinator.finishJournaled(committed, showCompleted: false).value
            await reminder.value
            return
        }
        FocusWidgetSharedStore.postCommand(committed.completedNaturally ? "finishCompleted" : "finish")
        WidgetCenter.shared.reloadAllTimelines()
        await FocusLiveActivityCoordinator.finish(sessionID: committed.id,
            completedNaturally: committed.completedNaturally, modeRaw: snapshot.modeRaw,
            title: snapshot.title, colorHex: snapshot.colorHex,
            totalSeconds: snapshot.totalSeconds, recordedSeconds: committed.recordedSeconds,
            langRaw: snapshot.languageRaw ?? "zh-Hans", showCompleted: false).value
        await reminder.value
    }
}

