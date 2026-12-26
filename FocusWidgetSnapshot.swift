import Foundation

/// Read the clock once per render: never construct a reversed ClosedRange when
/// a countdown expires between testing its deadline and drawing the timer.
enum FocusCountdownDisplayClock {
    static func interval(until end: Date?, at now: Date = Date()) -> ClosedRange<Date>? {
        guard let end, now < end else { return nil }
        return now...end
    }
}

/// System-rendered clock for today's total. The view uses these absolute dates
/// instead of requesting a one-second WidgetKit timeline refresh.
enum FocusTodayClock: Equatable {
    case fixed(Int)
    case countdown(start: Date, end: Date)
    case stopwatch(start: Date)
}

/// A running session owns its original, immutable attribution. The next
/// start may have a different title, duration or no task at all. The outer
/// optional on the snapshot distinguishes legacy data from explicit unlink.
struct FocusNextPlan: Codable {
    let taskID: UUID?
    let title: String
    let colorHex: String
    let modeRaw: String
    let totalSeconds: Int
}

/// Shared timer snapshot. The app and both Home Screen widgets read and write
/// the same App Group state; ActivityKit is started directly by the widget intent.
struct FocusWidgetSnapshot: Codable {
    var modeRaw: String
    var title: String
    var colorHex: String
    var isRunning: Bool
    var isPaused: Bool
    var totalSeconds: Int
    var endDate: Date?
    var startDate: Date?
    var frozenSeconds: Int
    var updatedAt: Date
    var todayFocusSeconds: Int? = 0
    var isFocusSession: Bool? = true
    var taskID: UUID? = nil
    var languageRaw: String? = nil
    /// Actual end of the finished session; independent from snapshot write time.
    var sessionCompletedAt: Date? = nil
    /// Stable logical timer identity, shared by the app and widget intents.
    var sessionID: UUID? = nil
    /// Original plan when the user explicitly chose a shorter one-time round.
    /// Optional so all previously encoded snapshots remain decodable.
    var restoreAfterFocusSeconds: Int? = nil
    var nextPlan: FocusNextPlan? = nil
    /// True only once an exact completion has been journaled/committed
    /// and this snapshot describes the future idle plan, not old history.
    var restagedAfterCompletion: Bool? = nil

    func localized(_ zh: String, _ en: String, _ ko: String, _ ja: String, _ ru: String) -> String {
        switch languageRaw ?? "zh-Hans" {
        case "en": return en
        case "ko": return ko
        case "ja": return ja
        case "ru": return ru
        default: return zh
        }
    }

    /// Mutation paths require an intelligible clock. A malformed stored
    /// value is not the same as an absent, newly installed timer.
    var hasUsableClock: Bool {
        guard modeRaw == "countdown" || modeRaw == "stopwatch",
              !(isRunning && isPaused), totalSeconds >= 0, frozenSeconds >= 0 else { return false }
        if isRunning && modeRaw == "countdown" { return endDate != nil }
        if isRunning && modeRaw == "stopwatch" { return startDate != nil }
        return true
    }

    func matchesActiveOwner(_ id: UUID?, paused: Bool) -> Bool {
        guard let id, sessionID == id else { return false }
        return paused ? isPaused && !isRunning : isRunning && !isPaused
    }

    func matchesActiveClock(id: UUID?, running: Bool, paused: Bool, mode: String,
                            total: Int, end: Date?, start: Date?, frozen: Int) -> Bool {
        guard let id, (isRunning || isPaused), sessionID == id, isRunning == running, isPaused == paused,
              modeRaw == mode, max(1, totalSeconds) == max(1, total), endDate == end, startDate == start else { return false }
        return !isPaused || frozenSeconds == frozen
    }

    func hasExpiredCountdown(at now: Date) -> Bool {
        isRunning && modeRaw == "countdown" && (endDate.map { $0 <= now } ?? false)
    }

    /// Canonical countdown value derived from the shared absolute end date.
    func remainingSeconds(at now: Date) -> Int {
        if isPaused || !isRunning { return max(0, frozenSeconds) }
        guard modeRaw == "countdown", let endDate else { return max(0, frozenSeconds) }
        return max(0, Int(ceil(endDate.timeIntervalSince(now))))
    }

    /// Canonical stopwatch value derived from the shared absolute start date.
    func elapsedSeconds(at now: Date) -> Int {
        if isPaused || !isRunning { return max(0, frozenSeconds) }
        guard modeRaw == "stopwatch", let startDate else { return max(0, frozenSeconds) }
        return max(0, Int(now.timeIntervalSince(startDate)))
    }

    /// Computes today's focus total against the same absolute clock used by the app and Live Activity.
    func todayFocusDuration(at now: Date) -> Int {
        let completed = completedFocusSeconds(at: now)
        guard (isFocusSession ?? true), isRunning || isPaused else { return completed }
        let active: Int
        if modeRaw == "countdown" {
            // A countdown that expired on a previous day remains available to
            // reconcile, but must not count towards today's duration.
            if isRunning, let endDate, endDate <= now,
               !Calendar.current.isDate(endDate, inSameDayAs: now) {
                return completed
            }
            active = min(max(0, totalSeconds), max(0, totalSeconds - remainingSeconds(at: now)))
        } else {
            active = elapsedSeconds(at: now)
        }
        return completed + active
    }

    /// The active clock includes already completed time and stops at the
    /// countdown deadline. At a midnight timeline entry its baseline is
    /// recalculated using the same day policy as todayFocusDuration.
    func todayClock(at now: Date) -> FocusTodayClock {
        let duration = todayFocusDuration(at: now)
        guard (isFocusSession ?? true), isRunning, !isPaused else { return .fixed(duration) }
        let origin = now.addingTimeInterval(-TimeInterval(duration))
        if modeRaw == "countdown", let endDate, endDate > now {
            return .countdown(start: origin, end: endDate)
        }
        if modeRaw == "stopwatch", let startDate, startDate <= now {
            return .stopwatch(start: origin)
        }
        return .fixed(duration)
    }

    private func completedFocusSeconds(at now: Date) -> Int {
        Calendar.current.isDate(updatedAt, inSameDayAs: now) ? max(0, todayFocusSeconds ?? 0) : 0
    }

    /// Starts a widget-originated session using absolute dates, not a view animation.
    mutating func start(at now: Date) {
        sessionCompletedAt = nil
        restagedAfterCompletion = nil
        sessionID = UUID()
        todayFocusSeconds = completedFocusSeconds(at: now)
        let isCountdown = modeRaw != "stopwatch"
        modeRaw = isCountdown ? "countdown" : "stopwatch"
        if isCountdown {
            let duration = max(60, totalSeconds)
            totalSeconds = duration
            frozenSeconds = duration
            endDate = now.addingTimeInterval(TimeInterval(duration))
            startDate = nil
        } else {
            totalSeconds = max(0, totalSeconds)
            frozenSeconds = 0
            startDate = now
            endDate = nil
        }
        isRunning = true
        isPaused = false
        isFocusSession = true
        updatedAt = now
    }

    /// Returns false when an expired countdown must first be reconciled by the app.
    @discardableResult
    mutating func toggle(at now: Date) -> Bool {
        if isRunning {
            if modeRaw == "countdown" {
                guard let endDate else { return false }
                let remaining = Int(ceil(endDate.timeIntervalSince(now)))
                guard remaining > 0 else { return false }
                frozenSeconds = remaining
            } else if let startDate {
                frozenSeconds = max(0, Int(now.timeIntervalSince(startDate)))
            }
            isRunning = false
            isPaused = true
            endDate = nil
            startDate = nil
        } else if isPaused {
            if modeRaw == "countdown" {
                endDate = now.addingTimeInterval(TimeInterval(max(0, frozenSeconds)))
                startDate = nil
            } else {
                startDate = now.addingTimeInterval(-TimeInterval(max(0, frozenSeconds)))
                endDate = nil
            }
            isRunning = true
            isPaused = false
        } else {
            start(at: now)
            return true
        }
        if sessionID == nil { sessionID = UUID() }
        todayFocusSeconds = completedFocusSeconds(at: now)
        updatedAt = now
        return true
    }

    /// Freezes the current session when the user ends it from a widget.
    /// Returns true only when a countdown has naturally reached zero.
    @discardableResult
    mutating func finish(at now: Date) -> Bool {
        guard isRunning || isPaused else { return false }
        let previouslyCompleted = completedFocusSeconds(at: now)
        let completedNaturally: Bool
        if modeRaw == "countdown" {
            let remaining = remainingSeconds(at: now)
            completedNaturally = isRunning && remaining == 0
            frozenSeconds = remaining
        } else {
            completedNaturally = false
            frozenSeconds = elapsedSeconds(at: now)
        }
        // A natural completion belongs to the scheduled deadline, not the
        // later tap that reconciles it. Preserve updatedAt for synchronization.
        let actualCompletion = completedNaturally ? (endDate ?? now) : now
        sessionCompletedAt = actualCompletion
        restagedAfterCompletion = nil
        let recordedSeconds = modeRaw == "countdown"
            ? max(0, totalSeconds - frozenSeconds)
            : max(0, frozenSeconds)
        let belongsToToday = Calendar.current.isDate(actualCompletion, inSameDayAs: now)
        todayFocusSeconds = previouslyCompleted + ((isFocusSession ?? true) && recordedSeconds >= 10 && belongsToToday ? recordedSeconds : 0)
        isRunning = false
        isPaused = false
        endDate = nil
        startDate = nil
        updatedAt = now
        return completedNaturally
    }

    /// The completed snapshot must first be queued unchanged for history.
    /// Only the live idle state returns to the user's usual duration.
    func idleAfterOneTimeFocus() -> Self {
        guard !isRunning, !isPaused, sessionCompletedAt != nil else { return self }
        var idle = self
        if let nextPlan {
            idle.taskID = nextPlan.taskID
            idle.title = nextPlan.title
            idle.colorHex = nextPlan.colorHex
            idle.modeRaw = nextPlan.modeRaw == "stopwatch" ? "stopwatch" : "countdown"
            idle.totalSeconds = min(720 * 60, max(60, nextPlan.totalSeconds))
            idle.frozenSeconds = idle.modeRaw == "countdown" ? idle.totalSeconds : 0
            idle.isFocusSession = true
            idle.nextPlan = nil
        } else if modeRaw == "countdown", let restore = restoreAfterFocusSeconds {
            idle.totalSeconds = max(60, restore)
            idle.frozenSeconds = idle.totalSeconds
        }
        // Retain the ended ID until the next start, never the old journal's plan.
        idle.restoreAfterFocusSeconds = nil
        idle.restagedAfterCompletion = true
        return idle
    }

    /// Legacy commands are hints, not a request to finish a reconstructed
    /// idle timer. Only an exact older ended snapshot can supply history.
    func legacyPendingCompletion(command: String, identityIfMissing: UUID? = nil) -> FocusWidgetPendingCompletion? {
        guard !isRunning, !isPaused, restagedAfterCompletion != true,
              sessionCompletedAt != nil, let sessionID = sessionID ?? identityIfMissing,
              command == "finish" || command == "finishCompleted" else { return nil }
        if command == "finishCompleted" {
            // A one-time old idle plan may have replaced frozen time with
            // its new total. Never infer a natural record from that plan.
            guard modeRaw == "countdown", frozenSeconds == 0 else { return nil }
        } else if modeRaw == "countdown" {
            guard frozenSeconds > 0, frozenSeconds <= totalSeconds else { return nil }
        } else {
            guard modeRaw == "stopwatch", frozenSeconds >= 0 else { return nil }
        }
        var ended = self
        ended.sessionID = sessionID
        let result = FocusWidgetPendingCompletion(id: sessionID, snapshot: ended,
                                                   completedNaturally: command == "finishCompleted")
        return result.isExactEndedEvent ? result : nil
    }

    /// A different live identity always wins; an idle identity wins only
    /// if it was published after this actual end. An older idle snapshot
    /// must not override an in-progress foreground completion retry.
    func supersedesCompletion(_ completion: FocusWidgetPendingCompletion) -> Bool {
        guard let sessionID, sessionID != completion.id else { return false }
        return isRunning || isPaused || updatedAt >= completion.snapshot.updatedAt
    }

    /// If the process stopped after recording an end event but before
    /// publishing idle, the queue owns that logical session's final state.
    /// Never apply an old end to a newly started session.
    func recoveringQueuedFinish(_ completion: FocusWidgetPendingCompletion) -> Self? {
        guard isRunning || isPaused || (sessionCompletedAt != nil && restagedAfterCompletion != true),
              let sessionID, completion.id == sessionID, completion.isExactEndedEvent else { return nil }
        return completion.snapshot.idleAfterOneTimeFocus()
    }

    /// The history already contains exactly this session. An app interruption
    /// between writing history and publishing idle must not resurrect it.
    /// Today's baseline comes from actual persisted records, not the stale
    /// running snapshot or the later recovery time.
    func recoveringRecordedFinish(recordID: UUID, completedAt: Date,
                                   todaySeconds: Int, at now: Date) -> Self? {
        guard isRunning || isPaused || (sessionCompletedAt != nil && restagedAfterCompletion != true),
              sessionID == recordID else { return nil }
        var idle = self
        idle.isRunning = false
        idle.isPaused = false
        idle.startDate = nil
        idle.endDate = nil
        idle.sessionCompletedAt = completedAt
        idle.todayFocusSeconds = max(0, todaySeconds)
        idle.updatedAt = now
        idle = idle.idleAfterOneTimeFocus()
        idle.frozenSeconds = idle.modeRaw == "countdown" ? idle.totalSeconds : 0
        return idle
    }

    static let idle = FocusWidgetSnapshot(
        modeRaw: "countdown",
        title: "FocusClock",
        colorHex: "7C9BCE",
        isRunning: false,
        isPaused: false,
        totalSeconds: 25 * 60,
        endDate: nil,
        startDate: nil,
        frozenSeconds: 25 * 60,
        updatedAt: Date(),
        todayFocusSeconds: 0,
        isFocusSession: true
    )
}

/// A widget completion is an event, not just the latest timer snapshot.
/// Keep it independently until the app has persisted it to focus history.
struct FocusWidgetPendingCompletion: Codable, Identifiable {
    let id: UUID
    var snapshot: FocusWidgetSnapshot
    var completedNaturally: Bool

    var isExactEndedEvent: Bool {
        guard snapshot.sessionID == id, !snapshot.isRunning, !snapshot.isPaused,
              snapshot.sessionCompletedAt != nil, snapshot.restagedAfterCompletion != true,
              snapshot.totalSeconds >= 0, snapshot.frozenSeconds >= 0 else { return false }
        if snapshot.modeRaw == "countdown" {
            return snapshot.frozenSeconds <= snapshot.totalSeconds &&
                (!completedNaturally || snapshot.frozenSeconds == 0)
        }
        return snapshot.modeRaw == "stopwatch" && !completedNaturally
    }

    var recordedSeconds: Int {
        snapshot.modeRaw == "countdown" ? max(0, snapshot.totalSeconds - snapshot.frozenSeconds)
                                           : max(0, snapshot.frozenSeconds)
    }

    var requiresHistoryRecord: Bool { (snapshot.isFocusSession ?? true) && recordedSeconds >= 10 }

    init(
        id: UUID? = nil,
        snapshot: FocusWidgetSnapshot,
        completedNaturally: Bool
    ) {
        self.id = id ?? snapshot.sessionID ?? UUID()
        self.snapshot = snapshot
        self.completedNaturally = completedNaturally
    }
}

/// A foreground completion can publish idle only when its exact record or
/// independently replayable journal was accepted. Neither failure is success.
enum FocusCompletionWriteOutcome: Equatable {
    case historyCommitted, journalRetained, blocked

    static func resolve(historyRequired: Bool = true, historyCommitted: Bool, journalCommitted: Bool) -> Self {
        if historyRequired && historyCommitted { return .historyCommitted }
        if journalCommitted { return .journalRetained }
        return .blocked
    }
}

/// An actual storage observation, not a rendered fallback. The original
/// bytes and effective logical owner guard a later foreground/intent write.
/// This compare-and-verify is serialized by our app-process MainActor; it is
/// not a claim that UserDefaults offers a cross-process transactional CAS.
struct FocusWidgetMutationRead {
    let snapshot: FocusWidgetSnapshot
    fileprivate let originalData: Data?
    var wasStored: Bool { originalData != nil }

    func matches(_ other: Self) -> Bool {
        originalData == other.originalData &&
        snapshot.sessionID == other.snapshot.sessionID &&
        snapshot.isRunning == other.snapshot.isRunning &&
        snapshot.isPaused == other.snapshot.isPaused &&
        snapshot.sessionCompletedAt == other.snapshot.sessionCompletedAt &&
        snapshot.restagedAfterCompletion == other.snapshot.restagedAfterCompletion &&
        snapshot.updatedAt == other.snapshot.updatedAt
    }

    var knownIdle: Bool { wasStored && !snapshot.isRunning && !snapshot.isPaused }

    /// Effective idle may exist only because a pending journal hides the
    /// still-active raw clock. Deleting history must not remove that last
    /// evidence of the terminal ID before raw storage has truly retired it.
    func mayRemoveHistory(_ id: UUID) -> Bool {
        guard let originalData else { return true } // a verified first-use absence
        guard let raw = try? JSONDecoder().decode(FocusWidgetSnapshot.self, from: originalData),
              raw.hasUsableClock else { return false }
        guard raw.sessionID == id else { return true }
        return !raw.isRunning && !raw.isPaused && raw.sessionCompletedAt != nil
            && raw.restagedAfterCompletion == true
    }

    func mayRetireActivity(_ id: UUID) -> Bool {
        guard wasStored else { return false }
        if snapshot.isRunning || snapshot.isPaused {
            guard let owner = snapshot.sessionID else { return false }
            return owner != id
        }
        return true
    }
}

enum FocusWidgetRenderAvailability: Equatable {
    case ready
    case noSharedContainer
    case unreadable
}

/// A missing first snapshot is a legitimate idle observation. A corrupt
/// or inaccessible snapshot has no reliable clock or action target.
struct FocusWidgetRenderSnapshot {
    let snapshot: FocusWidgetSnapshot
    let availability: FocusWidgetRenderAvailability

    static func placeholder(language: String = Locale.preferredLanguages.first ?? "en") -> Self {
        resolve(sharedContainerAvailable: true, observation:
            FocusWidgetMutationRead(snapshot: .idle, originalData: nil), language: language)
    }

    static func resolve(sharedContainerAvailable: Bool, observation: FocusWidgetMutationRead?,
                        language: String = Locale.preferredLanguages.first ?? "en") -> Self {
        let systemCode = String(language.lowercased().prefix(2))
        let fallbackLanguage = ["zh", "en", "ko", "ja", "ru"].contains(systemCode)
            ? (systemCode == "zh" ? "zh-Hans" : systemCode) : "en"
        var fallback = FocusWidgetSnapshot.idle
        fallback.languageRaw = fallbackLanguage
        guard sharedContainerAvailable else { return Self(snapshot: fallback, availability: .noSharedContainer) }
        guard let observation else { return Self(snapshot: fallback, availability: .unreadable) }
        var snapshot = observation.snapshot
        if snapshot.languageRaw == nil { snapshot.languageRaw = fallbackLanguage }
        return Self(snapshot: snapshot, availability: .ready)
    }
}

enum FocusWidgetSharedStore {
    static let suiteName = "group.com.focusclock.user.app"
    // UserDefaults(suiteName:) can produce an object even when sideloaded
    // signing did not grant the shared container. Never pretend that such
    // isolated defaults are a usable cross-process state channel.
    static var isSharedContainerAvailable: Bool {
        FileManager.default.containerURL(forSecurityApplicationGroupIdentifier: suiteName) != nil
    }

    static var storageDefaults: UserDefaults? {
        if isSharedContainerAvailable { return UserDefaults(suiteName: suiteName) }
        // LiveActivityIntent executes in the application process: persist
        // the real session locally if App Group is absent. Extensions must
        // not write isolated snapshots that falsely appear to be synchronized.
        return Bundle.main.bundleURL.pathExtension == "appex" ? nil : .standard
    }

    static let snapshotKey = "focusclock.widget.snapshot.v1"
    static let commandKey = "focusclock.widget.command.v1"
    // One key per finish event avoids cross-process read/modify/write races.
    // Keep the old array key solely to migrate any queue written by an
    // intermediate build before this per-event format was introduced.
    static let pendingCompletionsKey = "focusclock.widget.pending-completions.v1"
    static let pendingCompletionKeyPrefix = "focusclock.widget.pending-completion.v2."

    /// Journal the first actual end for this logical session and return the
    /// verified authoritative event. A retry never overwrites its time or
    /// attribution. On failure the caller must not discard the active plan.
    @discardableResult
    static func enqueuePendingCompletion(_ completion: FocusWidgetPendingCompletion) -> FocusWidgetPendingCompletion? {
        enqueuePendingCompletion(completion, in: storageDefaults)
    }

    @discardableResult
    static func enqueuePendingCompletion(_ completion: FocusWidgetPendingCompletion,
                                         in defaults: UserDefaults?) -> FocusWidgetPendingCompletion? {
        guard let defaults, completion.isExactEndedEvent else { return nil }
        let key = pendingCompletionKeyPrefix + completion.id.uuidString
        if let existing = defaults.object(forKey: key) {
            guard let original = existing as? Data,
                  let event = try? JSONDecoder().decode(FocusWidgetPendingCompletion.self, from: original),
                  event.id == completion.id, event.isExactEndedEvent else { return nil }
            return event
        }
        var authoritative = completion
        if let legacyBytes = defaults.data(forKey: pendingCompletionsKey),
           let legacy = try? JSONDecoder().decode([FocusWidgetPendingCompletion].self, from: legacyBytes),
           legacy.contains(where: { $0.id == completion.id }) {
            // A prior first event can still be in the old array before
            // migration. Commit that exact event, not a later duplicate.
            guard let first = pendingCompletion(for: completion.id, in: defaults) else { return nil }
            authoritative = first
        }
        guard let data = try? JSONEncoder().encode(authoritative) else { return nil }
        defaults.set(data, forKey: key)
        guard defaults.data(forKey: key) == data else { return nil }
        return authoritative
    }

    private static func migrateLegacyPendingCompletions(in defaults: UserDefaults) {
        guard let legacyData = defaults.data(forKey: pendingCompletionsKey),
              let legacy = try? JSONDecoder().decode([FocusWidgetPendingCompletion].self, from: legacyData) else {
            return
        }
        // Older journals can predate the snapshot's logical ID. Normalize
        // only a missing ID, never replace a conflicting identity or remove
        // the legacy array while any event is still uncommitted.
        var remaining: [FocusWidgetPendingCompletion] = []
        for var event in legacy {
            if event.snapshot.sessionID == nil { event.snapshot.sessionID = event.id }
            if enqueuePendingCompletion(event, in: defaults) == nil { remaining.append(event) }
        }
        if remaining.isEmpty {
            defaults.removeObject(forKey: pendingCompletionsKey)
        } else if remaining.count < legacy.count,
                  let data = try? JSONEncoder().encode(remaining) {
            defaults.set(data, forKey: pendingCompletionsKey)
        }
    }

    /// Read without removing. Each event has its own key, so a simultaneous
    /// widget finish cannot be overwritten by another event's acknowledgement.
    static func loadPendingCompletions() -> [FocusWidgetPendingCompletion] {
        guard let defaults = storageDefaults else { return [] }
        migrateLegacyPendingCompletions(in: defaults)
        return defaults.dictionaryRepresentation().keys
            .filter { $0.hasPrefix(pendingCompletionKeyPrefix) }
            .compactMap { key -> FocusWidgetPendingCompletion? in
                guard let data = defaults.data(forKey: key),
                      let event = try? JSONDecoder().decode(FocusWidgetPendingCompletion.self, from: data),
                      key == pendingCompletionKeyPrefix + event.id.uuidString,
                      event.isExactEndedEvent else { return nil }
                return event
            }
            .sorted {
                if $0.snapshot.updatedAt != $1.snapshot.updatedAt {
                    return $0.snapshot.updatedAt < $1.snapshot.updatedAt
                }
                return $0.id.uuidString < $1.id.uuidString
            }
    }

    /// Remove only individually keyed events that have already been persisted.
    /// New events use different keys and cannot be lost during acknowledgement.
    @discardableResult
    static func acknowledgePendingCompletions(_ ids: Set<UUID>) -> Bool {
        acknowledgePendingCompletions(ids, in: storageDefaults)
    }

    @discardableResult
    static func acknowledgePendingCompletions(_ ids: Set<UUID>, in defaults: UserDefaults?) -> Bool {
        guard !ids.isEmpty else { return true }
        guard let defaults else { return false }
        // A partially migrated legacy array may still contain an
        // acknowledged ID. Remove it there as well before dropping its
        // independent key, so a later retry cannot resurrect the event.
        if let data = defaults.data(forKey: pendingCompletionsKey),
           let legacy = try? JSONDecoder().decode([FocusWidgetPendingCompletion].self, from: data) {
            let remaining = legacy.filter { !ids.contains($0.id) }
            if remaining.isEmpty { defaults.removeObject(forKey: pendingCompletionsKey) }
            else if let encoded = try? JSONEncoder().encode(remaining) {
                defaults.set(encoded, forKey: pendingCompletionsKey)
            }
        }
        for id in ids {
            defaults.removeObject(forKey: pendingCompletionKeyPrefix + id.uuidString)
        }
        let legacyRemaining = defaults.data(forKey: pendingCompletionsKey)
            .flatMap { try? JSONDecoder().decode([FocusWidgetPendingCompletion].self, from: $0) } ?? []
        return ids.allSatisfy { defaults.object(forKey: pendingCompletionKeyPrefix + $0.uuidString) == nil }
            && legacyRemaining.allSatisfy { !ids.contains($0.id) }
    }

    /// The user is explicitly deleting an already committed history row.
    /// Do not drop its journal while the same raw timer can still resurrect
    /// after process exit. An unknown old queue is not verified absent.
    @discardableResult
    static func acknowledgeForHistoryRemoval(_ id: UUID) -> Bool {
        acknowledgeForHistoryRemoval(id, in: storageDefaults)
    }

    @discardableResult
    static func acknowledgeForHistoryRemoval(_ id: UUID, in defaults: UserDefaults?) -> Bool {
        guard let defaults, let before = readForMutation(in: defaults),
              before.mayRemoveHistory(id), readableLegacyQueue(in: defaults) else { return false }
        guard acknowledgePendingCompletions([id], in: defaults) else { return false }
        // Even if acknowledgement succeeded, retain the real history row
        // if a later read no longer proves the raw owner is retired.
        return readForMutation(in: defaults)?.mayRemoveHistory(id) == true
            && readableLegacyQueue(in: defaults)
    }

    private static func readableLegacyQueue(in defaults: UserDefaults) -> Bool {
        guard let stored = defaults.object(forKey: pendingCompletionsKey) else { return true }
        guard let data = stored as? Data,
              (try? JSONDecoder().decode([FocusWidgetPendingCompletion].self, from: data)) != nil else { return false }
        return true
    }

    static func clearPendingCompletions() {
        guard let defaults = storageDefaults else { return }
        defaults.removeObject(forKey: pendingCompletionsKey)
        for key in defaults.dictionaryRepresentation().keys where key.hasPrefix(pendingCompletionKeyPrefix) {
            defaults.removeObject(forKey: key)
        }
    }

    static func postCommand(_ action: String) {
        guard let defaults = storageDefaults else { return }
        defaults.set(["action": action, "id": UUID().uuidString], forKey: commandKey)
    }

    struct Command: Equatable {
        let action: String
        let id: String?
    }

    static func peekCommand() -> Command? {
        guard let defaults = storageDefaults, let payload = defaults.dictionary(forKey: commandKey),
              let action = payload["action"] as? String else { return nil }
        return Command(action: action, id: payload["id"] as? String)
    }

    static func consumeCommand(_ expected: Command? = nil) -> String? {
        guard let defaults = storageDefaults, let command = peekCommand(),
              expected == nil || expected == command else { return nil }
        defaults.removeObject(forKey: commandKey)
        return command.action
    }

    @discardableResult
    static func save(_ snapshot: FocusWidgetSnapshot) -> Bool {
        save(snapshot, in: storageDefaults)
    }

    @discardableResult
    static func save(_ snapshot: FocusWidgetSnapshot, in defaults: UserDefaults?) -> Bool {
        guard let observed = readForMutation(in: defaults) else { return false }
        return commit(snapshot, basedOn: observed, in: defaults)
    }

    @discardableResult
    static func commit(_ snapshot: FocusWidgetSnapshot, basedOn expected: FocusWidgetMutationRead) -> Bool {
        commit(snapshot, basedOn: expected, in: storageDefaults)
    }

    @discardableResult
    static func commit(_ snapshot: FocusWidgetSnapshot, basedOn expected: FocusWidgetMutationRead,
                       in defaults: UserDefaults?) -> Bool {
        guard let defaults, snapshot.hasUsableClock,
              let latest = readForMutation(in: defaults), latest.matches(expected),
              let data = try? JSONEncoder().encode(snapshot) else { return false }
        defaults.set(data, forKey: snapshotKey)
        return defaults.data(forKey: snapshotKey) == data
    }

    /// Rendering must never rewrite, consume, or invent an ended event.
    /// A corrupt new key deliberately blocks fallback to an older duplicate;
    /// an unmigrated legacy array retains its first exact event, not its last.
    static func pendingCompletion(for id: UUID, in defaults: UserDefaults) -> FocusWidgetPendingCompletion? {
        let key = pendingCompletionKeyPrefix + id.uuidString
        let decoder = JSONDecoder()
        if let object = defaults.object(forKey: key) {
            guard let data = object as? Data,
                  let event = try? decoder.decode(FocusWidgetPendingCompletion.self, from: data),
                  event.id == id, event.isExactEndedEvent else { return nil }
            return event
        }
        guard let bytes = defaults.data(forKey: pendingCompletionsKey),
              let legacy = try? decoder.decode([FocusWidgetPendingCompletion].self, from: bytes),
              var event = legacy.first(where: { $0.id == id }) else { return nil }
        if event.snapshot.sessionID == nil { event.snapshot.sessionID = id }
        return event.isExactEndedEvent ? event : nil
    }

    static func readForMutation() -> FocusWidgetMutationRead? {
        readForMutation(in: storageDefaults)
    }

    static func readForMutation(in defaults: UserDefaults?) -> FocusWidgetMutationRead? {
        guard let defaults else { return nil }
        guard let object = defaults.object(forKey: snapshotKey) else {
            return FocusWidgetMutationRead(snapshot: .idle, originalData: nil)
        }
        guard let data = object as? Data,
              let snapshot = try? JSONDecoder().decode(FocusWidgetSnapshot.self, from: data),
              snapshot.hasUsableClock else { return nil }
        // A journaled terminal ID wins over a stale raw active snapshot.
        // Keep the raw bytes in the observation so a delayed operation
        // cannot overwrite a newer owner or changed phase.
        if snapshot.isRunning || snapshot.isPaused || (snapshot.sessionCompletedAt != nil && snapshot.restagedAfterCompletion != true),
           let id = snapshot.sessionID,
           let event = pendingCompletion(for: id, in: defaults),
           let recovered = snapshot.recoveringQueuedFinish(event) {
            return FocusWidgetMutationRead(snapshot: recovered, originalData: data)
        }
        return FocusWidgetMutationRead(snapshot: snapshot, originalData: data)
    }

    static func readForRender() -> FocusWidgetRenderSnapshot {
        let shared = isSharedContainerAvailable
        let observation = shared ? readForMutation(in: UserDefaults(suiteName: suiteName)) : nil
        return FocusWidgetRenderSnapshot.resolve(sharedContainerAvailable: shared, observation: observation)
    }

    static func load() -> FocusWidgetSnapshot {
        // Renderers may display an idle placeholder. Mutation and Activity
        // ownership code must use the optional actual storage observation.
        readForMutation()?.snapshot ?? .idle
    }
}
