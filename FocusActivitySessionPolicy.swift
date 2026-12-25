import Foundation

/// Pure logical-session rules shared by the ActivityKit coordinator and its
/// host-only source check. ActivityKit's own object ID is NOT a timer ID.
struct FocusActivityDescriptor: Equatable {
    let activityID: String
    let sessionID: String
}

struct FocusActivityPartition: Equatable {
    let keeper: String?
    let obsolete: [String]
}

enum FocusActivitySessionPolicy {
    static func matches(_ attributeID: String, sessionID: UUID) -> Bool {
        UUID(uuidString: attributeID) == sessionID
    }

    static func owns(_ snapshot: FocusWidgetSnapshot, sessionID: UUID) -> Bool {
        (snapshot.isRunning || snapshot.isPaused) && snapshot.sessionID == sessionID
    }

    /// Only an independently replayable exact terminal event may retire a
    /// projected Activity before the second raw idle/next-plan publication.
    /// The current effective storage must still prove that the same ID is
    /// no longer live; an unknown or unreadable owner is not evidence.
    static func mayRequestJournaledFinish(_ committedJournal: FocusWidgetPendingCompletion?,
                                          observation: FocusWidgetMutationRead?) -> Bool {
        guard let committedJournal, committedJournal.isExactEndedEvent else { return false }
        return observation?.mayRetireActivity(committedJournal.id) == true
    }

    /// Signed widgets must act on the exact timer shown in their cached
    /// timeline. Only the deliberately stateless, unsigned fallback controls
    /// may act on the current timer (the screen explicitly says unavailable).
    static func acceptsWidgetCommand(_ snapshot: FocusWidgetSnapshot,
                                     expectedID: String, expectedPhase: String,
                                     currentFallback: Bool, hasSharedContainer: Bool) -> Bool {
        guard snapshot.isRunning || snapshot.isPaused else { return false }
        // The rendering extension may lack the group even when the app
        // still has it. That explicitly stateless control means current,
        // not the (unavailable) cached session, regardless of app signing.
        if currentFallback { return true }
        guard hasSharedContainer else { return false }
        if expectedID.isEmpty {
            guard snapshot.sessionID == nil else { return false }
        } else {
            guard let id = snapshot.sessionID, matches(expectedID, sessionID: id) else { return false }
        }
        // An old Pause label must not Resume an already-paused timer.
        if !expectedPhase.isEmpty {
            guard expectedPhase == (snapshot.isPaused ? "paused" : "running") else { return false }
        }
        return true
    }

    /// Deterministic even if ActivityKit reorders its list; keep at most one
    /// actual activity carrying this session's immutable logical identity.
    static func partition(_ activities: [FocusActivityDescriptor], sessionID: UUID) -> FocusActivityPartition {
        let keeper = activities.filter { matches($0.sessionID, sessionID: sessionID) }
            .map(\.activityID).sorted().first
        return FocusActivityPartition(keeper: keeper,
                                      obsolete: activities.map(\.activityID).filter { Optional($0) != keeper }.sorted())
    }
}

/// MainActor protects request ordering, but is reentrant across await.
/// Explicitly chain the real async effects so an end/update in flight cannot
/// finish after a later publish and overwrite it. Shared app/intent instance.
@MainActor
final class FocusActivitySerialQueue {
    private var tail: Task<Void, Never>?
    private var tailID: UUID?

    @discardableResult
    func enqueue(_ operation: @escaping @MainActor () async -> Void) -> Task<Void, Never> {
        let predecessor = tail
        let identity = UUID()
        let task = Task<Void, Never> { @MainActor in
            if let predecessor { await predecessor.value }
            await operation()
            if self.tailID == identity {
                self.tail = nil
                self.tailID = nil
            }
        }
        tailID = identity
        tail = task
        return task
    }
}
