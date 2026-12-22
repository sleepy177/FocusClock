import XCTest
@testable import FocusClock

final class MoriChatPhaseTests: XCTestCase {
    func testChatPhasesRemainIndependentNamedStates() {
        XCTAssertEqual(MoriChatPhase.idle.rawValue, "idle")
        XCTAssertEqual(MoriChatPhase.thinking.rawValue, "thinking")
        XCTAssertEqual(MoriChatPhase.responding.rawValue, "responding")
        XCTAssertEqual(MoriChatPhase.failed.rawValue, "failed")
        XCTAssertEqual(MoriChatPhase.cancelled.rawValue, "cancelled")
    }

    func testThinkingMotionProfileUsesEnergyBandWithoutChangingChatPhase() {
        let phase = MoriChatPhase.thinking
        let low = MoriThinkingMotionProfile.forBand(.low)
        let balanced = MoriThinkingMotionProfile.forBand(.balanced)
        let high = MoriThinkingMotionProfile.forBand(.high)

        XCTAssertEqual(phase, .thinking)
        XCTAssertLessThan(low.breathingFrequency, balanced.breathingFrequency)
        XCTAssertLessThan(balanced.breathingFrequency, high.breathingFrequency)
        XCTAssertLessThan(low.breathingAmplitude, balanced.breathingAmplitude)
        XCTAssertLessThan(balanced.breathingAmplitude, high.breathingAmplitude)
        XCTAssertLessThan(low.tiltFrequency, balanced.tiltFrequency)
        XCTAssertLessThan(balanced.tiltFrequency, high.tiltFrequency)
        XCTAssertLessThan(low.tiltAmplitudeDegrees, balanced.tiltAmplitudeDegrees)
        XCTAssertLessThan(balanced.tiltAmplitudeDegrees, high.tiltAmplitudeDegrees)
    }

    func testLatestEnergyBandCanBeResolvedIndependentlyAfterThinking() {
        let latestBand: MoriEnergyBand = .high
        let profile = MoriThinkingMotionProfile.forBand(latestBand)

        XCTAssertEqual(profile, MoriThinkingMotionProfile.forBand(.high))
        XCTAssertNotEqual(profile, MoriThinkingMotionProfile.forBand(.low))
        XCTAssertEqual(MoriChatPhase.cancelled.rawValue, "cancelled")
    }
}
