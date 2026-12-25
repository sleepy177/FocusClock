import Foundation
import ActivityKit

/// Both the foreground view and its LiveActivityIntent call this same
/// coordinator. LiveActivityIntent runs in the application process.
/// ActivityKit is a projection of the persisted timer, never its authority.
@available(iOS 16.2, *)
@MainActor
enum FocusLiveActivityCoordinator {
    private static let queue = FocusActivitySerialQueue()

    @discardableResult
    static func refresh(sessionID: UUID, startIfMissing: Bool) -> Task<Void, Never> {
        queue.enqueue {
            await reconcile(sessionID: sessionID, startIfMissing: startIfMissing)
        }
    }

    @discardableResult
    static func finish(sessionID: UUID, completedNaturally: Bool, modeRaw: String,
                       title: String, colorHex: String, totalSeconds: Int,
                       recordedSeconds: Int, langRaw: String,
                       showCompleted: Bool) -> Task<Void, Never> {
        let state = FocusActivityAttributes.ContentState(
            modeRaw: modeRaw, title: title, colorHex: colorHex,
            isPaused: false, isCompleted: completedNaturally, totalSeconds: totalSeconds,
            endDate: nil, startDate: nil, frozenSeconds: recordedSeconds, langRaw: langRaw
        )
        return queue.enqueue {
            await finalize(sessionID: sessionID, state: state,
                           showCompleted: completedNaturally && showCompleted)
        }
    }

    /// The journal is the already verified first logical end, independent
    /// of a failed raw idle-plan write. The Activity is only a projection.
    /// A fresh effective read must permit retiring that exact old ID, and
    /// finalize checks the actual owner again while serializing ActivityKit.
    @discardableResult
    static func finishJournaled(_ committedJournal: FocusWidgetPendingCompletion,
                                langRaw: String? = nil, showCompleted: Bool) -> Task<Void, Never> {
        guard FocusActivitySessionPolicy.mayRequestJournaledFinish(committedJournal,
            observation: FocusWidgetSharedStore.readForMutation()) else { return Task {} }
        let snapshot = committedJournal.snapshot
        return finish(sessionID: committedJournal.id, completedNaturally: committedJournal.completedNaturally,
                      modeRaw: snapshot.modeRaw, title: snapshot.title, colorHex: snapshot.colorHex,
                      totalSeconds: snapshot.totalSeconds, recordedSeconds: committedJournal.recordedSeconds,
                      langRaw: langRaw ?? snapshot.languageRaw ?? "zh-Hans", showCompleted: showCompleted)
    }

    @discardableResult
    static func clearOrphansIfIdle() -> Task<Void, Never> {
        queue.enqueue { await clearIdleActivities(preserve: nil) }
    }

    private static func current(_ sessionID: UUID) -> FocusWidgetSnapshot? {
        guard let observed = FocusWidgetSharedStore.readForMutation(), observed.wasStored else { return nil }
        let snapshot = observed.snapshot
        return FocusActivitySessionPolicy.owns(snapshot, sessionID: sessionID) ? snapshot : nil
    }

    private static func mutableActivities() -> [Activity<FocusActivityAttributes>] {
        Activity<FocusActivityAttributes>.activities.filter {
            $0.activityState != .ended && $0.activityState != .dismissed
        }
    }

    private static func content(_ snapshot: FocusWidgetSnapshot) -> ActivityContent<FocusActivityAttributes.ContentState> {
        let state = FocusActivityAttributes.ContentState(
            modeRaw: snapshot.modeRaw, title: snapshot.title, colorHex: snapshot.colorHex,
            isPaused: snapshot.isPaused, isCompleted: false, totalSeconds: snapshot.totalSeconds,
            endDate: snapshot.isPaused ? nil : snapshot.endDate,
            startDate: snapshot.isPaused ? nil : snapshot.startDate,
            frozenSeconds: snapshot.frozenSeconds,
            langRaw: snapshot.languageRaw ?? "zh-Hans"
        )
        return ActivityContent(state: state, staleDate: snapshot.isPaused ? nil : snapshot.endDate)
    }

    private static func reconcile(sessionID: UUID, startIfMissing: Bool) async {
        guard ActivityAuthorizationInfo().areActivitiesEnabled, current(sessionID) != nil else { return }
        let activities = mutableActivities()
        let descriptors = activities.map {
            FocusActivityDescriptor(activityID: $0.id, sessionID: $0.attributes.sessionID)
        }
        let plan = FocusActivitySessionPolicy.partition(descriptors, sessionID: sessionID)
        // Migration: earlier versions stored a different UUID in the app
        // activity. Retire those obsolete activities, rather than relabel
        // an immutable Activity from A as B. Only while B is still current.
        for id in plan.obsolete {
            guard current(sessionID) != nil else { return }
            if let old = activities.first(where: { $0.id == id }) {
                await old.end(nil, dismissalPolicy: .immediate)
            }
        }
        // Re-read after the async calls: a newer pause/end may have arrived.
        guard let latest = current(sessionID) else { return }
        let newContent = content(latest)
        let matching = mutableActivities()
            .filter { FocusActivitySessionPolicy.matches($0.attributes.sessionID, sessionID: sessionID) }
            .sorted { $0.id < $1.id }
        if let keeper = matching.first {
            if keeper.content.state != newContent.state || keeper.content.staleDate != newContent.staleDate {
                await keeper.update(newContent)
            }
        } else if startIfMissing {
            // Exact persistent timer ID; never invent a second logical ID.
            let attributes = FocusActivityAttributes(sessionID: sessionID.uuidString)
            do {
                _ = try Activity.request(attributes: attributes, content: newContent, pushType: nil)
            } catch {
                // A disabled or unavailable Live Activity must never
                // invalidate the actual timer or its durable history.
            }
        }
    }

    private static func finalize(sessionID: UUID, state: FocusActivityAttributes.ContentState,
                                 showCompleted: Bool) async {
        // If the shared snapshot still says this very ID is live, a stale
        // requested end is not authoritative. A different new ID is safe.
        guard FocusWidgetSharedStore.readForMutation()?.mayRetireActivity(sessionID) == true else { return }
        let finalContent = ActivityContent(state: state, staleDate: nil)
        let dismissal: ActivityUIDismissalPolicy = showCompleted
            ? .after(Date().addingTimeInterval(4)) : .immediate
        for activity in mutableActivities() where FocusActivitySessionPolicy.matches(activity.attributes.sessionID, sessionID: sessionID) {
            guard FocusWidgetSharedStore.readForMutation()?.mayRetireActivity(sessionID) == true else { return }
            await activity.end(finalContent, dismissalPolicy: dismissal)
        }
        // A legacy mismatched Activity may remain after reboot/upgrade.
        // Only clean such orphans while idle, never an unrelated live ID;
        // retain the system-managed four-second natural completion display.
        await clearIdleActivities(preserve: showCompleted ? sessionID : nil)
    }

    private static func clearIdleActivities(preserve: UUID?) async {
        for activity in mutableActivities() {
            if let preserve, FocusActivitySessionPolicy.matches(activity.attributes.sessionID, sessionID: preserve) { continue }
            // Unreadable/missing storage is not proof that every Activity
            // is idle. Do not end a real island/lock-screen clock on fallback.
            guard FocusWidgetSharedStore.readForMutation()?.knownIdle == true else { return }
            // A naturally-ended Activity may still be on screen under its
            // dismissal policy. Do not shorten that legitimate final display.
            if activity.content.state.isCompleted { continue }
            await activity.end(nil, dismissalPolicy: .immediate)
        }
    }
}
