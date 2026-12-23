import Foundation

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

    func localized(_ zh: String, _ en: String, _ ko: String, _ ja: String, _ ru: String) -> String {
        switch languageRaw ?? "zh-Hans" {
        case "en": return en
        case "ko": return ko
        case "ja": return ja
        case "ru": return ru
        default: return zh
        }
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
        let completed = max(0, todayFocusSeconds ?? 0)
        guard (isFocusSession ?? true), isRunning || isPaused else { return completed }
        let active: Int
        if modeRaw == "countdown" {
            active = min(max(0, totalSeconds), max(0, totalSeconds - remainingSeconds(at: now)))
        } else {
            active = elapsedSeconds(at: now)
        }
        return completed + active
    }

    /// Starts a widget-originated session using absolute dates, not a view animation.
    mutating func start(at now: Date) {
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
        updatedAt = now
        return true
    }

    /// Freezes the current session when the user ends it from a widget.
    /// Returns true only when a countdown has naturally reached zero.
    @discardableResult
    mutating func finish(at now: Date) -> Bool {
        guard isRunning || isPaused else { return false }
        let completedNaturally: Bool
        if modeRaw == "countdown" {
            let remaining = remainingSeconds(at: now)
            completedNaturally = isRunning && remaining == 0
            frozenSeconds = remaining
        } else {
            completedNaturally = false
            frozenSeconds = elapsedSeconds(at: now)
        }
        isRunning = false
        isPaused = false
        endDate = nil
        startDate = nil
        updatedAt = now
        return completedNaturally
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
        id: UUID = UUID(),
        snapshot: FocusWidgetSnapshot,
        completedNaturally: Bool
    ) {
        self.id = id
        self.snapshot = snapshot
        self.completedNaturally = completedNaturally
    }
}

enum FocusWidgetSharedStore {
    static let suiteName = "group.com.focusclock.user.app"
    static let snapshotKey = "focusclock.widget.snapshot.v1"
    static let commandKey = "focusclock.widget.command.v1"
    static let pendingCompletionsKey = "focusclock.widget.pending-completions.v1"

    static func enqueuePendingCompletion(_ completion: FocusWidgetPendingCompletion) {
        guard let defaults = UserDefaults(suiteName: suiteName) else { return }
        var pending: [FocusWidgetPendingCompletion] = []
        if let data = defaults.data(forKey: pendingCompletionsKey) {
            // Never overwrite an unreadable queue with a fresh one: that would
            // silently discard earlier finish events.
            guard let decoded = try? JSONDecoder().decode([FocusWidgetPendingCompletion].self, from: data) else {
                return
            }
            pending = decoded
        }
        pending.append(completion)
        guard let data = try? JSONEncoder().encode(pending) else { return }
        defaults.set(data, forKey: pendingCompletionsKey)
    }

    /// Read without removing. The app acknowledges events only after their
    /// corresponding history records have been persisted.
    static func loadPendingCompletions() -> [FocusWidgetPendingCompletion] {
        guard let defaults = UserDefaults(suiteName: suiteName),
              let data = defaults.data(forKey: pendingCompletionsKey),
              let pending = try? JSONDecoder().decode([FocusWidgetPendingCompletion].self, from: data) else {
            return []
        }
        return pending
    }

    /// Remove only the event IDs that were just persisted. A concurrent enqueue
    /// is preserved, and an app crash before acknowledgement leaves events intact.
    static func acknowledgePendingCompletions(_ ids: Set<UUID>) {
        guard !ids.isEmpty,
              let defaults = UserDefaults(suiteName: suiteName) else { return }
        guard let storedData = defaults.data(forKey: pendingCompletionsKey),
              let pending = try? JSONDecoder().decode([FocusWidgetPendingCompletion].self, from: storedData) else {
            return
        }
        let remaining = pending.filter { !ids.contains($0.id) }
        if remaining.isEmpty {
            defaults.removeObject(forKey: pendingCompletionsKey)
        } else if let data = try? JSONEncoder().encode(remaining) {
            defaults.set(data, forKey: pendingCompletionsKey)
        }
    }

    static func clearPendingCompletions() {
        UserDefaults(suiteName: suiteName)?.removeObject(forKey: pendingCompletionsKey)
    }

    static func postCommand(_ action: String) {
        guard let defaults = UserDefaults(suiteName: suiteName) else { return }
        defaults.set(["action": action, "id": UUID().uuidString], forKey: commandKey)
    }

    static func consumeCommand() -> String? {
        guard let defaults = UserDefaults(suiteName: suiteName),
              let command = defaults.dictionary(forKey: commandKey),
              let action = command["action"] as? String else { return nil }
        defaults.removeObject(forKey: commandKey)
        return action
    }

    static func save(_ snapshot: FocusWidgetSnapshot) {
        guard let defaults = UserDefaults(suiteName: suiteName),
              let data = try? JSONEncoder().encode(snapshot) else { return }
        defaults.set(data, forKey: snapshotKey)
    }

    static func load() -> FocusWidgetSnapshot {
        guard let defaults = UserDefaults(suiteName: suiteName),
              let data = defaults.data(forKey: snapshotKey),
              let snapshot = try? JSONDecoder().decode(FocusWidgetSnapshot.self, from: data) else {
            return .idle
        }
        return snapshot
    }
}
