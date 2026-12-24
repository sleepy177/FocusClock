import XCTest
import CoreGraphics
@testable import FocusClock

final class FocusInteractionMotionTests: XCTestCase {
    func testBeamProjectsEachTouchToItsOwnPerimeterOrigin() {
        let geometry = FocusBeamGeometry(size: CGSize(width: 300, height: 54), radius: 27)
        let left = geometry.nearestFraction(to: CGPoint(x: 22, y: 5))
        let right = geometry.nearestFraction(to: CGPoint(x: 278, y: 49))
        XCTAssertGreaterThan(FocusBeamGeometry.circularDistance(left, right), 0.22)
        XCTAssertLessThan(hypot(geometry.point(at: left).x - 22, geometry.point(at: left).y - 5), 11)
        XCTAssertLessThan(hypot(geometry.point(at: right).x - 278, geometry.point(at: right).y - 49), 11)
        XCTAssertEqual(geometry.point(at: 0), geometry.point(at: 1))
    }

    func testBeamCoverageGrowsBothWaysThenFades() {
        XCTAssertLessThan(FocusBeamPhase(progress: 0).coverage, 0.02)
        XCTAssertGreaterThan(FocusBeamPhase(progress: 0.30).coverage, 0.20)
        XCTAssertEqual(FocusBeamPhase(progress: 0.65).coverage, 0.5, accuracy: 0.001)
        XCTAssertEqual(FocusBeamPhase(progress: 0.65).opacity, 1, accuracy: 0.001)
        XCTAssertEqual(FocusBeamPhase(progress: 1).opacity, 0, accuracy: 0.001)
        XCTAssertEqual(FocusBeamGeometry.circularDistance(0.98, 0.02), 0.04, accuracy: 0.001)
    }

    func testBeamOriginSurvivesMultilineLayoutChanges() {
        let first = FocusBeamGeometry(size: CGSize(width: 320, height: 54), radius: 27)
        let origin = first.nearestFraction(to: CGPoint(x: 295, y: 27))
        let next = FocusBeamGeometry(size: CGSize(width: 320, height: 90), radius: 45)
        let point = next.point(at: origin)
        XCTAssertGreaterThan(point.x, 240)
        XCTAssertGreaterThanOrEqual(point.y, 0)
        XCTAssertLessThanOrEqual(point.y, 90)
    }

    func testRapidDockRetargetPreservesTheActuallyVisibleComposition() throws {
        var stack = FocusDockWaveStack()
        let old = try XCTUnwrap(stack.select(.tasks, anchorX: 0.375, at: 1, duration: 0.5))
        let middle = try XCTUnwrap(stack.layers.last).progress(at: 1.2)
        XCTAssertEqual(middle, 0.4, accuracy: 0.001)
        let new = try XCTUnwrap(stack.select(.timeline, anchorX: 0.625, at: 1.2, duration: 0.5))
        XCTAssertEqual(stack.layers.count, 3)
        XCTAssertEqual(stack.layers[1].progress(at: 1.4), middle, accuracy: 0.001)
        XCTAssertEqual(stack.layers[2].progress(at: 1.2), 0, accuracy: 0.001)
        stack.finish(old)
        XCTAssertEqual(stack.layers.count, 3, "A cancelled settle cannot remove a newer wave.")
        stack.finish(new)
        XCTAssertEqual(stack.layers.count, 1)
        XCTAssertEqual(stack.layers.first?.tab, .timeline)
        XCTAssertFalse(stack.isAnimating)
    }

    func testReducedMotionSwitchesImmediatelyAndKeepsOneLayer() {
        var stack = FocusDockWaveStack()
        _ = stack.select(.settings, anchorX: 0.875, at: 1, duration: 0)
        XCTAssertFalse(stack.isAnimating)
        XCTAssertEqual(stack.layers.count, 1)
        XCTAssertEqual(stack.layers.first?.tab, .settings)
    }

    func testDockWaveReachesEndAcrossPhoneAndTablet() {
        for size in [CGSize(width: 390, height: 700), CGSize(width: 1024, height: 1100)] {
            let source = CGRect(x: size.width * 0.625 - 12, y: size.height - 8, width: 24, height: 24)
            let start = WaveFront(progress: 0, source: source, size: size, style: FocusDockWaveDesign.style)
            XCTAssertFalse(start.launched)
            let finished = WaveFront(progress: 1, source: source, size: size, style: FocusDockWaveDesign.style)
            XCTAssertTrue(finished.hasCleared)
        }
    }
}
