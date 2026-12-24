import XCTest
import CoreGraphics
@testable import FocusClock

final class Focus609RegressionTests: XCTestCase {
    func testMoriCloseCanReverseVisibleOpeningAndIgnoreRepeatedClosing() {
        XCTAssertEqual(MoriSpaceCloseAction.resolve(presented: true, direction: .opening,
            travellingVisible: true, reduceMotion: false), .reverseVisible)
        XCTAssertEqual(MoriSpaceCloseAction.resolve(presented: true, direction: .opening,
            travellingVisible: false, reduceMotion: false), .dismissUnrevealed)
        XCTAssertEqual(MoriSpaceCloseAction.resolve(presented: true, direction: nil,
            travellingVisible: false, reduceMotion: false), .animateReturn)
        XCTAssertEqual(MoriSpaceCloseAction.resolve(presented: true, direction: .closing,
            travellingVisible: true, reduceMotion: false), .ignore)
        XCTAssertEqual(MoriSpaceCloseAction.resolve(presented: false, direction: nil,
            travellingVisible: false, reduceMotion: false), .ignore)
        XCTAssertEqual(MoriSpaceCloseAction.resolve(presented: true, direction: .opening,
            travellingVisible: true, reduceMotion: true), .dismissUnrevealed)
    }

    func testTallThreeActionRailReservesTitleSpaceAndStaysInsideRow() {
        for width in [CGFloat(280), 320, 360, 480, 720] {
            for height in [CGFloat(64), 88, 108, 140] {
                let layout = LiquidSwipeGeometry(width: width, height: height, count: 3, gap: 10)
                XCTAssertGreaterThanOrEqual(layout.cardWidth(layout.fullReveal) + 0.001, min(128, width * 0.38))
                XCTAssertGreaterThanOrEqual(layout.actionWidth(layout.fullReveal), 44)
                for fraction in [CGFloat(0), 0.2, 0.5, 0.8, 1] {
                    let pull = layout.fullReveal * fraction
                    let total = layout.cardWidth(pull) + 3 * (layout.actionWidth(pull) + 10 * layout.fraction(pull))
                    XCTAssertEqual(total, width, accuracy: 0.01)
                }
            }
        }
    }

    func testSingleActionRailContinuesToUseFullRowHeight() {
        let layout = LiquidSwipeGeometry(width: 340, height: 90, count: 1, gap: 10)
        XCTAssertEqual(layout.actionWidth(layout.fullReveal), 90)
        XCTAssertEqual(layout.cardWidth(layout.fullReveal), 240)
    }
}
