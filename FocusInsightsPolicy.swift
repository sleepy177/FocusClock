import Foundation

/// Historical insight data is defined by recorded sessions, not by which
/// task happens to still exist in the current editable board.
struct FocusInsightSample {
    let id: UUID
    let taskID: UUID?
    let taskTitle: String?
    let title: String
    let colorHex: String
    let completedAt: Date
    let durationSeconds: Int
}

struct HistoricalTaskInsight: Identifiable, Equatable {
    let id: UUID
    let title: String
    let colorHex: String
    let totalSeconds: Int
    let sessionCount: Int
}

struct FocusCompletionHourBin: Identifiable, Equatable {
    let hour: Int
    let seconds: Int
    var id: Int { hour }
}

enum FocusInsightsPolicy {
    static func taskSummaries(_ samples: [FocusInsightSample]) -> (groups: [HistoricalTaskInsight], unassignedCount: Int) {
        var byID: [UUID: [FocusInsightSample]] = [:]
        for sample in samples {
            if let id = sample.taskID { byID[id, default: []].append(sample) }
        }
        let groups = byID.map { id, group in
            // The last recorded title/color in this range identifies the
            // task. Its older individual rows retain their own snapshots.
            let recent = group.sorted {
                if $0.completedAt != $1.completedAt { return $0.completedAt > $1.completedAt }
                return $0.id.uuidString > $1.id.uuidString
            }[0]
            let captured = recent.taskTitle?.trimmingCharacters(in: .whitespacesAndNewlines)
            let name = (captured?.isEmpty == false ? captured : nil) ?? recent.title
            return HistoricalTaskInsight(id: id, title: name, colorHex: recent.colorHex,
                totalSeconds: sumSeconds(group.map(\.durationSeconds)), sessionCount: group.count)
        }.sorted {
            if $0.totalSeconds != $1.totalSeconds { return $0.totalSeconds > $1.totalSeconds }
            return $0.id.uuidString < $1.id.uuidString
        }
        return (groups, samples.filter { $0.taskID == nil }.count)
    }

    static func addSeconds(_ lhs: Int, _ rhs: Int) -> Int {
        let (value, overflow) = max(0, lhs).addingReportingOverflow(max(0, rhs))
        return overflow ? Int.max : value
    }

    static func sumSeconds(_ values: [Int]) -> Int {
        values.reduce(0, addSeconds)
    }

    /// Legacy records hold the completion timestamp and actual focused
    /// seconds, not a reliable timeline of every pause. Group accurately
    /// by completion hour instead of inventing minutes in other buckets.
    static func monthlyCompletionBins(_ samples: [FocusInsightSample], anchor: Date,
                                      calendar: Calendar) -> [FocusCompletionHourBin] {
        var seconds = Array(repeating: 0, count: 12)
        if let month = calendar.dateInterval(of: .month, for: anchor) {
            for sample in samples where sample.completedAt >= month.start && sample.completedAt < month.end {
                let hour = calendar.component(.hour, from: sample.completedAt)
                let index = min(11, max(0, hour / 2))
                seconds[index] = addSeconds(seconds[index], sample.durationSeconds)
            }
        }
        return seconds.enumerated().map { FocusCompletionHourBin(hour: $0.offset * 2, seconds: $0.element) }
    }
}

/// A comparable local night is 18:00 of the previous calendar day to
/// 12:00 of the ending day. Clip intervals before merging so midnight
/// stages of one night are never averaged with fragments of the next.
enum FocusSleepWindowPolicy {
    static func nightEnding(on date: Date, calendar: Calendar) -> DateInterval? {
        let day = calendar.startOfDay(for: date)
        guard let yesterday = calendar.date(byAdding: .day, value: -1, to: day),
              let start = calendar.date(bySettingHour: 18, minute: 0, second: 0, of: yesterday),
              let end = calendar.date(bySettingHour: 12, minute: 0, second: 0, of: day),
              end > start else { return nil }
        return DateInterval(start: start, end: end)
    }

    static func precedingNights(at now: Date, calendar: Calendar) -> [DateInterval] {
        (1...7).compactMap { offset in
            calendar.date(byAdding: .day, value: -offset, to: calendar.startOfDay(for: now))
                .flatMap { nightEnding(on: $0, calendar: calendar) }
        }.sorted { $0.start < $1.start }
    }

    static func sleepHours(_ intervals: [DateInterval], in window: DateInterval) -> Double? {
        let clipped = intervals.compactMap { sample -> DateInterval? in
            let start = max(sample.start, window.start), end = min(sample.end, window.end)
            return end > start ? DateInterval(start: start, end: end) : nil
        }
        let seconds = SleepIntervalMerger.totalDuration(clipped)
        return seconds > 0 && seconds.isFinite ? seconds / 3600 : nil
    }

    static func completeDay(start: Date, end: Date, within window: DateInterval) -> Bool {
        start >= window.start && end <= window.end && end > start
    }

    static func positive(_ value: Double?) -> Double? {
        guard let value, value.isFinite, value > 0, value < Double(Int.max) / 1000 else { return nil }
        return value
    }

    static func nonnegative(_ value: Double?) -> Double? {
        guard let value, value.isFinite, value >= 0, value < Double(Int.max) / 1000 else { return nil }
        return value
    }

    static func ratio(_ numerator: Double?, _ denominator: Double?) -> Double? {
        guard let top = nonnegative(numerator), let bottom = positive(denominator) else { return nil }
        let result = top / bottom
        return result.isFinite && result < Double(Int.max) / 1000 ? result : nil
    }
}


/// One in-memory refresh uses one fixed local calendar and reference instant.
/// Raw metrics and their baselines must belong to that exact calendar day.
/// No scheduled health reads, persisted raw data, or real HealthKit dependency.
struct FocusHealthReadScope: Equatable, Sendable {
    let referenceDate: Date
    let calendar: Calendar
    let day: DateInterval
    let baselineStart: Date
    let yesterdayStart: Date

    init?(at referenceDate: Date, calendar: Calendar) {
        // Explicitly freeze the time zone even if the caller used an
        // autoupdating calendar; the query callbacks retain this value.
        var fixedCalendar = Calendar(identifier: calendar.identifier)
        fixedCalendar.locale = calendar.locale
        fixedCalendar.timeZone = calendar.timeZone
        fixedCalendar.firstWeekday = calendar.firstWeekday
        fixedCalendar.minimumDaysInFirstWeek = calendar.minimumDaysInFirstWeek
        guard referenceDate.timeIntervalSinceReferenceDate.isFinite,
              let day = fixedCalendar.dateInterval(of: .day, for: referenceDate),
              day.duration > 0,
              let baselineStart = fixedCalendar.date(byAdding: .day, value: -7, to: day.start),
              let yesterdayStart = fixedCalendar.date(byAdding: .day, value: -1, to: day.start),
              baselineStart < yesterdayStart, yesterdayStart < day.start else { return nil }
        self.referenceDate = referenceDate
        self.calendar = fixedCalendar
        self.day = day
        self.baselineStart = baselineStart
        self.yesterdayStart = yesterdayStart
    }

    var lastNight: DateInterval? {
        guard let planned = FocusSleepWindowPolicy.nightEnding(on: referenceDate, calendar: calendar) else { return nil }
        let end = min(referenceDate, planned.end)
        guard end > planned.start else { return nil }
        return DateInterval(start: planned.start, end: end)
    }

    var precedingNights: [DateInterval] {
        FocusSleepWindowPolicy.precedingNights(at: referenceDate, calendar: calendar)
    }

    var baselineWindow: DateInterval { DateInterval(start: baselineStart, end: day.start) }

    func containsBaselineSample(start: Date) -> Bool {
        // Ensure a provider sample at today's exact midnight cannot leak
        // into the comparison with the previous seven full calendar days.
        start >= baselineStart && start < day.start
    }

    func containsCurrentSample(start: Date) -> Bool {
        start >= day.start && start <= referenceDate
    }

    func isCurrent(at now: Date, calendar currentCalendar: Calendar) -> Bool {
        // Check every use, not just when the UI next redraws. A moved clock
        // must never expose a reading whose captured query instant is future.
        guard now >= referenceDate, now < day.end,
              currentCalendar.identifier == calendar.identifier,
              currentCalendar.timeZone.identifier == calendar.timeZone.identifier,
              let currentDay = currentCalendar.dateInterval(of: .day, for: now)
        else { return false }
        return currentDay.start == day.start && currentDay.end == day.end
    }
}


/// Source-aware health behavior is presentation-only. The existing Mori
/// engine remains unchanged, as does the persisted non-health identity.
struct MoriHealthActionObservation: Equatable {
    let action: MoriAction
    let healthInfluenced: Bool
}

/// Cooldown for health-influenced gestures, held only in SwiftUI runtime
/// state. Deliberately not Codable and never merged into persisted identity.
struct MoriHealthActionHistory: Equatable {
    let action: MoriAction
    let recordedAt: Date?
}

enum FocusHealthMemoryPolicy {
    static let healthSource = "current-health-estimate"

    static func isHealthDerived(_ readiness: MoriUserSignals.MoriReadiness?) -> Bool {
        readiness?.source == healthSource
    }

    static func persistentEvent(_ event: MoriBehaviorEvent, in base: MoriIndividualState,
                                at now: Date = Date()) -> MoriIndividualState {
        // A future caller must not accidentally persist a HealthKit event.
        // Preserve the old mixed identity on this event; never infer or
        // rewrite its earlier readiness provenance.
        if case .readinessChanged = event { return base }
        return MoriBehaviorEngine.applying(event, to: base, at: now)
    }

    static func presentation(base: MoriIndividualState, readiness: MoriUserSignals.MoriReadiness?,
                             readingAt: Date?, motion: MoriHealthActionHistory?,
                             at now: Date = Date()) -> MoriIndividualState {
        guard let readiness, isHealthDerived(readiness),
              let readingAt, readingAt <= now else { return base }
        var display = base
        if readiness.normalizedConfidence >= 0.65 {
            // Evaluate the existing state change on a separate value. Use a
            // fixed read/event instant, not another new event per render.
            let appliedAt = max(readingAt, base.lastStateChangeAt ?? readingAt)
            display = MoriBehaviorEngine.applying(.readinessChanged(readiness.level),
                                                 to: base, at: appliedAt)
        }
        if let motion {
            display.lastAction = motion.action
            display.lastActionAt = motion.recordedAt
        }
        return display
    }

    static func recordHealthMotion(_ action: MoriAction, in display: MoriIndividualState,
                                   at now: Date = Date()) -> MoriHealthActionHistory? {
        let updated = MoriBehaviorEngine.recording(action, in: display, at: now)
        guard updated != display else { return nil }
        return .init(action: updated.lastAction, recordedAt: updated.lastActionAt)
    }

    static func mayPersistAction(_ observation: MoriHealthActionObservation,
                                 currentHealthInfluence: Bool) -> Bool {
        // Use the provenance of the actual observed frame as well as the
        // current mode. Closing/revoking/changing modes cannot reclassify a
        // late health-influenced motion as an ordinary durable action.
        !observation.healthInfluenced && !currentHealthInfluence
    }
}


/// Value-only qualitative reasons for the existing readiness calculation.
/// These are translated at presentation time, not taken from an old cached
/// language string and not persisted or sent to any service.
enum FocusHealthReadinessReason: Equatable {
    case sleepBelow(percent: Int)
    case sleepNearUsual
    case restingAbove(bpm: Int)
    case variabilityBelow
    case activityAbove
    case nearBaseline
}

enum FocusHealthReadinessReasonPolicy {
    static func reasons(sleepRatio: Double?, rhrDelta: Double?, hrvRatio: Double?,
                        yesterdayLoad: Double?) -> [FocusHealthReadinessReason] {
        var reasons: [FocusHealthReadinessReason] = []
        // Preserve the original display thresholds and truncation for all
        // sane readings. Reject invalid scalars before converting to Int.
        if let ratio = FocusSleepWindowPolicy.nonnegative(sleepRatio) {
            let percent = Int((ratio - 1.0) * 100)
            reasons.append(percent < -10 ? .sleepBelow(percent: abs(percent)) : .sleepNearUsual)
        }
        if let delta = FocusSleepWindowPolicy.positive(rhrDelta), delta > 5 {
            reasons.append(.restingAbove(bpm: Int(delta)))
        }
        if let ratio = FocusSleepWindowPolicy.nonnegative(hrvRatio), ratio < 0.8 {
            reasons.append(.variabilityBelow)
        }
        if let load = FocusSleepWindowPolicy.nonnegative(yesterdayLoad), load > 1.4 {
            reasons.append(.activityAbove)
        }
        return reasons.isEmpty ? [.nearBaseline] : reasons
    }
}
