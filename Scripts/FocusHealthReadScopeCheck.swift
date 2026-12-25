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
        try! checkHealthMemoryIsolation()
        checkHealthReasonStructure()
    }


    /// Actual value-semantic separation of legacy durable continuity,
    /// current Health-derived presentation, and runtime-only cooldown.
    static func checkHealthMemoryIsolation() throws {
        var checks = 0
        func check(_ condition: @autoclosure () -> Bool, _ detail: String) {
            precondition(condition(), detail)
            checks += 1
        }
        let now = Date(timeIntervalSince1970: 1_798_150_000)
        let base = MoriIndividualState(activityTendency: 0.55, restTendency: 0.55,
            curiosity: 0.6, interactionCount: 7, lastInteractionAt: now.addingTimeInterval(-60),
            lastStateChangeAt: now.addingTimeInterval(-30))
        let encoder = JSONEncoder()
        encoder.outputFormatting = .sortedKeys
        let before = try encoder.encode(base)
        typealias Readiness = MoriUserSignals.MoriReadiness
        let low = Readiness(level: .low, confidence: 0.9, source: FocusHealthMemoryPolicy.healthSource)
        let high = Readiness(level: .high, confidence: 0.9, source: FocusHealthMemoryPolicy.healthSource)
        let moderate = Readiness(level: .moderate, confidence: 0.9, source: FocusHealthMemoryPolicy.healthSource)
        let weak = Readiness(level: .low, confidence: 0.4, source: FocusHealthMemoryPolicy.healthSource)
        let manual = Readiness(level: .low, confidence: 0.35, source: "manual")
        let unknown = Readiness(level: .high, confidence: 1, source: "unclassified")
        let readAt = now.addingTimeInterval(-15)
        func display(_ r: Readiness?, _ motion: MoriHealthActionHistory? = nil) -> MoriIndividualState {
            FocusHealthMemoryPolicy.presentation(base: base, readiness: r, readingAt: readAt, motion: motion, at: now)
        }
        func displayAt(_ r: Readiness?, _ motion: MoriHealthActionHistory?, _ date: Date?) -> MoriIndividualState {
            FocusHealthMemoryPolicy.presentation(base: base, readiness: r, readingAt: date, motion: motion, at: now)
        }
        check(FocusHealthMemoryPolicy.isHealthDerived(low), "actual health origin")
        check(FocusHealthMemoryPolicy.isHealthDerived(weak), "even weak health origin is sensitive")
        check(!FocusHealthMemoryPolicy.isHealthDerived(manual), "explicit self-assessment isn't HealthKit")
        check(!FocusHealthMemoryPolicy.isHealthDerived(unknown), "do not invent source provenance")
        check(!FocusHealthMemoryPolicy.isHealthDerived(nil), "no reading")
        for value in [low, moderate, high] {
            let blocked = FocusHealthMemoryPolicy.persistentEvent(.readinessChanged(value.level), in: base, at: now)
            check(blocked == base, "no new health level in durable prefs")
            let encoded = try encoder.encode(blocked)
            check(encoded == before, "actual persisted JSON does not change on derived event")
        }
        let lowView = display(low)
        let highView = display(high)
        check(lowView.lastAppliedReadinessLevel == .low, "existing low behavior applied only to copied presentation")
        check(lowView.restTendency > base.restTendency, "low readiness still gently favors rest")
        check(MoriBehaviorEngine.energyBand(for: lowView, at: now) == .low, "low physical energy presentation preserved")
        check(highView.lastAppliedReadinessLevel == .high, "existing high behavior on transient copy")
        check(highView.activityTendency > base.activityTendency, "high readiness still supports active motion")
        check(MoriBehaviorEngine.energyBand(for: highView, at: now) == .high, "high energy presentation preserved")
        check(display(moderate).lastAppliedReadinessLevel == .moderate, "moderate presentation")
        check(display(low) == lowView, "repeat same rendering never accumulates readiness influence")
        check(display(weak) == base, "weak confidence unchanged as before")
        check(display(manual) == base, "manual choice remains independent")
        check(display(unknown) == base, "non-HealthKit source no inferred event")
        check(display(nil) == base, "revocation or expiration returns durable baseline")
        let nowBytes = try encoder.encode(base)
        check(nowBytes == before && base.lastAppliedReadinessLevel == nil, "render doesn't modify durable bytes")
        let runtime = FocusHealthMemoryPolicy.recordHealthMotion(.rest, in: lowView, at: now)!
        check(runtime.action == .rest && runtime.recordedAt == now, "runtime cooldown present")
        let rendered = display(low, runtime)
        check(rendered.lastAction == .rest && rendered.lastActionAt == now, "existing cooldown engine receives current health action")
        check(FocusHealthMemoryPolicy.recordHealthMotion(.rest, in: rendered, at: now.addingTimeInterval(1)) == nil, "same action doesn't extend cooldown")
        check(FocusHealthMemoryPolicy.recordHealthMotion(.quietIdle, in: rendered, at: now.addingTimeInterval(1)) == nil, "idle doesn't extend cooldown")
        check(display(nil, runtime) == base, "expired reading cannot reuse health-influenced action")
        check(display(manual, runtime) == base, "manual override cannot reuse health-influenced action")
        check(displayAt(low, runtime, nil) == base, "missing scope cannot reuse health estimate")
        check(displayAt(low, runtime, now.addingTimeInterval(1)) == base, "future reading cannot reuse health estimate")
        check(base.lastAction == .quietIdle && base.lastActionAt == nil, "runtime motion never modifies durable identity")
        for observedHealth in [false, true] {
            for currentHealth in [false, true] {
                let observation = MoriHealthActionObservation(action: .rest, healthInfluenced: observedHealth)
                check(FocusHealthMemoryPolicy.mayPersistAction(observation, currentHealthInfluence: currentHealth) == (!observedHealth && !currentHealth), "late action provenance guarded")
            }
        }
        let touch = FocusHealthMemoryPolicy.persistentEvent(.userInteraction, in: base, at: now)
        check(touch == MoriBehaviorEngine.applying(.userInteraction, to: base, at: now), "ordinary user interaction unchanged")
        check(touch.interactionCount == base.interactionCount + 1, "permanent ordinary interaction preserved")
        check(touch.lastAppliedReadinessLevel == nil, "touch after temporary health expression cannot persist its level")
        let focus = FocusHealthMemoryPolicy.persistentEvent(.focusCompleted(minutes: 25), in: touch, at: now)
        check(focus == MoriBehaviorEngine.applying(.focusCompleted(minutes: 25), to: touch, at: now), "real focus learning unchanged")
        check(focus.lastAppliedReadinessLevel == nil && focus.lastAction != .rest, "no transient health action crosses into later focus write")
        let ordinaryAction = MoriBehaviorEngine.recording(.observe, in: focus, at: now)
        check(ordinaryAction.lastAction == .observe && ordinaryAction.lastActionAt == now, "ordinary cooldown persistence still available")
        let legacy = MoriIndividualState(activity: .resting, activityTendency: 0.47, restTendency: 0.72,
            lastStateChangeAt: readAt, lastActionAt: readAt, lastAction: .rest, lastAppliedReadinessLevel: .low)
        let previousLegacyBytes = try encoder.encode(legacy)
        let legacyBlocked = FocusHealthMemoryPolicy.persistentEvent(.readinessChanged(.high), in: legacy, at: now)
        let legacyBlockedBytes = try encoder.encode(legacyBlocked)
        check(legacyBlocked == legacy && legacyBlockedBytes == previousLegacyBytes, "legacy mixed identity unchanged exactly")
        let legacyView = FocusHealthMemoryPolicy.presentation(base: legacy, readiness: high, readingAt: readAt,
            motion: nil, at: now)
        check(legacyView.lastAppliedReadinessLevel == .high && legacy.lastAppliedReadinessLevel == .low, "new health presentation does not overwrite old marker")
        let legacyAfterTouch = FocusHealthMemoryPolicy.persistentEvent(.userInteraction, in: legacy, at: now)
        check(legacyAfterTouch.lastAppliedReadinessLevel == .low, "no provenance guessed or old marker automatically erased")
        let unchangedLegacy = try JSONDecoder().decode(MoriIndividualState.self, from: previousLegacyBytes)
        check(unchangedLegacy == legacy, "existing history model still decode-compatible")
        var user = MoriUserSignals()
        let context = MoriBehaviorContext(isAppVisible: true, isFocusActive: false, now: now)
        user.readiness = low
        check(MoriBehaviorEngine.makeFrame(user: user, individual: lowView, context: context).action == .rest, "existing real low-readiness action")
        user.readiness = high
        check(MoriBehaviorEngine.makeFrame(user: user, individual: highView, context: context).action == .stretch, "existing real high-readiness action")
        var reduced = context
        reduced.reduceMotion = true
        check(MoriBehaviorEngine.makeFrame(user: user, individual: highView, context: reduced).action == .quietIdle, "Reduce Motion intact")
        print("Host health-derived memory isolation: \(checks) synthetic real policy, encoding, actual Mori engine, legacy preservation and late-observation checks. No personal data or HealthKit.")
    }


    private static func checkHealthReasonStructure() {
        var checks = 0
        func check(_ condition: @autoclosure () -> Bool, _ detail: String) {
            precondition(condition(), detail)
            checks += 1
        }
        func reasons(_ sleep: Double? = nil, _ resting: Double? = nil,
                     _ variability: Double? = nil, _ activity: Double? = nil) -> [FocusHealthReadinessReason] {
            FocusHealthReadinessReasonPolicy.reasons(sleepRatio: sleep, rhrDelta: resting,
                hrvRatio: variability, yesterdayLoad: activity)
        }
        check(reasons() == [.nearBaseline], "existing quiet fallback reason")
        check(reasons(0.75) == [.sleepBelow(percent: 25)], "true sleep difference")
        check(reasons(1.0) == [.sleepNearUsual], "normal sleep")
        check(reasons(1.2) == [.sleepNearUsual], "existing higher sleep reason policy")
        check(reasons(nil, 5.0) == [.nearBaseline], "resting heart rate threshold unchanged")
        check(reasons(nil, 6.9) == [.restingAbove(bpm: 6)], "resting difference retains existing truncation")
        check(reasons(nil, -3) == [.nearBaseline], "lower resting rate not described as a penalty")
        check(reasons(nil, nil, 0.8) == [.nearBaseline], "HRV threshold unchanged")
        check(reasons(nil, nil, 0.79) == [.variabilityBelow], "lower HRV reason")
        check(reasons(nil, nil, nil, 1.4) == [.nearBaseline], "activity threshold unchanged")
        check(reasons(nil, nil, nil, 1.41) == [.activityAbove], "high previous activity")
        check(reasons(0.75, 7.4, 0.71, 1.5) == [.sleepBelow(percent: 25), .restingAbove(bpm: 7), .variabilityBelow, .activityAbove], "reason order and actual values")
        check(reasons(Double.nan, Double.infinity, -Double.infinity, -1) == [.nearBaseline], "invalid measurements no unsafe integer conversion")
        check(reasons(Double(Int.max), Double(Int.max), -1, Double.nan) == [.nearBaseline], "too-large and negative invalid values ignored")
        for ratio in [0.0, 0.1, 0.75, 0.87, 0.89, 0.90, 0.91, 1.0, 1.2] {
            let percent = Int((ratio - 1.0) * 100)
            let old: FocusHealthReadinessReason = percent < -10 ? .sleepBelow(percent: abs(percent)) : .sleepNearUsual
            check(reasons(ratio) == [old], "exact original sleep threshold/truncation")
        }
        print("Host structured health reasons: \(checks) synthetic original-threshold, numeric-value, order and invalid-value checks. No personal data or HealthKit.")
    }
}
