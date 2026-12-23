import Foundation

/// Merges overlapping HealthKit sleep intervals so samples from multiple
/// devices or sources cannot inflate the user's total sleep duration.
enum SleepIntervalMerger {
    static func totalDuration(_ intervals: [DateInterval]) -> TimeInterval {
        let sorted = intervals
            .filter { $0.end > $0.start }
            .sorted { $0.start < $1.start }
        guard let first = sorted.first else { return 0 }

        var currentStart = first.start
        var currentEnd = first.end
        var total: TimeInterval = 0

        for interval in sorted.dropFirst() {
            if interval.start <= currentEnd {
                currentEnd = max(currentEnd, interval.end)
            } else {
                total += currentEnd.timeIntervalSince(currentStart)
                currentStart = interval.start
                currentEnd = interval.end
            }
        }

        return total + currentEnd.timeIntervalSince(currentStart)
    }
}

/// Median helpers for confidence-gated, day-weighted personal baselines.
enum BaselineMath {
    static func median(_ values: [Double], minimumCount: Int = 1) -> Double? {
        let sorted = values.filter { $0.isFinite && $0 >= 0 }.sorted()
        guard sorted.count >= minimumCount else { return nil }
        let middle = sorted.count / 2
        if sorted.count.isMultiple(of: 2) {
            return (sorted[middle - 1] + sorted[middle]) / 2
        }
        return sorted[middle]
    }

    /// Each calendar day contributes one value, regardless of how many
    /// samples a device recorded on that day.
    static func medianOfDailySamples(
        _ dailySamples: [Date: [Double]],
        minimumDays: Int = 3
    ) -> Double? {
        let dailyMedians = dailySamples.values.compactMap { median($0) }
        return median(dailyMedians, minimumCount: minimumDays)
    }
}

/// User-derived signals. HealthKit values are optional and remain local by default.
struct MoriUserSignals: Codable, Equatable {
    enum FocusPhase: String, Codable {
        case inactive
        case preparing
        case focusing
        case paused
        case completed
        case interrupted
    }

    var focusPhase: FocusPhase = .inactive
    var recentFocusMinutes: Double?
    var recentInterruptionRate: Double?
    var currentTaskCategory: String?
    var currentTaskLoad: String?
    var plannedFocusMinutes: Double?
    var readiness: MoriReadiness?
    var observedAt: Date = Date()

    /// A readiness estimate is useful only when the source provides enough data.
    struct MoriReadiness: Codable, Equatable {
        enum Level: String, Codable {
            case low
            case moderate
            case high
        }

        var level: Level
        var confidence: Double
        var source: String

        var normalizedConfidence: Double {
            min(1, max(0, confidence))
        }
    }
}

/// Mori's own continuity. These values are not measurements of the user's health.
struct MoriIndividualState: Codable, Equatable {
    enum Activity: String, Codable {
        case resting
        case observing
        case curious
        case stretching
        case settling
    }

    var activity: Activity = .observing
    var activityTendency: Double = 0.5
    var restTendency: Double = 0.5
    var curiosity: Double = 0.5
    var interactionCount: Int = 0
    var lastInteractionAt: Date?
    /// Timestamp of the last event that changed Mori's internal tendencies.
    /// Optional to preserve decoding of previously persisted state.
    var lastStateChangeAt: Date?
    var lastActionAt: Date?
    var lastAction: MoriAction = .quietIdle
    /// Prevent repeated HealthKit snapshots with the same category from
    /// accumulating the same behavioral influence.
    var lastAppliedReadinessLevel: MoriUserSignals.MoriReadiness.Level?

    init(
        activity: Activity = .observing,
        activityTendency: Double = 0.5,
        restTendency: Double = 0.5,
        curiosity: Double = 0.5,
        interactionCount: Int = 0,
        lastInteractionAt: Date? = nil,
        lastStateChangeAt: Date? = nil,
        lastActionAt: Date? = nil,
        lastAction: MoriAction = .quietIdle,
        lastAppliedReadinessLevel: MoriUserSignals.MoriReadiness.Level? = nil
    ) {
        self.activity = activity
        self.activityTendency = min(1, max(0, activityTendency))
        self.restTendency = min(1, max(0, restTendency))
        self.curiosity = min(1, max(0, curiosity))
        self.interactionCount = max(0, interactionCount)
        self.lastInteractionAt = lastInteractionAt
        self.lastStateChangeAt = lastStateChangeAt
        self.lastActionAt = lastActionAt
        self.lastAction = lastAction
        self.lastAppliedReadinessLevel = lastAppliedReadinessLevel
    }
}

struct MoriBehaviorContext: Equatable {
    var isAppVisible: Bool
    var isFocusActive: Bool
    var isBreakActive: Bool
    var isQuietModeEnabled: Bool
    var allowsProactiveBehavior: Bool
    var reduceMotion: Bool
    var userDidInteract: Bool
    var now: Date

    init(
        isAppVisible: Bool,
        isFocusActive: Bool,
        isBreakActive: Bool = false,
        isQuietModeEnabled: Bool = false,
        allowsProactiveBehavior: Bool = true,
        reduceMotion: Bool = false,
        userDidInteract: Bool = false,
        now: Date = Date()
    ) {
        self.isAppVisible = isAppVisible
        self.isFocusActive = isFocusActive
        self.isBreakActive = isBreakActive
        self.isQuietModeEnabled = isQuietModeEnabled
        self.allowsProactiveBehavior = allowsProactiveBehavior
        self.reduceMotion = reduceMotion
        self.userDidInteract = userDidInteract
        self.now = now
    }
}

enum MoriEnergyBand: String, Codable {
    case low
    case balanced
    case high
}

enum MoriAction: String, Codable, CaseIterable {
    case quietIdle
    case breathe
    case blink
    case observe
    case curiousLook
    case stretch
    case settle
    case acknowledgeTouch
    case supportivePresence
    case rest

    init(from decoder: Decoder) throws {
        let container = try decoder.singleValueContainer()
        let value = try container.decode(String.self)
        if value == "adjustCape" {
            self = .settle
        } else if let action = MoriAction(rawValue: value) {
            self = action
        } else {
            throw DecodingError.dataCorruptedError(
                in: container,
                debugDescription: "Unknown MoriAction value: \(value)"
            )
        }
    }

    func encode(to encoder: Encoder) throws {
        var container = encoder.singleValueContainer()
        try container.encode(rawValue)
    }
}

struct MoriBehaviorFrame: Equatable {
    let action: MoriAction
    let motionIntensity: Double
    let actionCooldown: TimeInterval
    let mayInitiateInteraction: Bool
    let userInfluence: Double
    let explanation: String
}

enum MoriBehaviorEvent {
    case userInteraction
    case focusStarted
    case focusPaused
    case focusResumed
    case focusCompleted(minutes: Double)
    case focusInterrupted(minutes: Double)
    case readinessChanged(MoriUserSignals.MoriReadiness.Level)
}

/// Deterministic behavior policy. It intentionally does not render animation;
/// it decides what Mori is doing, leaving motion to the animation layer.
enum MoriBehaviorEngine {
    /// Updates Mori's own continuity in response to events. User measurements
    /// influence tendencies, but never overwrite Mori's individual state.
    static func applying(
        _ event: MoriBehaviorEvent,
        to current: MoriIndividualState,
        at now: Date = Date()
    ) -> MoriIndividualState {
        var next = current
        if case .readinessChanged(let incomingLevel) = event,
           current.lastAppliedReadinessLevel == incomingLevel {
            return current
        }
        next.lastStateChangeAt = now
        switch event {
        case .userInteraction:
            next.interactionCount += 1
            next.lastInteractionAt = now
            next.curiosity = min(1, next.curiosity + 0.12)
            switch next.interactionCount % 3 {
            case 1: next.activity = .curious
            case 2: next.activity = .stretching
            default: next.activity = .settling
            }
        case .focusStarted, .focusResumed:
            next.activity = .observing
            next.activityTendency = min(1, next.activityTendency + 0.025)
        case .focusPaused:
            next.activity = .settling
            next.restTendency = min(1, next.restTendency + 0.04)
        case .focusCompleted(let minutes):
            next.activity = minutes >= 20 ? .stretching : .curious
            next.activityTendency = min(1, next.activityTendency + (minutes >= 20 ? 0.08 : 0.03))
            next.restTendency = min(1, next.restTendency + 0.035)
            next.curiosity = min(1, next.curiosity + 0.025)
        case .focusInterrupted(let minutes):
            next.activity = .settling
            next.restTendency = min(1, next.restTendency + (minutes < 5 ? 0.10 : 0.06))
            next.activityTendency = max(0, next.activityTendency - 0.025)
        case .readinessChanged(let level):
            next.lastAppliedReadinessLevel = level
            switch level {
            case .low:
                next.restTendency = min(1, next.restTendency + 0.10)
                next.activityTendency = max(0, next.activityTendency - 0.025)
                if next.restTendency >= 0.62 { next.activity = .resting }
            case .moderate:
                next.restTendency += (0.5 - next.restTendency) * 0.12
                next.activityTendency += (0.5 - next.activityTendency) * 0.12
            case .high:
                next.activityTendency = min(1, next.activityTendency + 0.09)
                next.restTendency = max(0, next.restTendency - 0.025)
                if next.activityTendency >= 0.62 { next.activity = .stretching }
            }
        }
        next.activityTendency = min(1, max(0, next.activityTendency))
        next.restTendency = min(1, max(0, next.restTendency))
        next.curiosity = min(1, max(0, next.curiosity))
        return next
    }

    /// Lets Mori's internal tendencies settle naturally when there are no new events.
    /// This is a presentation-time decay only; it never changes or uploads user data.
    static func decayed(_ state: MoriIndividualState, at now: Date) -> MoriIndividualState {
        var next = state
        let referenceDate = state.lastStateChangeAt ?? state.lastInteractionAt ?? now
        let elapsed = max(0, now.timeIntervalSince(referenceDate))
        let tendencyRetention = pow(0.5, elapsed / (6 * 60 * 60))
        let curiosityRetention = pow(0.5, elapsed / (3 * 60 * 60))
        next.activityTendency = 0.5 + (state.activityTendency - 0.5) * tendencyRetention
        next.restTendency = 0.5 + (state.restTendency - 0.5) * tendencyRetention
        next.curiosity = 0.5 + (state.curiosity - 0.5) * curiosityRetention

        // Let temporary moods resolve as their underlying tendencies settle.
        switch state.activity {
        case .resting where next.restTendency <= 0.55:
            next.activity = .observing
        case .stretching where next.activityTendency <= 0.55:
            next.activity = .observing
        case .curious where next.curiosity <= 0.55:
            next.activity = .observing
        case .settling where next.restTendency <= 0.515:
            next.activity = .observing
        default:
            break
        }
        return next
    }

    /// Maps Mori's slowly changing internal tendencies to the three canonical poses.
    /// Contextual events and instant actions never directly select an energy pose.
    static func energyBand(for state: MoriIndividualState, at now: Date = Date()) -> MoriEnergyBand {
        let settled = decayed(state, at: now)
        if settled.restTendency >= 0.62 && settled.restTendency > settled.activityTendency {
            return .low
        }
        if settled.activityTendency >= 0.62 && settled.activityTendency > settled.restTendency {
            return .high
        }
        return .balanced
    }

    /// Records an emitted action so the next decision can enforce its cooldown.
    /// Quiet idle frames and repeated identical actions must not reset the cooldown clock.
    static func recording(_ action: MoriAction, in state: MoriIndividualState, at now: Date = Date()) -> MoriIndividualState {
        guard action != .quietIdle, action != state.lastAction else { return state }
        var next = state
        next.lastAction = action
        next.lastActionAt = now
        return next
    }

    static func makeFrame(
        user: MoriUserSignals,
        individual currentIndividual: MoriIndividualState,
        context: MoriBehaviorContext
    ) -> MoriBehaviorFrame {
        let individual = decayed(currentIndividual, at: context.now);
        let readinessInfluence = user.readiness.map {
            $0.normalizedConfidence * 0.35
        } ?? 0
        let focusInfluence = user.focusPhase == .focusing ? 0.45 : 0.15
        let interruptionInfluence = min(0.12, max(0, user.recentInterruptionRate ?? 0) * 0.12)
        let historyInfluence = min(0.10, max(0, user.recentFocusMinutes ?? 0) / 300.0 * 0.10)
        let taskInfluence = user.currentTaskLoad == "high" ? 0.08 : (user.currentTaskLoad == "recovery" ? 0.02 : 0.04)
        let planInfluence = min(0.05, max(0, user.plannedFocusMinutes ?? 0) / 120.0 * 0.05)
        let userInfluence = min(0.90, focusInfluence + readinessInfluence + interruptionInfluence + historyInfluence + taskInfluence + planInfluence)

        guard context.isAppVisible else {
            return frame(.quietIdle, intensity: 0, cooldown: 60,
                         proactive: false, influence: userInfluence,
                         explanation: "App is not visible; preserve continuity without animating.")
        }

        if context.reduceMotion {
            return frame(.quietIdle, intensity: 0.12, cooldown: 30,
                         proactive: false, influence: userInfluence,
                         explanation: "Reduce Motion is enabled.")
        }

        if context.userDidInteract {
            return frame(.acknowledgeTouch, intensity: 0.72, cooldown: 4,
                         proactive: false, influence: userInfluence,
                         explanation: "Respond to direct user interaction.")
        }

        if context.isBreakActive {
            return frame(.rest, intensity: 0.20, cooldown: 26,
                         proactive: false, influence: userInfluence,
                         explanation: "Mori settles into a quiet rest while the user is on a break.")
        }

        if context.isFocusActive || user.focusPhase == .focusing {
            let intensity = user.currentTaskLoad == "high" ? 0.12 : 0.16
            return frame(.supportivePresence, intensity: intensity, cooldown: 18,
                         proactive: false, influence: userInfluence,
                         explanation: "Stay visibly present while keeping focus interruptions low.")
        }

        if context.isQuietModeEnabled {
            return frame(.quietIdle, intensity: 0.12, cooldown: 24,
                         proactive: false, influence: userInfluence,
                         explanation: "Quiet mode suppresses autonomous behavior.")
        }

        if !context.allowsProactiveBehavior {
            return frame(.quietIdle, intensity: 0.10, cooldown: 30,
                         proactive: false, influence: userInfluence,
                         explanation: "Autonomous gestures are disabled by the user.")
        }

        if user.focusPhase == .paused {
            return frame(.observe, intensity: 0.20, cooldown: 22,
                         proactive: false, influence: userInfluence,
                         explanation: "The focus session is paused; Mori stays nearby without urging the user on.")
        }

        // Autonomous gestures respect the cooldown of the previous action.
        // Direct touch, focus, break, visibility and quiet-mode responses above
        // remain immediate so cooldown never delays an explicit user-facing state.
        func autonomousFrame(
            _ action: MoriAction,
            intensity: Double,
            cooldown: TimeInterval,
            proactive: Bool,
            influence: Double,
            explanation: String
        ) -> MoriBehaviorFrame {
            if action == currentIndividual.lastAction {
                return frame(action, intensity: intensity, cooldown: cooldown,
                             proactive: proactive, influence: influence,
                             explanation: explanation)
            }

            let elapsedSincePreviousAction: TimeInterval
            if let lastActionAt = currentIndividual.lastActionAt,
               lastActionAt <= context.now {
                elapsedSincePreviousAction = max(0, context.now.timeIntervalSince(lastActionAt))
            } else {
                // Missing or future timestamps must not freeze Mori's behavior.
                elapsedSincePreviousAction = .infinity
            }

            let previousCooldown: TimeInterval
            switch currentIndividual.lastAction {
            case .quietIdle: previousCooldown = 0
            case .breathe: previousCooldown = 14
            case .blink: previousCooldown = 8
            case .observe: previousCooldown = 18
            case .curiousLook: previousCooldown = 34
            case .stretch: previousCooldown = 20
            case .settle: previousCooldown = 24
            case .acknowledgeTouch: previousCooldown = 1.4
            case .supportivePresence: previousCooldown = 18
            case .rest: previousCooldown = 26
            }

            if elapsedSincePreviousAction < previousCooldown {
                return frame(.quietIdle, intensity: 0.12,
                             cooldown: previousCooldown - elapsedSincePreviousAction,
                             proactive: false, influence: influence,
                             explanation: "Mori is allowing the previous gesture to settle before changing action.")
            }

            return frame(action, intensity: intensity, cooldown: cooldown,
                         proactive: proactive, influence: influence,
                         explanation: explanation)
        }

        if let interruptionRate = user.recentInterruptionRate,
           interruptionRate >= 0.5,
           (user.recentFocusMinutes ?? 0) < 90,
           individual.restTendency >= 0.48 {
            return autonomousFrame(.settle, intensity: 0.22, cooldown: 24,
                         proactive: false, influence: userInfluence,
                         explanation: "Recent interrupted sessions gently bias Mori toward a calmer settling action.")
        }

        let elapsed: TimeInterval
        if let lastActionAt = individual.lastActionAt, lastActionAt <= context.now {
            elapsed = max(0, context.now.timeIntervalSince(lastActionAt))
        } else {
            // Missing or future action timestamps must not suppress the idle rhythm.
            elapsed = .infinity
        }
        let interactionElapsed = context.now.timeIntervalSince(individual.lastInteractionAt ?? .distantPast)

        if let readiness = user.readiness, readiness.normalizedConfidence >= 0.65 {
            switch readiness.level {
            case .low:
                if individual.restTendency >= 0.45 {
                    return autonomousFrame(.rest, intensity: 0.24, cooldown: 26,
                                 proactive: false, influence: userInfluence,
                                 explanation: "Reliable low-readiness trend gently biases Mori toward rest.")
                }
            case .high:
                if individual.activityTendency >= 0.45 {
                    return autonomousFrame(.stretch, intensity: 0.42, cooldown: 20,
                                 proactive: false, influence: userInfluence,
                                 explanation: "Reliable high-readiness trend gently supports more active movement.")
                }
            case .moderate:
                break
            }
        }

        if context.allowsProactiveBehavior,
           interactionElapsed >= 180,
           individual.curiosity >= 0.72,
           elapsed >= 45 {
            return autonomousFrame(.curiousLook, intensity: 0.30, cooldown: 34,
                         proactive: true, influence: userInfluence,
                         explanation: "After a long quiet interval, Mori may make one small autonomous observation.")
        }

        let minimumSettleInterval: TimeInterval
        switch individual.lastAction {
        case .acknowledgeTouch:
            // Let the initial touch expression flow into Mori's curious look
            // as soon as the touch response has settled.
            minimumSettleInterval = 1.4
        case .curiousLook:
            minimumSettleInterval = 18
        default:
            minimumSettleInterval = 8
        }
        if elapsed < minimumSettleInterval {
            return autonomousFrame(.quietIdle, intensity: 0.18, cooldown: minimumSettleInterval - elapsed,
                         proactive: false, influence: userInfluence,
                         explanation: "Avoid repeating the previous action too soon.")
        }

        // A slow, deterministic idle rhythm gives Mori small independent
        // gestures between larger state-driven actions.
        let phaseOffset = (individual.interactionCount * 7) % 38
        let rhythmSlot = Int((context.now.timeIntervalSince1970 + Double(phaseOffset)) / 38) % 5
        if individual.activity == .observing {
            // Ambient breathing is only a baseline idle rhythm. It must not
            // override explicit curious, stretching, or settling states.
            switch rhythmSlot {
            case 0, 1:
                return autonomousFrame(.breathe, intensity: 0.22, cooldown: 14,
                             proactive: false, influence: userInfluence,
                             explanation: "Mori settles into a slow breathing rhythm.")
            case 2:
                return autonomousFrame(.observe, intensity: 0.24, cooldown: 18,
                             proactive: false, influence: userInfluence,
                             explanation: "Mori is quietly observing.")
            default:
                break
            }
        }

        switch individual.activity {
        case .resting:
            return autonomousFrame(.rest, intensity: 0.18, cooldown: 28,
                         proactive: false, influence: userInfluence,
                         explanation: "Mori is independently choosing a resting rhythm.")
        case .observing:
            return autonomousFrame(.observe, intensity: 0.25, cooldown: 18,
                         proactive: false, influence: userInfluence,
                         explanation: "Mori is quietly observing.")
        case .curious:
            return autonomousFrame(.curiousLook, intensity: 0.34, cooldown: 22,
                         proactive: false, influence: userInfluence,
                         explanation: "Mori's own curiosity drives a brief look-around.")
        case .stretching:
            return autonomousFrame(.stretch, intensity: 0.42, cooldown: 24,
                         proactive: false, influence: userInfluence,
                         explanation: "Mori is following its own activity rhythm.")
        case .settling:
            return autonomousFrame(.settle, intensity: 0.28, cooldown: 20,
                         proactive: false, influence: userInfluence,
                         explanation: "Mori is settling into a comfortable posture.")
        }
    }

    private static func frame(
        _ action: MoriAction,
        intensity: Double,
        cooldown: TimeInterval,
        proactive: Bool,
        influence: Double,
        explanation: String
    ) -> MoriBehaviorFrame {
        MoriBehaviorFrame(
            action: action,
            motionIntensity: min(1, max(0, intensity)),
            actionCooldown: max(0, cooldown),
            mayInitiateInteraction: proactive,
            userInfluence: min(1, max(0, influence)),
            explanation: explanation
        )
    }
}
