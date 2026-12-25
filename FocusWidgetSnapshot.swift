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

    func localized(_ zh: String, _ en: String, _ ko: String, _ ja: String, _ ru: String) -> String {
        switch languageRaw ?? "zh-Hans" {
        case "en": return en
        case "ko": return ko
        case "ja": return ja
        case "ru": return ru
        default: return zh
        }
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
        return idle
    }

    /// If the process stopped after recording an end event but before
    /// publishing idle, the queue owns that logical session's final state.
    /// Never apply an old end to a newly started session.
    func recoveringQueuedFinish(_ completion: FocusWidgetPendingCompletion) -> Self? {
        guard isRunning || isPaused, let sessionID,
              completion.id == sessionID, completion.snapshot.sessionID == sessionID,
              !completion.snapshot.isRunning, !completion.snapshot.isPaused,
              completion.snapshot.sessionCompletedAt != nil else { return nil }
        return completion.snapshot.idleAfterOneTimeFocus()
    }

    /// The history already contains exactly this session. An app interruption
    /// between writing history and publishing idle must not resurrect it.
    /// Today's baseline comes from actual persisted records, not the stale
    /// running snapshot or the later recovery time.
    func recoveringRecordedFinish(recordID: UUID, completedAt: Date,
                                   todaySeconds: Int, at now: Date) -> Self? {
        guard isRunning || isPaused, sessionID == recordID else { return nil }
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

    static func enqueuePendingCompletion(_ completion: FocusWidgetPendingCompletion) {
        guard let defaults = storageDefaults,
              let data = try? JSONEncoder().encode(completion) else { return }
        defaults.set(data, forKey: pendingCompletionKeyPrefix + completion.id.uuidString)
    }

    private static func migrateLegacyPendingCompletions(in defaults: UserDefaults) {
        guard let legacyData = defaults.data(forKey: pendingCompletionsKey),
              let legacy = try? JSONDecoder().decode([FocusWidgetPendingCompletion].self, from: legacyData) else {
            return
        }
        for completion in legacy {
            let key = pendingCompletionKeyPrefix + completion.id.uuidString
            if defaults.data(forKey: key) == nil,
               let data = try? JSONEncoder().encode(completion) {
                defaults.set(data, forKey: key)
            }
        }
        defaults.removeObject(forKey: pendingCompletionsKey)
    }

    /// Read without removing. Each event has its own key, so a simultaneous
    /// widget finish cannot be overwritten by another event's acknowledgement.
    static func loadPendingCompletions() -> [FocusWidgetPendingCompletion] {
        guard let defaults = storageDefaults else { return [] }
        migrateLegacyPendingCompletions(in: defaults)
        return defaults.dictionaryRepresentation().keys
            .filter { $0.hasPrefix(pendingCompletionKeyPrefix) }
            .compactMap { key -> FocusWidgetPendingCompletion? in
                guard let data = defaults.data(forKey: key) else { return nil }
                return try? JSONDecoder().decode(FocusWidgetPendingCompletion.self, from: data)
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
    static func acknowledgePendingCompletions(_ ids: Set<UUID>) {
        guard !ids.isEmpty,
              let defaults = storageDefaults else { return }
        for id in ids {
            defaults.removeObject(forKey: pendingCompletionKeyPrefix + id.uuidString)
        }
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

    static func consumeCommand() -> String? {
        guard let defaults = storageDefaults,
              let command = defaults.dictionary(forKey: commandKey),
              let action = command["action"] as? String else { return nil }
        defaults.removeObject(forKey: commandKey)
        return action
    }

    static func save(_ snapshot: FocusWidgetSnapshot) {
        guard let defaults = storageDefaults,
              let data = try? JSONEncoder().encode(snapshot) else { return }
        defaults.set(data, forKey: snapshotKey)
    }

    static func load() -> FocusWidgetSnapshot {
        guard let defaults = storageDefaults,
              let data = defaults.data(forKey: snapshotKey),
              let snapshot = try? JSONDecoder().decode(FocusWidgetSnapshot.self, from: data) else {
            return .idle
        }
        // A missing idle write must not make an already ended timer appear
        // active, including when a widget reads before the app is opened.
        // Read the independent event by exact identity; never consume it
        // from a rendering extension or overwrite a different session.
        if (snapshot.isRunning || snapshot.isPaused), let id = snapshot.sessionID {
            let decoder = JSONDecoder()
            let current = defaults.data(forKey: pendingCompletionKeyPrefix + id.uuidString)
                .flatMap { try? decoder.decode(FocusWidgetPendingCompletion.self, from: $0) }
            let legacy = current == nil ? defaults.data(forKey: pendingCompletionsKey)
                .flatMap { try? decoder.decode([FocusWidgetPendingCompletion].self, from: $0) } : nil
            let event = current ?? legacy?.last(where: { $0.id == id })
            if let event, let recovered = snapshot.recoveringQueuedFinish(event) {
                return recovered
            }
        }
        return snapshot
    }
}
