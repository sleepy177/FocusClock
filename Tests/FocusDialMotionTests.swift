import XCTest
import CoreGraphics
@testable import FocusClock

final class FocusDialMotionTests: XCTestCase {
    func testProgressGeometryStartsAtTwelveAndMatchesClockwiseArc() {
        let size = CGSize(width: 220, height: 220)
        let top = FocusDialGeometry.point(in: size, radius: 102, fraction: 0)
        let right = FocusDialGeometry.point(in: size, radius: 102, fraction: 0.25)
        let bottom = FocusDialGeometry.point(in: size, radius: 102, fraction: 0.5)
        let closed = FocusDialGeometry.point(in: size, radius: 102, fraction: 1)
        XCTAssertEqual(top.x, 110, accuracy: 0.001)
        XCTAssertEqual(top.y, 8, accuracy: 0.001)
        XCTAssertEqual(right.x, 212, accuracy: 0.001)
        XCTAssertEqual(right.y, 110, accuracy: 0.001)
        XCTAssertEqual(bottom.y, 212, accuracy: 0.001)
        XCTAssertEqual(closed.x, top.x, accuracy: 0.001)
        XCTAssertEqual(closed.y, top.y, accuracy: 0.001)
    }

    func testWaveStartsAndEndsAtZeroOpacityAndReversesOnPause() {
        for expanding in [false, true] {
            XCTAssertEqual(FocusDialWave(progress: 0, expanding: expanding).opacity, 0)
            XCTAssertEqual(FocusDialWave(progress: 1, expanding: expanding).opacity, 0)
            XCTAssertEqual(FocusDialWave(progress: 0.5, expanding: expanding).opacity, 1)
        }
        XCTAssertEqual(FocusDialWave(progress: 0, expanding: true).distance, 0)
        XCTAssertEqual(FocusDialWave(progress: 1, expanding: true).distance, 0.5)
        XCTAssertEqual(FocusDialWave(progress: 0, expanding: false).distance, 0.5)
        XCTAssertEqual(FocusDialWave(progress: 1, expanding: false).distance, 0)
        XCTAssertGreaterThan(FocusDialWave(progress: 0.75, expanding: true).distance,
                             FocusDialWave(progress: 0.25, expanding: true).distance)
    }

    func testNormalizationAndSmallLayoutStayFinite() {
        XCTAssertEqual(FocusDialGeometry.fraction(-5), 0)
        XCTAssertEqual(FocusDialGeometry.fraction(5), 1)
        XCTAssertEqual(FocusDialGeometry.fraction(.nan), 0)
        XCTAssertEqual(FocusDialGeometry.fraction(0.24), 0.24)
        let p = FocusDialGeometry.point(in: CGSize(width: 8, height: 10), radius: 30, fraction: 0.25)
        XCTAssertEqual(p.x, 8, accuracy: 0.001)
        XCTAssertEqual(p.y, 5, accuracy: 0.001)
    }
}
