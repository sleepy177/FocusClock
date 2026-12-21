import Foundation

/// Read-only state shared by the app and the Home Screen widget.
/// The app remains the single source of truth for all timer calculations.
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
        updatedAt: Date()
    )
}

enum FocusWidgetSharedStore {
    static let suiteName = "group.com.focusclock.user.app"
    static let snapshotKey = "focusclock.widget.snapshot.v1"
    static let commandKey = "focusclock.widget.command.v1"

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
