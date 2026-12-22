import XCTest
@testable import FocusClock

final class ReadinessSignalsTests: XCTestCase {
    func testAvailableMetricCountTracksOnlyPresentHealthSamples() {
        let signals = ReadinessSignals(
            sleepRatio: nil,
            rhrDelta: nil,
            hrvRatio: nil,
            yesterdayLoad: nil,
            sleepHours: 7.5,
            restingHeartRateBPM: nil,
            hrvMilliseconds: 42,
            yesterdayActiveEnergyKcal: nil
        )

        XCTAssertEqual(signals.availableMetricCount, 2)
        XCTAssertTrue(signals.hasReadableMetrics)
    }

    func testNoHealthSamplesProducesNoAvailableMetricCards() {
        let signals = ReadinessSignals(
            sleepRatio: nil,
            rhrDelta: nil,
            hrvRatio: nil,
            yesterdayLoad: nil,
            sleepHours: nil,
            restingHeartRateBPM: nil,
            hrvMilliseconds: nil,
            yesterdayActiveEnergyKcal: nil
        )

        XCTAssertEqual(signals.availableMetricCount, 0)
        XCTAssertFalse(signals.hasReadableMetrics)
    }

    func testOneBaselineComparisonIsNotEnoughForReadinessEstimate() {
        let signals = ReadinessSignals(
            sleepRatio: 0.55,
            rhrDelta: nil,
            hrvRatio: nil,
            yesterdayLoad: nil,
            sleepHours: 4.0,
            restingHeartRateBPM: nil,
            hrvMilliseconds: nil,
            yesterdayActiveEnergyKcal: nil
        )

        XCTAssertTrue(signals.hasReadableMetrics)
        XCTAssertFalse(signals.hasEnoughForReadiness)
    }

    func testTwoIndependentBaselineComparisonsAllowReadinessEstimate() {
        let signals = ReadinessSignals(
            sleepRatio: 0.92,
            rhrDelta: 2,
            hrvRatio: nil,
            yesterdayLoad: nil,
            sleepHours: 7.0,
            restingHeartRateBPM: 61,
            hrvMilliseconds: nil,
            yesterdayActiveEnergyKcal: nil
        )

        XCTAssertTrue(signals.hasEnoughForReadiness)
    }

    func testRawMetricsWithoutBaselineComparisonsDoNotProduceReadinessEstimate() {
        let signals = ReadinessSignals(
            sleepRatio: nil,
            rhrDelta: nil,
            hrvRatio: nil,
            yesterdayLoad: nil,
            sleepHours: 7.0,
            restingHeartRateBPM: 61,
            hrvMilliseconds: 42,
            yesterdayActiveEnergyKcal: 300
        )

        XCTAssertTrue(signals.hasReadableMetrics)
        XCTAssertFalse(signals.hasEnoughForReadiness)
    }
}
