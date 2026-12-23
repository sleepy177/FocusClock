import XCTest
@testable import FocusClock

final class MoriLifeSystemTests: XCTestCase {
    private let now = Date(timeIntervalSince1970: 1_800_000_000)

    func testLegacyCapeActionMigratesToSettlingAction() throws {
        let legacy = Data("\"adjustCape\"".utf8)
        XCTAssertEqual(try JSONDecoder().decode(MoriAction.self, from: legacy), .settle)

        let encoded = try JSONEncoder().encode(MoriAction.settle)
        XCTAssertEqual(String(data: encoded, encoding: .utf8), "\"settle\"")
    }

    func testFocusStartUpdatesMorisIndependentState() {
        let initial = MoriIndividualState()
        let updated = MoriBehaviorEngine.applying(.focusStarted, to: initial, at: now)

        XCTAssertEqual(updated.activity, .observing)
        XCTAssertGreaterThan(updated.activityTendency, initial.activityTendency)
    }

    func testTouchIncreasesCuriosityAndInteractionCount() {
        let initial = MoriIndividualState()
        let updated = MoriBehaviorEngine.applying(.userInteraction, to: initial, at: now)

        XCTAssertEqual(updated.interactionCount, 1)
        XCTAssertEqual(updated.lastInteractionAt, now)
        XCTAssertGreaterThan(updated.curiosity, initial.curiosity)
        XCTAssertEqual(updated.activity, .curious)
    }

    // Locks the intended visual state progression: direct touch first acknowledges,
    // then becomes curious without being replaced by the ambient idle rhythm.
    func testTouchAcknowledgementFlowsIntoCuriousLookAfterGestureSettles() {
        var individual = MoriBehaviorEngine.applying(
            .userInteraction,
            to: MoriIndividualState(),
            at: now
        )
        let touchFrame = MoriBehaviorEngine.makeFrame(
            user: MoriUserSignals(),
            individual: individual,
            context: MoriBehaviorContext(
                isAppVisible: true,
                isFocusActive: false,
                userDidInteract: true,
                now: now
            )
        )
        XCTAssertEqual(touchFrame.action, .acknowledgeTouch)

        individual = MoriBehaviorEngine.recording(touchFrame.action, in: individual, at: now)
        let settledFrame = MoriBehaviorEngine.makeFrame(
            user: MoriUserSignals(),
            individual: individual,
            context: MoriBehaviorContext(
                isAppVisible: true,
                isFocusActive: false,
                userDidInteract: false,
                now: now.addingTimeInterval(1.5)
            )
        )
        XCTAssertEqual(settledFrame.action, .curiousLook)
    }

    func testInterruptedFocusMovesMoriTowardSettlingWithoutNegativeJudgment() {
        let initial = MoriIndividualState()
        let updated = MoriBehaviorEngine.applying(.focusInterrupted(minutes: 12), to: initial, at: now)

        XCTAssertEqual(updated.activity, .settling)
        XCTAssertGreaterThan(updated.restTendency, initial.restTendency)
        XCTAssertLessThan(updated.activityTendency, initial.activityTendency)
    }

    func testCompletedFocusMovesMoriTowardRecovery() {
        let initial = MoriIndividualState()
        let updated = MoriBehaviorEngine.applying(.focusCompleted(minutes: 35), to: initial, at: now)

        XCTAssertEqual(updated.activity, .stretching)
        XCTAssertGreaterThan(updated.activityTendency, initial.activityTendency)
        XCTAssertGreaterThan(updated.restTendency, initial.restTendency)
    }

    func testActiveBreakSelectsRest() {
        let frame = MoriBehaviorEngine.makeFrame(
            user: MoriUserSignals(),
            individual: MoriIndividualState(),
            context: MoriBehaviorContext(isAppVisible: true, isFocusActive: false, isBreakActive: true, now: now)
        )

        XCTAssertEqual(frame.action, .rest)
    }

    func testFocusSelectsSupportivePresenceEvenWhenAutonomyIsDisabled() {
        var signals = MoriUserSignals()
        signals.focusPhase = .focusing
        let frame = MoriBehaviorEngine.makeFrame(
            user: signals,
            individual: MoriIndividualState(),
            context: MoriBehaviorContext(isAppVisible: true, isFocusActive: true, allowsProactiveBehavior: false, now: now)
        )

        XCTAssertEqual(frame.action, .supportivePresence)
        XCTAssertLessThan(frame.motionIntensity, 0.2)
        XCTAssertFalse(frame.mayInitiateInteraction)
    }

    func testQuietModeSuppressesAutonomousGestures() {
        let frame = MoriBehaviorEngine.makeFrame(
            user: MoriUserSignals(),
            individual: MoriIndividualState(),
            context: MoriBehaviorContext(isAppVisible: true, isFocusActive: false, isQuietModeEnabled: true, now: now)
        )

        XCTAssertEqual(frame.action, .quietIdle)
        XCTAssertFalse(frame.mayInitiateInteraction)
    }

    func testAutonomySwitchSuppressesIndependentIdleActions() {
        let frame = MoriBehaviorEngine.makeFrame(
            user: MoriUserSignals(),
            individual: MoriIndividualState(),
            context: MoriBehaviorContext(isAppVisible: true, isFocusActive: false, allowsProactiveBehavior: false, now: now)
        )

        XCTAssertEqual(frame.action, .quietIdle)
    }

    func testLowConfidenceReadinessDoesNotForceRest() {
        var signals = MoriUserSignals()
        signals.readiness = .init(level: .low, confidence: 0.2, source: "incomplete")

        let frame = MoriBehaviorEngine.makeFrame(
            user: signals,
            individual: MoriIndividualState(),
            context: MoriBehaviorContext(isAppVisible: true, isFocusActive: false, now: now)
        )

        XCTAssertNotEqual(frame.action, .rest)
    }

    func testHighConfidenceLowReadinessGentlyBiasesRest() {
        var signals = MoriUserSignals()
        signals.readiness = .init(level: .low, confidence: 0.9, source: "healthkit")
        var individual = MoriIndividualState()
        individual.restTendency = 0.55

        let frame = MoriBehaviorEngine.makeFrame(
            user: signals,
            individual: individual,
            context: MoriBehaviorContext(isAppVisible: true, isFocusActive: false, now: now)
        )

        XCTAssertEqual(frame.action, .rest)
    }

    func testIndividualTendenciesNaturallyReturnTowardBaseline() {
        var individual = MoriIndividualState()
        individual.activityTendency = 0.9
        individual.restTendency = 0.1
        individual.curiosity = 1.0
        individual.lastInteractionAt = now

        let settled = MoriBehaviorEngine.decayed(individual, at: now.addingTimeInterval(6 * 60 * 60))
        XCTAssertEqual(settled.activityTendency, 0.7, accuracy: 0.0001)
        XCTAssertEqual(settled.restTendency, 0.3, accuracy: 0.0001)
        XCTAssertEqual(settled.curiosity, 0.625, accuracy: 0.0001)
    }

    func testAutonomousActionTimestampDoesNotResetTendencyDecay() {
        var individual = MoriIndividualState()
        individual.activityTendency = 0.9
        individual.lastStateChangeAt = now
        individual.lastActionAt = now.addingTimeInterval(5 * 60 * 60)

        let settled = MoriBehaviorEngine.decayed(individual, at: now.addingTimeInterval(6 * 60 * 60))
        XCTAssertEqual(settled.activityTendency, 0.7, accuracy: 0.0001)
    }

    func testAutonomousActionCooldownPreventsRapidActionSwitching() {
        var individual = MoriIndividualState(activityTendency: 0.7, restTendency: 0.5)
        individual.lastAction = .rest
        individual.lastActionAt = now

        let frame = MoriBehaviorEngine.makeFrame(
            user: MoriUserSignals(readiness: .init(level: .high, confidence: 1, source: "test")),
            individual: individual,
            context: MoriBehaviorContext(isAppVisible: true, isFocusActive: false, now: now.addingTimeInterval(5))
        )

        XCTAssertEqual(frame.action, .quietIdle)
        XCTAssertEqual(frame.actionCooldown, 21, accuracy: 0.0001)
    }

    func testAutonomousActionCanChangeAfterPreviousCooldownExpires() {
        var individual = MoriIndividualState(activityTendency: 0.7, restTendency: 0.5)
        individual.lastAction = .rest
        individual.lastActionAt = now

        let frame = MoriBehaviorEngine.makeFrame(
            user: MoriUserSignals(readiness: .init(level: .high, confidence: 1, source: "test")),
            individual: individual,
            context: MoriBehaviorContext(isAppVisible: true, isFocusActive: false, now: now.addingTimeInterval(27))
        )

        XCTAssertEqual(frame.action, .stretch)
    }

    func testFutureActionTimestampDoesNotFreezeAutonomousBehavior() {
        var individual = MoriIndividualState(activityTendency: 0.7, restTendency: 0.5)
        individual.lastAction = .rest
        individual.lastActionAt = now.addingTimeInterval(60 * 60)

        let frame = MoriBehaviorEngine.makeFrame(
            user: MoriUserSignals(readiness: .init(level: .high, confidence: 1, source: "test")),
            individual: individual,
            context: MoriBehaviorContext(isAppVisible: true, isFocusActive: false, now: now)
        )

        XCTAssertEqual(frame.action, .stretch)
    }

    func testFutureActionTimestampDoesNotSuppressIdleRhythmWithoutReadiness() {
        var individual = MoriIndividualState()
        individual.lastAction = .rest
        individual.lastActionAt = now.addingTimeInterval(60 * 60)

        let frame = MoriBehaviorEngine.makeFrame(
            user: MoriUserSignals(),
            individual: individual,
            context: MoriBehaviorContext(isAppVisible: true, isFocusActive: false, now: now)
        )

        XCTAssertNotEqual(frame.action, .quietIdle)
    }

    func testRepeatedReadinessSnapshotDoesNotAccumulateTheSameInfluence() {
        let first = MoriBehaviorEngine.applying(.readinessChanged(.low), to: MoriIndividualState(), at: now)
        let repeated = MoriBehaviorEngine.applying(.readinessChanged(.low), to: first, at: now.addingTimeInterval(60))

        XCTAssertEqual(first.restTendency, 0.6, accuracy: 0.0001)
        XCTAssertEqual(repeated.restTendency, first.restTendency, accuracy: 0.0001)
        XCTAssertEqual(repeated.activityTendency, first.activityTendency, accuracy: 0.0001)
        XCTAssertEqual(repeated.lastStateChangeAt, first.lastStateChangeAt)
        XCTAssertEqual(repeated.lastAppliedReadinessLevel, .low)
    }

    func testChangedReadinessLevelCanInfluenceMoriAgain() {
        let low = MoriBehaviorEngine.applying(.readinessChanged(.low), to: MoriIndividualState(), at: now)
        let high = MoriBehaviorEngine.applying(.readinessChanged(.high), to: low, at: now.addingTimeInterval(60))

        XCTAssertEqual(high.lastAppliedReadinessLevel, .high)
        XCTAssertGreaterThan(high.activityTendency, low.activityTendency)
        XCTAssertLessThan(high.restTendency, low.restTendency)
    }

    func testApplyingEventRecordsStateChangeTimestamp() {
        let updated = MoriBehaviorEngine.applying(.focusPaused, to: MoriIndividualState(), at: now)
        XCTAssertEqual(updated.lastStateChangeAt, now)
    }

    func testTemporaryRestingActivityResolvesAfterTendencySettles() {
        var individual = MoriIndividualState(activity: .resting, restTendency: 0.7)
        individual.lastStateChangeAt = now
        let settled = MoriBehaviorEngine.decayed(individual, at: now.addingTimeInterval(18 * 60 * 60))
        XCTAssertEqual(settled.restTendency, 0.525, accuracy: 0.0001)
        XCTAssertEqual(settled.activity, .observing)
    }

    func testFutureTimestampDoesNotAmplifyTendencies() {
        var individual = MoriIndividualState()
        individual.activityTendency = 0.9
        individual.lastActionAt = now.addingTimeInterval(60)
        let settled = MoriBehaviorEngine.decayed(individual, at: now)
        XCTAssertEqual(settled.activityTendency, 0.9, accuracy: 0.0001)
    }

    func testReduceMotionAndAppVisibilitySuppressAnimationIntensity() {
        let hidden = MoriBehaviorEngine.makeFrame(
            user: MoriUserSignals(),
            individual: MoriIndividualState(),
            context: MoriBehaviorContext(isAppVisible: false, isFocusActive: false, now: now)
        )
        let reduced = MoriBehaviorEngine.makeFrame(
            user: MoriUserSignals(),
            individual: MoriIndividualState(),
            context: MoriBehaviorContext(isAppVisible: true, isFocusActive: false, reduceMotion: true, now: now)
        )

        XCTAssertEqual(hidden.motionIntensity, 0)
        XCTAssertEqual(reduced.action, .quietIdle)
        XCTAssertLessThanOrEqual(reduced.motionIntensity, 0.12)
    }

    func testEnergyPoseIsIndependentFromInstantaneousActivity() {
        let state = MoriIndividualState(activity: .curious, activityTendency: 0.5, restTendency: 0.5)
        XCTAssertEqual(MoriBehaviorEngine.energyBand(for: state, at: now), .balanced)
    }

    func testLowEnergyPoseRequiresSustainedRestTendency() {
        let state = MoriIndividualState(activity: .observing, activityTendency: 0.45, restTendency: 0.72)
        XCTAssertEqual(MoriBehaviorEngine.energyBand(for: state, at: now), .low)
    }

    func testHighEnergyPoseRequiresSustainedActivityTendency() {
        let state = MoriIndividualState(activity: .resting, activityTendency: 0.74, restTendency: 0.42)
        XCTAssertEqual(MoriBehaviorEngine.energyBand(for: state, at: now), .high)
    }

    func testEnergyPoseReturnsTowardBalancedAsTendenciesDecay() {
        var state = MoriIndividualState(activity: .resting, activityTendency: 0.42, restTendency: 0.82)
        state.lastStateChangeAt = now.addingTimeInterval(-24 * 60 * 60)
        XCTAssertEqual(MoriBehaviorEngine.energyBand(for: state, at: now), .balanced)
    }

    func testRecordingActionWritesCooldownTimestamp() {
        let recorded = MoriBehaviorEngine.recording(.stretch, in: MoriIndividualState(), at: now)
        XCTAssertEqual(recorded.lastAction, .stretch)
        XCTAssertEqual(recorded.lastActionAt, now)
    }

    func testRecordingQuietIdleDoesNotErasePreviousActionCooldown() {
        var state = MoriIndividualState()
        state.lastAction = .rest
        state.lastActionAt = now
        let recorded = MoriBehaviorEngine.recording(.quietIdle, in: state, at: now.addingTimeInterval(5))
        XCTAssertEqual(recorded.lastAction, .rest)
        XCTAssertEqual(recorded.lastActionAt, now)
    }

    func testRecordingRepeatedActionDoesNotResetCooldownTimestamp() {
        var state = MoriIndividualState()
        state.lastAction = .observe
        state.lastActionAt = now
        let recorded = MoriBehaviorEngine.recording(.observe, in: state, at: now.addingTimeInterval(10))
        XCTAssertEqual(recorded.lastActionAt, now)
    }

    func testHealthSignalsRemainLockedWithoutAnyReadableMetric() {
        let signals = ReadinessSignals(
            sleepRatio: nil,
            rhrDelta: nil,
            hrvRatio: nil,
            yesterdayLoad: nil
        )
        XCTAssertFalse(signals.hasReadableMetrics)
    }

    func testAnyReadableHealthMetricCanUnlockHealthDataPresentation() {
        let signals = ReadinessSignals(
            sleepRatio: nil,
            rhrDelta: nil,
            hrvRatio: nil,
            yesterdayLoad: nil,
            sleepHours: 7.5
        )
        XCTAssertTrue(signals.hasReadableMetrics)
    }

    func testRecordedActionTimestampFeedsBackIntoCooldownDecision() {
        var initial = MoriIndividualState(activityTendency: 0.72, restTendency: 0.5)
        let emittedAt = now
        initial = MoriBehaviorEngine.recording(.rest, in: initial, at: emittedAt)

        let frame = MoriBehaviorEngine.makeFrame(
            user: MoriUserSignals(readiness: .init(level: .high, confidence: 1, source: "test")),
            individual: initial,
            context: MoriBehaviorContext(isAppVisible: true, isFocusActive: false, now: emittedAt.addingTimeInterval(5))
        )

        XCTAssertEqual(initial.lastAction, .rest)
        XCTAssertEqual(initial.lastActionAt, emittedAt)
        XCTAssertEqual(frame.action, .quietIdle)
        XCTAssertEqual(frame.actionCooldown, 21, accuracy: 0.0001)
    }
}
