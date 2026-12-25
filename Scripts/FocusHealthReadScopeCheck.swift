import Foundation

/// Standalone synthetic clock/calendar regression. No HealthKit, UI,
/// simulator, app group, system permission, or actual health data.
@main
struct FocusHealthReadScopeCheck {
    static func main() {
        var checks = 0
        func check(_ condition: @autoclosure () -> Bool, _ detail: String) {
            precondition(condition(), detail)
            checks += 1
        }
        func calendar(_ zone: String, identifier: Calendar.Identifier = .gregorian) -> Calendar {
            var result = Calendar(identifier: identifier)
            result.timeZone = TimeZone(identifier: zone)!
            return result
        }
        func date(_ year: Int, _ month: Int, _ day: Int, _ hour: Int = 0, _ minute: Int = 0, _ c: Calendar) -> Date {
            c.date(from: DateComponents(year: year, month: month, day: day, hour: hour, minute: minute))!
        }
        let china = calendar("Asia/Shanghai")
        let us = calendar("America/Los_Angeles")
        let india = calendar("Asia/Kolkata")
        let sg = calendar("Asia/Singapore")
        let utc = calendar("Etc/UTC")
        let now = date(2026, 12, 25, 23, 59, china)
        let scope = FocusHealthReadScope(at: now, calendar: china)!
        let midnight = date(2026, 12, 26, 0, 0, china)
        check(scope.day.start == date(2026, 12, 25, 0, 0, china), "today starts at local midnight")
        check(scope.day.end == midnight, "today ends at next local midnight")
        check(scope.day.duration == 86400, "ordinary day duration")
        check(scope.referenceDate == now, "reference frozen")
        check(scope.baselineStart == date(2026, 12, 18, 0, 0, china), "previous seven days")
        check(scope.yesterdayStart == date(2026, 12, 24, 0, 0, china), "yesterday")
        check(scope.baselineWindow.start == scope.baselineStart, "baseline beginning")
        check(scope.baselineWindow.end == scope.day.start, "baseline end")
        check(scope.containsBaselineSample(start: scope.baselineStart), "include baseline first sample")
        check(!scope.containsBaselineSample(start: scope.baselineStart.addingTimeInterval(-1)), "exclude older sample")
        check(scope.containsBaselineSample(start: scope.day.start.addingTimeInterval(-1)), "include last previous day sample")
        check(!scope.containsBaselineSample(start: scope.day.start), "never include current-day midnight")
        check(!scope.containsBaselineSample(start: now), "never include current-day value in baseline")
        check(scope.containsCurrentSample(start: scope.day.start), "today begins inclusive")
        check(scope.containsCurrentSample(start: now), "reading cutoff inclusive")
        check(!scope.containsCurrentSample(start: scope.day.start.addingTimeInterval(-1)), "not yesterday")
        check(!scope.containsCurrentSample(start: now.addingTimeInterval(1)), "not a future sample")
        check(scope.isCurrent(at: now, calendar: china), "immediate")
        check(scope.isCurrent(at: midnight.addingTimeInterval(-0.01), calendar: china), "last instant of query day")
        check(!scope.isCurrent(at: midnight, calendar: china), "midnight invalidates")
        check(!scope.isCurrent(at: midnight.addingTimeInterval(3600), calendar: china), "next day cannot resurrect old result")
        check(!scope.isCurrent(at: now.addingTimeInterval(-1), calendar: china), "clock rollback before query instant")
        check(!scope.isCurrent(at: now, calendar: us), "zone change invalidates")
        check(!scope.isCurrent(at: now, calendar: india), "half-hour-zone change invalidates")
        check(!scope.isCurrent(at: now, calendar: sg), "same-offset different time zone invalidates conservatively")
        check(!scope.isCurrent(at: now, calendar: calendar("Asia/Shanghai", identifier: .buddhist)), "calendar identity changes")
        check(scope.calendar.timeZone.identifier == china.timeZone.identifier, "callback calendar frozen")
        var changing = china
        let old = FocusHealthReadScope(at: now, calendar: changing)!
        changing.timeZone = us.timeZone
        check(old.calendar.timeZone.identifier == china.timeZone.identifier, "mutating caller leaves captured zone intact")
        check(!old.isCurrent(at: now, calendar: changing), "late prior-zone response rejected")
        let next = FocusHealthReadScope(at: midnight, calendar: china)!
        check(next.day.start == scope.day.end, "new refresh correct day")
        check(next.baselineStart == date(2026, 12, 19, 0, 0, china), "new refresh comparison advances exactly one day")
        check(next.yesterdayStart == scope.day.start, "new yesterday")
        check(next.isCurrent(at: midnight, calendar: china), "fresh result valid")
        check(!next.isCurrent(at: now, calendar: china), "later reading never used earlier")
        check(next.lastNight?.start == date(2026, 12, 25, 18, 0, china), "new last night beginning")
        check(next.lastNight?.end == midnight, "at midnight only observed portion")
        let early = date(2026, 12, 26, 6, 30, china)
        let morning = FocusHealthReadScope(at: early, calendar: china)!
        check(morning.lastNight?.start == next.lastNight?.start, "same overnight start")
        check(morning.lastNight?.end == early, "morning clips to actual read time")
        check(scope.lastNight?.end == date(2026, 12, 25, 12, 0, china), "after noon uses completed night")
        check(scope.precedingNights.count == 7, "seven existing comparable nights")
        check(scope.precedingNights.last?.end == date(2026, 12, 24, 12, 0, china), "prior night not today's")
        check(scope.precedingNights.first?.start == date(2026, 12, 17, 18, 0, china), "oldest night uses previous evening")
        let span = DateInterval(start: early.addingTimeInterval(-3600), end: early.addingTimeInterval(3600))
        check(FocusSleepWindowPolicy.sleepHours([span], in: morning.lastNight!) == 1, "future sleep fragment clipped")
        let springDate = date(2026, 3, 8, 1, 0, us)
        let spring = FocusHealthReadScope(at: springDate, calendar: us)!
        check(spring.day.duration == 23 * 3600, "DST spring day 23 hours")
        check(spring.precedingNights.count == 7, "DST spring seven nightly windows")
        check(spring.isCurrent(at: date(2026, 3, 8, 19, 0, us), calendar: us), "DST intra-day offset change does not invalidate")
        check(!spring.isCurrent(at: date(2026, 3, 9, 0, 0, us), calendar: us), "spring next midnight")
        let springNext = FocusHealthReadScope(at: date(2026, 3, 9, 9, 0, us), calendar: us)!
        check(springNext.baselineWindow.duration == 7 * 86400 - 3600, "spring baseline uses civil day not 24-hour arithmetic")
        let fallDate = date(2026, 11, 1, 0, 30, us)
        let fall = FocusHealthReadScope(at: fallDate, calendar: us)!
        check(fall.day.duration == 25 * 3600, "DST fall day 25 hours")
        check(fall.isCurrent(at: date(2026, 11, 1, 20, 0, us), calendar: us), "fall same day remains valid")
        check(!fall.isCurrent(at: date(2026, 11, 2, 0, 0, us), calendar: us), "fall next day")
        let fallNext = FocusHealthReadScope(at: date(2026, 11, 2, 9, 0, us), calendar: us)!
        check(fallNext.baselineWindow.duration == 7 * 86400 + 3600, "fall baseline includes 25-hour civil day")
        let leap = FocusHealthReadScope(at: date(2028, 3, 1, 10, 0, utc), calendar: utc)!
        check(leap.yesterdayStart == date(2028, 2, 29, 0, 0, utc), "leap day")
        check(leap.baselineStart == date(2028, 2, 23, 0, 0, utc), "leap week")
        let year = FocusHealthReadScope(at: date(2027, 1, 1, 10, 0, china), calendar: china)!
        check(year.yesterdayStart == date(2026, 12, 31, 0, 0, china), "year transition")
        check(year.baselineStart == date(2026, 12, 25, 0, 0, china), "previous year week")
        check(year.precedingNights.first?.start == date(2026, 12, 24, 18, 0, china), "previous year sleep start")
        check(FocusHealthReadScope(at: Date(timeIntervalSinceReferenceDate: .infinity), calendar: china) == nil, "invalid reference rejected")
        check(!scope.isCurrent(at: Date(timeIntervalSinceReferenceDate: .infinity), calendar: china), "invalid current date rejected")
        print("Host coherent health read: \(checks) synthetic real Foundation date/calendar/window tests (midnight, zones, wall-clock rollback, DST 23/25h, leap/year boundary, half-open baseline). No HealthKit or personal data.")
    }
}
