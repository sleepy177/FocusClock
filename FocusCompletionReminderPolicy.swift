import Foundation

/// Device-local countdown reminder policy. No timer state or health/task
/// content is written by this layer. It consumes only verified clock reads.
struct FocusCompletionReminderPlan: Codable, Equatable {
    let sessionID: UUID
    let deadline: Date
    let isBreak: Bool
    let language: String
    let sound: Bool

    var identifier: String { FocusCompletionReminderPolicy.identifier(for: sessionID) }

    var title: String {
        switch language {
        case "en": return isBreak ? "Break time is up" : "Focus time is up"
        case "ko": return isBreak ? "휴식 시간 종료" : "집중 시간 종료"
        case "ja": return isBreak ? "休憩時間が終わりました" : "集中時間が終わりました"
        case "ru": return isBreak ? "Время отдыха вышло" : "Время фокуса вышло"
        default: return isBreak ? "休息时间到了" : "专注时间到了"
        }
    }

    var body: String {
        switch language {
        case "en": return isBreak ? "Return when you’re ready." : "Take a moment and choose what’s next."
        case "ko": return isBreak ? "준비되면 돌아오세요." : "잠시 쉬고 다음 일을 선택하세요."
        case "ja": return isBreak ? "準備ができたら戻りましょう。" : "ひと息ついて、次のことを選びましょう。"
        case "ru": return isBreak ? "Возвращайтесь, когда будете готовы." : "Отдохните и выберите, что дальше."
        default: return isBreak ? "准备好了，再慢慢继续。" : "歇一会儿，按自己的节奏继续。"
        }
    }
}

enum FocusCompletionReminderDesire: Equatable {
    case holdUncertain
    case clear
    case schedule(FocusCompletionReminderPlan)
}

struct FocusCompletionReminderEntry {
    let identifier: String
    let plan: FocusCompletionReminderPlan?
}

struct FocusCompletionReminderChanges: Equatable {
    let remove: [String]
    let schedule: FocusCompletionReminderPlan?
}

/// The notification delegate suppresses our owned reminder while the app
/// is foregrounded. A brief inactive sheet/Control Center is not a known
/// background interval, so it must not reset this process-local window.
struct FocusForegroundSoundWindow {
    private(set) var since: Date?

    mutating func becameActive(at now: Date) {
        if since == nil { since = now }
    }

    mutating func enteredBackground() {
        since = nil
    }
}

enum FocusCompletionReminderPolicy {
    static let enabledKey = "focusclock.notifications.completion.enabled.v1"
    static let everEnabledKey = "focusclock.notifications.completion.everEnabled.v1"
    static let soundKey = "zilvzhong.v7.soundEnabled"
    static let terminalKey = "focusclock.notifications.completion.ended.v1"
    static let acceptedKey = "focusclock.notifications.completion.accepted.v1"
    static let prefix = "focusclock.countdown.end.v1."

    static func identifier(for id: UUID) -> String { prefix + id.uuidString }
    static func isOwned(_ identifier: String) -> Bool {
        identifier.hasPrefix(prefix) && UUID(uuidString: String(identifier.dropFirst(prefix.count))) != nil
    }

    static func desire(enabled: Bool, authorized: Bool, observation: FocusWidgetMutationRead?,
                       terminalIDs: Set<UUID>, sound: Bool, now: Date) -> FocusCompletionReminderDesire {
        guard enabled, authorized else { return .clear }
        // A failed read is not proof that a previously scheduled real round
        // ended. Keep a known pending request and retry on the next sync.
        guard let observation else { return .holdUncertain }
        let snapshot = observation.snapshot
        guard observation.wasStored, snapshot.isRunning, !snapshot.isPaused,
              snapshot.modeRaw == "countdown", let id = snapshot.sessionID,
              !terminalIDs.contains(id), let end = snapshot.endDate, end > now else { return .clear }
        return .schedule(FocusCompletionReminderPlan(sessionID: id, deadline: end,
            isBreak: !(snapshot.isFocusSession ?? true), language: snapshot.languageRaw ?? "zh-Hans", sound: sound))
    }

    /// One owned request per actual logical countdown. Never remove other
    /// notification namespaces. Same-identifier changed deadlines replace
    /// the pending request, without a remove/add race on the same identifier.
    static func changes(desire: FocusCompletionReminderDesire, pending: [FocusCompletionReminderEntry],
                        delivered: [FocusCompletionReminderEntry]) -> FocusCompletionReminderChanges {
        let owned = pending.filter { isOwned($0.identifier) }
        switch desire {
        case .holdUncertain: return FocusCompletionReminderChanges(remove: [], schedule: nil)
        case .clear:
            return FocusCompletionReminderChanges(remove: Array(Set(owned.map(\.identifier))).sorted(), schedule: nil)
        case .schedule(let plan):
            var obsolete = Set(owned.filter { $0.identifier != plan.identifier }.map(\.identifier))
            // A previously delivered notification for this exact deadline
            // must not ring again due to a delayed update or wall-clock change.
            if delivered.contains(where: { $0.identifier == plan.identifier && $0.plan?.deadline == plan.deadline }) {
                if owned.contains(where: { $0.identifier == plan.identifier }) { obsolete.insert(plan.identifier) }
                return FocusCompletionReminderChanges(remove: obsolete.sorted(), schedule: nil)
            }
            let existing = owned.contains { $0.identifier == plan.identifier && $0.plan == plan }
            return FocusCompletionReminderChanges(remove: obsolete.sorted(), schedule: existing ? nil : plan)
        }
    }

    static func retainingTerminal(_ id: UUID, in existing: [UUID], limit: Int = 32) -> [UUID] {
        Array((existing.filter { $0 != id } + [id]).suffix(max(1, limit)))
    }

    /// Foreground arrivals are suppressed by the application notification
    /// delegate. A known continuous foreground deadline therefore needs
    /// the selected app sound even when the timer callback was delayed.
    /// Only an actual background/unknown interval may use the accepted
    /// reminder's late-return heuristic; acceptance is not delivery proof.
    static func shouldPlayForegroundSound(enabled: Bool, sessionID: UUID, completedAt: Date?,
                                          now: Date, accepted: FocusCompletionReminderPlan?,
                                          foregroundSince: Date? = nil) -> Bool {
        guard enabled else { return false }
        if let completedAt, let foregroundSince, foregroundSince <= completedAt, completedAt <= now {
            return true
        }
        guard let completedAt, let accepted, accepted.sessionID == sessionID, accepted.sound,
              abs(accepted.deadline.timeIntervalSince(completedAt)) < 0.1,
              now.timeIntervalSince(completedAt) > 2 else { return true }
        return false
    }
}
