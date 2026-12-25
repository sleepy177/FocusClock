import XCTest
import CoreGraphics
import SwiftUI
@testable import FocusClock

final class FocusInteractionMotionTests: XCTestCase {
    func testComposerFrostDoesNotTreatKeyboardAsHomeIndicator() {
        XCTAssertEqual(FocusScrollEdgeCoverage.composerBottomInset(34, keyboardFocused: false), 34)
        XCTAssertEqual(FocusScrollEdgeCoverage.composerBottomInset(335, keyboardFocused: true), 0)
        XCTAssertEqual(FocusScrollEdgeCoverage.composerBottomInset(335, keyboardFocused: false), 44)
        XCTAssertEqual(FocusScrollEdgeCoverage.composerBottomInset(-8, keyboardFocused: false), 0)
    }

    func testScrollFrostOnlyWhenContentActuallyExtendsUnderChrome() {
        let top = FocusScrollEdgeCoverage.resolve(offset: -80, contentHeight: 800,
                                                  viewportHeight: 600, topInset: 80, bottomInset: 60)
        XCTAssertEqual(top.top, 0)
        XCTAssertEqual(top.bottom, 1)
        let bottom = FocusScrollEdgeCoverage.resolve(offset: 260, contentHeight: 800,
                                                     viewportHeight: 600, topInset: 80, bottomInset: 60)
        XCTAssertEqual(bottom.top, 1)
        XCTAssertEqual(bottom.bottom, 0)
        let short = FocusScrollEdgeCoverage.resolve(offset: -80, contentHeight: 300,
                                                    viewportHeight: 600, topInset: 80, bottomInset: 60)
        XCTAssertEqual(short, FocusScrollEdgeCoverage())
        XCTAssertFalse(short.showsTopMaterial)
        XCTAssertFalse(short.showsBottomMaterial)
        XCTAssertFalse(top.showsTopMaterial)
        XCTAssertTrue(top.showsBottomMaterial)
        XCTAssertTrue(bottom.showsTopMaterial)
        XCTAssertFalse(bottom.showsBottomMaterial)
    }

    func testScrollFrostTracksReversibleScrollWithShortSmoothRamp() {
        func edge(_ offset: CGFloat) -> CGFloat {
            FocusScrollEdgeCoverage.resolve(offset: offset, contentHeight: 1000,
                                            viewportHeight: 600, topInset: 80, bottomInset: 60).top
        }
        XCTAssertEqual(edge(-90), 0)
        XCTAssertEqual(edge(-80), 0)
        XCTAssertEqual(edge(-68), 0.5)
        XCTAssertEqual(edge(-56), 1)
        XCTAssertEqual(edge(-68), 0.5)
        XCTAssertEqual(edge(-80), 0)
        XCTAssertLessThan(FocusScrollEdgeCoverage.feather(viewportHeight: 480),
                          FocusScrollEdgeCoverage.feather(viewportHeight: 900))
        XCTAssertEqual(FocusScrollEdgeCoverage.feather(viewportHeight: 1500), 120)
    }

    func testMoriForegroundRevealsWholeComponentsAndReverses() {
        let ranges: [(Double, Double)] = [(0.23, 0.69), (0.22, 0.82), (0.46, 0.96)]
        for (start, end) in ranges {
            func f(_ progress: Double) -> Double {
                MoriComponentReveal.fraction(progress: progress, start: start, end: end)
            }
            XCTAssertEqual(f(0), 0)
            XCTAssertEqual(f(start), 0)
            XCTAssertEqual(f((start + end) / 2), 0.5, accuracy: 0.0001)
            XCTAssertEqual(f(end), 1)
            XCTAssertEqual(f(1), 1)
            let forward = (0...100).map { f(Double($0) / 100) }
            let reversed = (0...100).reversed().map { f(Double($0) / 100) }
            XCTAssertEqual(Array(forward.reversed()), reversed)
            for pair in zip(forward, forward.dropFirst()) {
                XCTAssertLessThanOrEqual(pair.0, pair.1)
            }
        }
    }

    func testCalendarEmphasisIsReservedForActualRecordsSelectionAndToday() {
        XCTAssertEqual(FocusCalendarDayRole.resolve(selected: false, today: false, hasRecords: false), .ordinary)
        XCTAssertEqual(FocusCalendarDayRole.resolve(selected: false, today: true, hasRecords: false), .today)
        XCTAssertEqual(FocusCalendarDayRole.resolve(selected: false, today: false, hasRecords: true), .recorded)
        XCTAssertEqual(FocusCalendarDayRole.resolve(selected: false, today: true, hasRecords: true), .recorded)
        XCTAssertEqual(FocusCalendarDayRole.resolve(selected: true, today: true, hasRecords: true), .selected)
        XCTAssertEqual(FocusCalendarDayRole.resolve(selected: true, today: false, hasRecords: false), .selected)
    }

    func testOnlyFocusedFieldShowsOutline() {
        for contrast in [false, true] {
            let inactive = FocusFieldOutline(focused: false, highContrast: contrast)
            XCTAssertEqual(inactive.width, 0)
            XCTAssertEqual(inactive.opacity, 0)
            let active = FocusFieldOutline(focused: true, highContrast: contrast)
            XCTAssertEqual(active.width, contrast ? 3 : 2)
            XCTAssertGreaterThanOrEqual(active.opacity, 0.8)
            XCTAssertLessThanOrEqual(active.opacity, 1)
        }
    }

    func testFocusIndicatorKeepsThemeHueAndNonTextContrast() {
        let systemBlue = FocusIndicatorColor(red: 10.0 / 255, green: 132.0 / 255, blue: 1)
        let blueInk = systemBlue.accessible(dark: false, increased: false)
        XCTAssertEqual(blueInk.red, systemBlue.red, accuracy: 0.0001)
        XCTAssertEqual(blueInk.green, systemBlue.green, accuracy: 0.0001)
        XCTAssertEqual(blueInk.blue, systemBlue.blue, accuracy: 0.0001)
        let options = [systemBlue, FocusIndicatorColor(red: 1, green: 0.9, blue: 0.1),
            FocusIndicatorColor(red: 0.11, green: 0.13, blue: 0.2),
            FocusIndicatorColor(red: 1, green: 1, blue: 1),
            FocusIndicatorColor(red: 0, green: 0, blue: 0)]
        for dark in [false, true] {
            for increased in [false, true] {
                for accent in options {
                    let ink = accent.accessible(dark: dark, increased: increased)
                    XCTAssertGreaterThanOrEqual(ink.contrast(against: dark ? 0.045 : 0.90),
                                                increased ? 4.5 : 3.0)
                    XCTAssertTrue([ink.red, ink.green, ink.blue].allSatisfy { (0...1).contains($0) })
                }
            }
        }
        XCTAssertEqual(FocusFieldOutline(focused: true, highContrast: false).opacity, 1)
    }

    func testAccentTextIsReadableOnObservedNativeCardTones() {
        let blue = FocusIndicatorColor(red: 10.0 / 255, green: 132.0 / 255, blue: 1)
        let colors = [blue, FocusIndicatorColor(red: 1, green: 0.23, blue: 0.19),
                      FocusIndicatorColor(red: 1, green: 0.9, blue: 0.1),
                      FocusIndicatorColor(red: 0.15, green: 0.2, blue: 0.35),
                      FocusIndicatorColor(red: 1, green: 1, blue: 1),
                      FocusIndicatorColor(red: 0, green: 0, blue: 0)]
        for dark in [true, false] {
            for color in colors {
                let ink = color.readableText(dark: dark)
                XCTAssertGreaterThanOrEqual(ink.contrast(against: FocusIndicatorColor.textSurface(dark: dark)), 4.5)
                XCTAssertTrue([ink.red, ink.green, ink.blue].allSatisfy { (0...1).contains($0) })
            }
            let ink = blue.readableText(dark: dark)
            XCTAssertGreaterThan(ink.blue, ink.green)
            XCTAssertGreaterThan(ink.green, ink.red)
        }
    }

    func testBrightNativeGlassActionsSelectDarkInkInAnyAppearance() {
        // The actual native button, in light and dark mode, stays saturated blue.
        let captured = [FocusIndicatorColor(red: 10.0 / 255, green: 131.0 / 255, blue: 254.0 / 255),
                        FocusIndicatorColor(red: 8.0 / 255, green: 131.0 / 255, blue: 1),
                        FocusIndicatorColor(red: 1, green: 0.23, blue: 0.19)]
        for tint in captured {
            XCTAssertTrue(tint.prefersDarkInk)
            XCTAssertGreaterThanOrEqual(tint.contrast(against: 0), 4.5)
        }
        for scheme: ColorScheme in [.light, .dark] {
            for glass in [true, false] {
                let saturated = Color(red: 8.0 / 255, green: 131.0 / 255, blue: 1)
                XCTAssertEqual(focusSurfaceForeground(for: saturated, useLiquidGlass: glass, colorScheme: scheme), .black)
                XCTAssertEqual(focusSurfaceForeground(for: nil, useLiquidGlass: glass, colorScheme: scheme), .primary)
            }
        }
        let navy = FocusIndicatorColor(red: 0.05, green: 0.12, blue: 0.25)
        XCTAssertFalse(navy.prefersDarkInk)
        XCTAssertGreaterThanOrEqual(navy.contrast(against: 1), 4.5)
    }

    func testNotificationButtonsNeverBecomeFullHeightStripes() {
        for width: CGFloat in [225, 240, 280, 320, 393, 540, 768] {
            for height: CGFloat in [64, 72, 88, 118] {
                for count: CGFloat in [1, 2, 3] {
                    let gap = LiquidSwipeGeometry.spacing(width: width, height: height, count: count)
                    let row = LiquidSwipeGeometry(width: width, height: height, count: count, gap: gap)
                    XCTAssertGreaterThanOrEqual(row.buttonWidth + 0.001, 44)
                    XCTAssertGreaterThanOrEqual(row.buttonRadius, 0.3 * min(row.buttonWidth, height))
                    XCTAssertTrue(row.actions(0).isEmpty)
                    XCTAssertEqual(row.actions(row.fullReveal).count, Int(count))
                    for step in 1...150 {
                        let pull = row.maximumPull * CGFloat(step) / 150
                        let items = row.actions(pull)
                        XCTAssertEqual(items.first?.index, 0)
                        var right = width
                        for item in items {
                            XCTAssertEqual(item.rect.height, height)
                            XCTAssertEqual(item.rect.maxX, right, accuracy: 0.001)
                            XCTAssertGreaterThanOrEqual(item.rect.width + 0.001, row.buttonWidth)
                            XCTAssertGreaterThanOrEqual(item.rect.minX, -0.001)
                            XCTAssertTrue((0...1).contains(item.neck))
                            XCTAssertTrue((0...1).contains(item.glyphOpacity))
                            right = item.rect.minX - gap
                        }
                    }
                }
            }
        }
    }

    func testNotificationClearsFromRightAndRetracesOnReversal() throws {
        for count: CGFloat in [1, 2, 3] {
            let row = LiquidSwipeGeometry(width: 352, height: 68, count: count, gap: 8)
            for n in 1...Int(count) {
                let items = row.actions(row.step * CGFloat(n))
                XCTAssertEqual(items.map { $0.index }, Array(0..<n))
                XCTAssertEqual(items.first?.rect.maxX, row.width)
                XCTAssertEqual(items.last?.glyphOpacity, 1)
                XCTAssertEqual(items.last?.neck, 0)
            }
            let partial = row.actions(row.step * 0.8)
            XCTAssertEqual(partial.count, 1)
            XCTAssertGreaterThan(try XCTUnwrap(partial.first).neck, 0.5)
            let deep = row.actions(row.confirmationPull)
            XCTAssertEqual(deep.count, 1)
            XCTAssertEqual(try XCTUnwrap(deep.first).rect.width, row.confirmationPull - row.gap, accuracy: 0.001)
            let travel = row.drag(from: row.confirmationPull, previousX: 0, currentX: row.confirmationPull - row.fullReveal)
            XCTAssertEqual(row.actions(travel).map { $0.rect }, row.actions(row.fullReveal).map { $0.rect })
            XCTAssertEqual(row.restingPull(row.maximumPull, origin: 0, projected: 1200), row.fullReveal)
            XCTAssertEqual(row.restingPull(0, origin: row.fullReveal, projected: 1200), 0)
            XCTAssertEqual(row.restingPull(9, origin: 0, projected: 1200), 0)
        }
    }

    func testFusionNeckTangentsFollowActualNativeRoundedShoulders() {
        for height: CGFloat in [44, 64, 94] {
            for progress: CGFloat in [0.91, 0.93, 0.96, 0.98] {
                for count: CGFloat in [1, 3] {
                    let width: CGFloat = 362
                    let layout = LiquidSwipeGeometry(width: width, height: height, count: count,
                                                      gap: LiquidSwipeGeometry.spacing(width: width, height: height, count: count))
                    let pull = layout.step * progress
                    let card = CGRect(x: -pull, y: 0, width: width, height: height)
                    let item = layout.actions(pull)[0]
                    let lobe = item.rect
                    let l = RoundedRectangle(cornerRadius: layout.cornerRadius, style: .continuous).path(in: card)
                    let r = RoundedRectangle(cornerRadius: layout.buttonRadius, style: .continuous).path(in: lobe)
                    let bridge = FocusGooeyBridge(strength: item.neck)
                    guard let c = bridge.upperContour(left: l, leftBounds: card, right: r, rightBounds: lobe),
                          let p = bridge.path(left: l, leftBounds: card, right: r, rightBounds: lobe) else {
                        XCTFail("An intermediate neck must exist."); continue
                    }
                    XCTAssertGreaterThan(c.leftTangent.y, c.left.y)
                    XCTAssertGreaterThan(c.rightTangent.y, c.right.y)
                    XCTAssertGreaterThanOrEqual(c.leftTangent.x, c.left.x)
                    XCTAssertLessThanOrEqual(c.rightTangent.x, c.right.x)
                    XCTAssertEqual(c.leftThroatControl.y, c.throat.y)
                    XCTAssertEqual(c.rightThroatControl.y, c.throat.y)
                    XCTAssertLessThan(c.leftTangent.x, c.leftThroatControl.x)
                    XCTAssertGreaterThan(c.rightTangent.x, c.rightThroatControl.x)
                    XCTAssertTrue(p.contains(CGPoint(x: c.throat.x, y: height / 2)))
                    XCTAssertTrue(l.contains(CGPoint(x: c.left.x - 0.05, y: c.left.y)))
                    XCTAssertTrue(r.contains(CGPoint(x: c.right.x + 0.05, y: c.right.y)))
                }
            }
        }
    }

    func testFusedNotificationPathActuallyContainsNecksAndSeparatesAtRest() {
        for count: CGFloat in [1, 2, 3] {
            let height: CGFloat = 64
            let width: CGFloat = 352
            let gap = LiquidSwipeGeometry.spacing(width: width, height: height, count: count)
            let row = LiquidSwipeGeometry(width: width, height: height, count: count, gap: gap)
            for index in 0..<Int(count) {
                let activePull = row.step * (CGFloat(index) + 0.93)
                let rect = CGRect(x: -activePull, y: 0, width: width + activePull, height: height)
                let active = FocusSwipeFusionShape(layout: row, pull: activePull).path(in: rect)
                let last = row.actions(activePull)[index]
                let seam = (row.cardWidth(activePull) + last.rect.minX) / 2
                XCTAssertFalse(active.contains(CGPoint(x: rect.minX + 1, y: 1)))
                XCTAssertTrue(active.contains(CGPoint(x: seam, y: height / 2)))
                XCTAssertFalse(active.contains(CGPoint(x: seam, y: 1)))
            }
            let openBounds = CGRect(x: -row.fullReveal, y: 0, width: width + row.fullReveal, height: height)
            let open = FocusSwipeFusionShape(layout: row, pull: row.fullReveal).path(in: openBounds)
            for item in row.actions(row.fullReveal) {
                XCTAssertFalse(open.contains(CGPoint(x: item.rect.minX - gap / 2, y: height / 2)))
                XCTAssertFalse(open.contains(CGPoint(x: item.rect.minX + 1, y: 1)))
                XCTAssertTrue(open.contains(CGPoint(x: item.rect.midX, y: height / 2)))
            }
            let bounds = CGRect(x: 0, y: 0, width: row.buttonWidth, height: height)
            let clipped = FocusSwipeTint(layout: row, covered: 40).path(in: bounds)
            XCTAssertFalse(clipped.contains(CGPoint(x: 32, y: height / 2)))
            XCTAssertTrue(clipped.contains(CGPoint(x: 50, y: height / 2)))
        }
    }

    func testInsightMaterialMorphPreservesExactSourceAndDestination() {
        let source = CGRect(x: 122, y: 208, width: 72, height: 42)
        let destination = CGRect(x: 20, y: 66, width: 352, height: 78)
        XCTAssertEqual(FocusInsightMorphGeometry.rect(from: source, to: destination, progress: 0), source)
        XCTAssertEqual(FocusInsightMorphGeometry.rect(from: source, to: destination, progress: 1), destination)
        let half = FocusInsightMorphGeometry.rect(from: source, to: destination, progress: 0.5)
        XCTAssertEqual(half.midX, (source.midX + destination.midX) / 2, accuracy: 0.001)
        XCTAssertEqual(half.midY, (source.midY + destination.midY) / 2, accuracy: 0.001)
        XCTAssertEqual(half.width, (source.width + destination.width) / 2, accuracy: 0.001)
        XCTAssertEqual(FocusInsightMorphGeometry.contentOpacity(progress: 0.25), 0)
        XCTAssertEqual(FocusInsightMorphGeometry.contentOpacity(progress: 1), 1, accuracy: 0.001)
        XCTAssertGreaterThan(FocusInsightMorphGeometry.contentOpacity(progress: 0.75),
                             FocusInsightMorphGeometry.contentOpacity(progress: 0.5))
    }

    func testNotificationSettleInheritsReleaseVelocityAndStaysBounded() {
        for velocity: CGFloat in [-600, 0, 600] {
            let spring = LiquidSwipeMotion(from: 72, to: 140, start: 1, duration: 0.34,
                                           initialVelocity: velocity, upperBound: 140)
            XCTAssertEqual(spring.value(at: 1), 72)
            let dt = 0.000001
            let observed = (spring.value(at: 1 + dt) - 72) / CGFloat(dt)
            XCTAssertEqual(observed, velocity, accuracy: 0.15)
            for frame in 0...120 {
                let x = spring.value(at: 1 + Double(frame) / 240)
                XCTAssertGreaterThanOrEqual(x, 0)
                XCTAssertLessThanOrEqual(x, 140)
            }
            XCTAssertEqual(spring.value(at: 1.34), 140)
        }
        let closing = LiquidSwipeMotion(from: 72, to: 0, start: 1, duration: 0.34,
                                         initialVelocity: 120, upperBound: 140)
        // A reverse release travels briefly in the measured direction before
        // the critically damped spring carries it to the chosen rest position.
        XCTAssertGreaterThan(closing.value(at: 1.0001), 72)
        XCTAssertEqual(closing.value(at: 1.34), 0)
    }

    func testOverdragReversesOnFirstPointWithoutJump() {
        let row = LiquidSwipeGeometry(width: 352, height: 68, count: 3, gap: 7)
        let open = row.drag(from: 0, previousX: 0, currentX: -310)
        XCTAssertEqual(open, 310)
        XCTAssertGreaterThan(open, row.fullReveal)
        XCTAssertEqual(row.drag(from: open, previousX: -310, currentX: -309), open - 1)
        XCTAssertEqual(row.drag(from: 37, previousX: -14, currentX: -14), 37)
        XCTAssertEqual(row.drag(from: 37, previousX: -14, currentX: 88), 0)
    }

    func testOnlyNewestDockLayerOwnsSharedCommandsAndRenderer() throws {
        var stack = FocusDockWaveStack()
        let firstTimeline = try XCTUnwrap(stack.select(.timeline, anchorX: 0.625, at: 1, duration: 0.5))
        let tasksLayer = try XCTUnwrap(stack.select(.tasks, anchorX: 0.375, at: 1.1, duration: 0.5))
        let latestTimeline = try XCTUnwrap(stack.select(.timeline, anchorX: 0.625, at: 1.2, duration: 0.5))
        XCTAssertTrue(stack.layers.contains { $0.id == firstTimeline })
        XCTAssertTrue(stack.layers.contains { $0.id == tasksLayer })
        XCTAssertFalse(stack.owns(firstTimeline))
        XCTAssertFalse(stack.owns(tasksLayer))
        XCTAssertTrue(stack.owns(latestTimeline))
        XCTAssertEqual(stack.layers.filter { stack.owns($0.id) }.count, 1)
        stack.finish(firstTimeline)
        XCTAssertTrue(stack.owns(latestTimeline), "Old completion cannot steal current page ownership.")
        stack.finish(latestTimeline)
        XCTAssertEqual(stack.layers.count, 1)
        XCTAssertTrue(stack.owns(latestTimeline))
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
