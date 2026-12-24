import XCTest
@testable import FocusClock

final class FocusDialMotionTests: XCTestCase {
    func testInvalidProgressCannotPaintOutsideTheDialOrChart() {
        for bad in [-5.0, -.infinity, .infinity, .nan] {
            XCTAssertEqual(FocusDialGeometry.fraction(bad), 0)
        }
        XCTAssertEqual(FocusDialGeometry.fraction(5), 1)
        XCTAssertEqual(FocusDialGeometry.fraction(0.24), 0.24)
    }

    func testDialDoesNotSweepOnStartResetPauseOrRollover() {
        for value in [0.0, 1.0, .nan] {
            XCTAssertFalse(FocusDialGeometry.animatesTick(value, running: true, reduceMotion: false))
        }
        XCTAssertFalse(FocusDialGeometry.animatesTick(0.7, running: false, reduceMotion: false))
        XCTAssertFalse(FocusDialGeometry.animatesTick(0.7, running: true, reduceMotion: true))
        XCTAssertTrue(FocusDialGeometry.animatesTick(0.7, running: true, reduceMotion: false))
    }
}
