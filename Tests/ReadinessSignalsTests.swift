import XCTest
@testable import FocusClock

final class ReadinessSignalsTests: XCTestCase {
    func testSleepIntervalsMergeOverlappingSamplesFromMultipleSources() {
        let base = Date(timeIntervalSince1970: 1_800_000_000)
        let intervals = [
            DateInterval(start: base, end: base.addingTimeInterval(4 * 60 * 60)),
            DateInterval(start: base.addingTimeInterval(60 * 60), end: base.addingTimeInterval(5 * 60 * 60)),
            DateInterval(start: base.addingTimeInterval(5 * 60 * 60), end: base.addingTimeInterval(6 * 60 * 60))
        ]

        XCTAssertEqual(SleepIntervalMerger.totalDuration(intervals), 6 * 60 * 60, accuracy: 0.001)
    }

    func testSleepIntervalMergerKeepsSeparateSleepPeriodsSeparate() {
        let base = Date(timeIntervalSince1970: 1_800_000_000)
        let intervals = [
            DateInterval(start: base, end: base.addingTimeInterval(60 * 60)),
            DateInterval(start: base.addingTimeInterval(3 * 60 * 60), end: base.addingTimeInterval(5 * 60 * 60))
        ]

        XCTAssertEqual(SleepIntervalMerger.totalDuration(intervals), 3 * 60 * 60, accuracy: 0.001)
    }

    func testSleepIntervalMergerReturnsZeroForNoSamples() {
        XCTAssertEqual(SleepIntervalMerger.totalDuration([]), 0, accuracy: 0.001)
    }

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
