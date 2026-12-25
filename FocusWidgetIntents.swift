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
    static var description = IntentDescription("结束当前专注，并在下次打开 App 时补全记录。")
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
    static func start() async {
        guard FocusWidgetSharedStore.storageDefaults != nil else { return }
        var snapshot = FocusWidgetSharedStore.load()
        let now = Date()
        let expiredCountdown = snapshot.hasExpiredCountdown(at: now)
        if expiredCountdown {
            // Reconcile a naturally expired countdown before allowing a restart.
            // Otherwise the widget could overwrite the finished session snapshot
            // before the app has a chance to persist its completion record.
            await finish(expectedSnapshot: snapshot)
            return
        }
        guard !snapshot.isRunning && !snapshot.isPaused else { return }

        snapshot.start(at: now)

        FocusWidgetSharedStore.save(snapshot)
        FocusWidgetSharedStore.postCommand("sync")
        WidgetCenter.shared.reloadAllTimelines()
        if let id = snapshot.sessionID {
            await FocusLiveActivityCoordinator.refresh(sessionID: id, startIfMissing: true).value
        }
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
        guard FocusWidgetSharedStore.storageDefaults != nil else { return }
        var snapshot = FocusWidgetSharedStore.load()
        guard accepts(snapshot, expectedID: expectedID, expectedPhase: expectedPhase,
                      currentFallback: currentFallback) else { return }
        let now = Date()

        // Fallback controls (and cached widget timelines) can still show
        // pause/resume after zero. Settle the durable natural completion here
        // even if the app is not foregrounded, rather than leaving 00:00 stuck.
        if snapshot.hasExpiredCountdown(at: now) {
            await finish(expectedSnapshot: snapshot)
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
        FocusWidgetSharedStore.save(snapshot)
        FocusWidgetSharedStore.postCommand("sync")
        WidgetCenter.shared.reloadAllTimelines()
        if let id = snapshot.sessionID {
            await FocusLiveActivityCoordinator.refresh(sessionID: id, startIfMissing: true).value
        }
    }

    static func finishFromWidget(expectedID: String, currentFallback: Bool) async {
        guard FocusWidgetSharedStore.storageDefaults != nil else { return }
        let snapshot = FocusWidgetSharedStore.load()
        guard accepts(snapshot, expectedID: expectedID,
                      currentFallback: currentFallback) else { return }
        await finish(expectedSnapshot: snapshot)
    }

    private static func finish(expectedSnapshot: FocusWidgetSnapshot) async {
        guard FocusWidgetSharedStore.storageDefaults != nil else { return }
        var snapshot = FocusWidgetSharedStore.load()
        // A call that yields before entering this function may no longer own
        // the timer. Verify the precise snapshot before writing its journal.
        guard snapshot.sessionID == expectedSnapshot.sessionID,
              snapshot.updatedAt == expectedSnapshot.updatedAt,
              snapshot.isRunning || snapshot.isPaused else {
            WidgetCenter.shared.reloadAllTimelines()
            return
        }
        // Older decoded snapshots may not yet carry a logical identity.
        // Publish it before journaling the end so a process interruption
        // between queue and idle writes is recoverable by that exact ID.
        if snapshot.sessionID == nil {
            snapshot.sessionID = UUID()
            FocusWidgetSharedStore.save(snapshot)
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
        guard FocusWidgetSharedStore.save(snapshot.idleAfterOneTimeFocus()) else {
            // The exact journal still owns the completion. A later
            // foreground or widget read can safely reconstruct idle.
            FocusWidgetSharedStore.postCommand("sync")
            WidgetCenter.shared.reloadAllTimelines()
            return
        }
        FocusWidgetSharedStore.postCommand(committed.completedNaturally ? "finishCompleted" : "finish")
        WidgetCenter.shared.reloadAllTimelines()
        await FocusLiveActivityCoordinator.finish(sessionID: committed.id,
            completedNaturally: committed.completedNaturally, modeRaw: snapshot.modeRaw,
            title: snapshot.title, colorHex: snapshot.colorHex,
            totalSeconds: snapshot.totalSeconds, recordedSeconds: committed.recordedSeconds,
            langRaw: snapshot.languageRaw ?? "zh-Hans", showCompleted: false).value
    }
}

