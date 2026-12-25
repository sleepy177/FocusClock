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
