import XCTest
import CoreGraphics
@testable import FocusClock

final class MoriVideoRegressionTests: XCTestCase {
    func testRailPreservesRigidCardAndActionsAtEveryProgress() {
        for count in [CGFloat(1), 2, 3] {
            let rail = LiquidSwipeGeometry(width: 352, height: 64, count: count, gap: 10)
            for fraction in [CGFloat(0), 0.2, 0.5, 0.8, 1] {
                let pull = rail.fullReveal * fraction
                for item in rail.actions(pull) {
                    XCTAssertEqual(item.rect.height, rail.height)
                    XCTAssertEqual(item.rect.width, rail.buttonWidth)
                }
                XCTAssertGreaterThanOrEqual(rail.cardWidth(pull), 72)
            }
            XCTAssertEqual(rail.buttonWidth, rail.height, accuracy: 0.001)
        }
    }

    func testMoriCloseWatchdogAllowsTheFullReturnButCannotTrapNavigation() {
        let normalReturn = MoriWaveDesign.duration / MoriWaveDesign.style.returnSpeed
        XCTAssertGreaterThanOrEqual(MoriWaveDesign.closeWatchdogDuration, normalReturn + 2.0)
        XCTAssertLessThan(MoriWaveDesign.closeWatchdogDuration, 8.0)
    }

    func testRailTranslatesConstantWidthCardInsteadOfReflowingIt() {
        let rail = LiquidSwipeGeometry(width: 352, height: 64, count: 3, gap: 10)
        XCTAssertEqual(rail.cardTranslation(0), 0)
        for fraction in [CGFloat(0.15), 0.5, 0.85, 1] {
            let pull = rail.fullReveal * fraction
            XCTAssertEqual(rail.cardTranslation(pull), -pull, accuracy: 0.001)
            XCTAssertEqual(rail.cardWidth(pull) - rail.cardTranslation(pull), rail.width, accuracy: 0.001)
        }
    }

    func testNarrowRailNeverExpandsOutsideContainer() {
        let rail = LiquidSwipeGeometry(width: 250, height: 84, count: 3, gap: 10)
        for fraction in [CGFloat(0), 0.33, 0.8, 1] {
            let pull = rail.fullReveal * fraction
            XCTAssertGreaterThanOrEqual(rail.cardWidth(pull), 72)
            for item in rail.actions(pull) {
                XCTAssertGreaterThanOrEqual(item.rect.minX, 0)
                XCTAssertLessThanOrEqual(item.rect.maxX, rail.width)
            }
        }
    }

    func testNotificationRailRetainsRoundedSilhouettesAcrossWidthsAndDrag() {
        for width in [CGFloat(250), 320, 352, 480] {
            for height in [CGFloat(64), 84, 112] {
                for count in [CGFloat(1), 2, 3] {
                    let gap = LiquidSwipeGeometry.spacing(width: width, height: height, count: count)
                    let rail = LiquidSwipeGeometry(width: width, height: height, count: count, gap: gap)
                    XCTAssertEqual(rail.cornerRadius, min(height * 0.35, rail.minimumVisibleCard * 0.5), accuracy: 0.001)
                    XCTAssertEqual(rail.buttonRadius, min(rail.cornerRadius, rail.buttonWidth * 0.5), accuracy: 0.001)
                    XCTAssertLessThanOrEqual(rail.cornerRadius * 2, rail.cardWidth(rail.fullReveal) + 0.001)
                    for fraction in [CGFloat(0.1), 0.25, 0.5, 0.9, 1] {
                        let pull = rail.fullReveal * fraction
                        for item in rail.actions(pull) {
                            XCTAssertEqual(item.rect.height, height)
                            XCTAssertLessThanOrEqual(rail.buttonRadius * 2, item.rect.width + 0.001)
                        }
                    }
                }
            }
        }
    }

    func testFirstDragAndImmediateReverseHaveNoLostDisplacement() {
        let rail = LiquidSwipeGeometry(width: 352, height: 64, count: 3, gap: 6)
        let first = rail.drag(from: 0, previousX: 0, currentX: -24)
        XCTAssertEqual(first, 24, accuracy: 0.001)
        let reverse = rail.drag(from: first, previousX: -24, currentX: -12)
        XCTAssertEqual(reverse, 12, accuracy: 0.001)
        XCTAssertEqual(rail.drag(from: reverse, previousX: -12, currentX: 0), 0, accuracy: 0.001)
    }

    func testRetouchStartsFromVisiblePositionAndReverses() {
        let opening = LiquidSwipeMotion(from: 0, to: 220, start: 1, duration: 0.3)
        let visible = opening.value(at: 1.12)
        XCTAssertGreaterThan(visible, 0)
        XCTAssertLessThan(visible, 220)
        let closing = LiquidSwipeMotion(from: visible, to: 0, start: 1.12, duration: 0.3)
        XCTAssertEqual(closing.value(at: 1.12), visible, accuracy: 0.001)
        XCTAssertEqual(closing.value(at: 1.42), 0, accuracy: 0.001)
    }

    func testSharedRendererFramesAccountForSafeAreaExactlyOnce() {
        let source = CGRect(x: 142, y: 144, width: 112, height: 112)
        let target = CGRect(x: 142, y: 66, width: 112, height: 112)
        let fullWindow = CGRect(x: 0, y: 0, width: 396, height: 852)
        let detailViewport = CGRect(x: 0, y: 62, width: 396, height: 756)
        XCTAssertEqual(MoriWaveGeometry.localFrame(source, in: fullWindow), source)
        XCTAssertEqual(MoriWaveGeometry.localFrame(target, in: fullWindow), target)
        let local = MoriWaveGeometry.localFrame(source, in: detailViewport)
        XCTAssertEqual(local.midY + detailViewport.minY, source.midY)
        XCTAssertEqual(local.midX + detailViewport.minX, source.midX)
    }

    func testWaveActuallyReachesEveryCornerAndReturnsToSource() {
        let frame = CGRect(x: 140, y: 145, width: 112, height: 112)
        let size = CGSize(width: 390, height: 844)
        let style = MoriWaveDesign.style
        let start = WaveFront(progress: 0, source: frame, size: size, style: style)
        let end = WaveFront(progress: 1, source: frame, size: size, style: style)
        XCTAssertFalse(start.launched)
        XCTAssertEqual(start.origin.x, frame.midX, accuracy: 0.001)
        XCTAssertEqual(start.origin.y, frame.midY, accuracy: 0.001)
        XCTAssertTrue(end.hasCleared)
        XCTAssertGreaterThan(end.radius, hypot(Double(size.width - frame.midX), Double(size.height - frame.midY)))
    }

    func testDelayedDrawableStillTraversesIntactFlightInBothDirections() {
        var expansion = MoriPresentedExpansion()
        var opening: [Float] = []
        for _ in 0..<12 { opening.append(expansion.advance(toward: 1)) }
        XCTAssertTrue(opening.contains { (Float(0.4)...Float(0.6)).contains($0) })
        XCTAssertEqual(opening.last ?? 0, 1, accuracy: 0.0001)
        var closing: [Float] = []
        for _ in 0..<12 { closing.append(expansion.advance(toward: 0)) }
        XCTAssertTrue(closing.contains { (Float(0.4)...Float(0.6)).contains($0) })
        XCTAssertEqual(closing.last ?? 1, 0, accuracy: 0.0001)
        XCTAssertEqual(expansion.advance(toward: 1, reducedMotion: true), 1)
    }

    func testIntactMoriFlightEndpointsAndRoundedThinkingTicks() {
        let source = CGPoint(x: 0, y: 0.2), target = CGPoint(x: 0, y: 0.65)
        let first = MoriPortalFlightReference.sample(progress: 0, source: source, target: target,
            sourceScale: 0.14, targetScale: 0.18, aspect: 0.46)
        let middle = MoriPortalFlightReference.sample(progress: 0.5, source: source, target: target,
            sourceScale: 0.14, targetScale: 0.18, aspect: 0.46)
        let last = MoriPortalFlightReference.sample(progress: 1, source: source, target: target,
            sourceScale: 0.14, targetScale: 0.18, aspect: 0.46)
        XCTAssertEqual(first.center.x, source.x, accuracy: 0.0001)
        XCTAssertEqual(first.center.y, source.y, accuracy: 0.0001)
        XCTAssertEqual(last.center.x, target.x, accuracy: 0.0001)
        XCTAssertEqual(last.center.y, target.y, accuracy: 0.0001)
        XCTAssertGreaterThan(middle.scale, 0.16)
        XCTAssertNotEqual(middle.center.x, 0)
        let leaders = MoriThinkingRingReference.leaderIndices(bodyCount: MoriParticleDesign.bodyCount)
        XCTAssertEqual(leaders.count, 44)
        XCTAssertEqual(Set(leaders.map { $0 % MoriParticleDesign.thoughtTickCount }), Set(0..<44))
        XCTAssertTrue(leaders.allSatisfy { $0 < MoriParticleDesign.bodyCount })
        for slot in 0..<44 {
            let tick = MoriThinkingRingReference.sample(slot: slot, elapsed: 3, reducedMotion: false)
            XCTAssertGreaterThan(tick.alpha, 0.79)
            XCTAssertLessThan(tick.length * 2 * 0.26, 2 * tick.radius * sin(Double.pi / 44))
        }
    }

    func testMoriPackedParticleSitesCoverTheOrbWithoutCore() {
        // Check actual deterministic production shell sites and packed point
        // footprint. This is coverage evidence, not a GPU frame approval.
        // Model a 112pt @3x native drawable, not a tiny 128px preview.
        // Require coverage by the inner opaque 70% of actual sprites.
        let side = 336
        var covered = Array(repeating: false, count: side * side)
        XCTAssertGreaterThanOrEqual(MoriParticleDesign.bodyCount, 32_000)
        for index in 0..<MoriParticleDesign.bodyCount {
            let point = MoriParticleDesign.bodyPoint(at: index)
            let scale: Float = 3.88 / (3.4 - point.z)
            let px = point.x * scale
            let py = point.y * scale
            let radius = MoriParticleDesign.packedBodyRadius(at: point) * 0.70
            let x0 = max(0, Int(floor((px - radius + 1) * Float(side) / 2)))
            let x1 = min(side - 1, Int(floor((px + radius + 1) * Float(side) / 2)))
            let y0 = max(0, Int(floor((py - radius + 1) * Float(side) / 2)))
            let y1 = min(side - 1, Int(floor((py + radius + 1) * Float(side) / 2)))
            guard x0 <= x1, y0 <= y1 else { continue }
            for y in y0...y1 {
                for x in x0...x1 {
                    let cx = (Float(x) + 0.5) * 2 / Float(side) - 1
                    let cy = (Float(y) + 0.5) * 2 / Float(side) - 1
                    if hypot(cx - px, cy - py) <= radius {
                        covered[y * side + x] = true
                    }
                }
            }
        }
        var total = 0
        var filled = 0
        for y in 0..<side {
            for x in 0..<side {
                let cx = (Float(x) + 0.5) * 2 / Float(side) - 1
                let cy = (Float(y) + 0.5) * 2 / Float(side) - 1
                if hypot(cx, cy) <= 0.80 {
                    total += 1
                    if covered[y * side + x] { filled += 1 }
                }
            }
        }
        XCTAssertEqual(filled, total, "No visible interior pinholes at native render density.")
    }

    func testMagneticReleaseBeginsPackedAndRecapturesEverySite() {
        var release = MoriMagneticRelease()
        XCTAssertEqual(release.value(at: 0), 0)
        release.trigger(at: 1)
        XCTAssertEqual(release.value(at: 1), 0)
        XCTAssertEqual(release.value(at: 1.20), 1)
        XCTAssertGreaterThan(release.value(at: 1.45), 0)
        XCTAssertLessThan(release.value(at: 1.45), 1)
        XCTAssertEqual(release.value(at: 1.73), 0)
        release.trigger(at: 2)
        let visible = release.value(at: 2.10)
        release.trigger(at: 2.10)
        XCTAssertEqual(release.value(at: 2.10), visible, accuracy: 0.001)
        XCTAssertEqual(release.value(at: 3), 0)
    }

    func testMoriEyesAreDenseDeterministicOvalParticleSites() {
        for (center, _) in MoriParticleDesign.eyeCenters {
            var count = 0
            for row in -MoriParticleDesign.eyeRows...MoriParticleDesign.eyeRows {
                for col in -MoriParticleDesign.eyeColumns...MoriParticleDesign.eyeColumns {
                    if let p = MoriParticleDesign.eyePoint(column: col, row: row, center: center) {
                        XCTAssertGreaterThan(p.z, 0)
                        count += 1
                    }
                }
            }
            XCTAssertGreaterThan(count, 900)
            XCTAssertNil(MoriParticleDesign.eyePoint(column: MoriParticleDesign.eyeColumns,
                                                     row: MoriParticleDesign.eyeRows, center: center))
            let left = MoriParticleDesign.eyePoint(column: -MoriParticleDesign.eyeColumns, row: 0, center: center)!
            let right = MoriParticleDesign.eyePoint(column: MoriParticleDesign.eyeColumns, row: 0, center: center)!
            let bottom = MoriParticleDesign.eyePoint(column: 0, row: -MoriParticleDesign.eyeRows, center: center)!
            let top = MoriParticleDesign.eyePoint(column: 0, row: MoriParticleDesign.eyeRows, center: center)!
            XCTAssertEqual((left.x + right.x) / 2, center, accuracy: 0.0001)
            XCTAssertEqual((bottom.y + top.y) / 2, 0.17, accuracy: 0.0001)
            XCTAssertEqual((top.y - bottom.y) / (right.x - left.x), 1.625, accuracy: 0.01)
        }
    }

    func testAssistantMarkdownPreservesChineseAndReadableBullets() {
        let source = "**任务一：精听**\n- 时长：90 分钟\n- 备注：反复听"
        let rendered = String(MoriMarkdownDisplay.formatted(source).characters)
        XCTAssertEqual(rendered, "任务一：精听\n• 时长：90 分钟\n• 备注：反复听")
    }

    func testReadingComposerCollapsesAndRestoresWithDirectionalHysteresis() {
        var motion = MoriReadingMotion()
        XCTAssertNil(motion.observe(22))
        XCTAssertNil(motion.observe(-5))
        XCTAssertNil(motion.observe(32))
        XCTAssertEqual(motion.observe(12), true)
        motion.setHidden(true)
        XCTAssertTrue(motion.isHidden)
        XCTAssertNil(motion.observe(-12))
        XCTAssertNil(motion.observe(-12))
        XCTAssertEqual(motion.observe(-8), false)
        motion.setHidden(false)
        XCTAssertFalse(motion.isHidden)
    }

    func testReadingComposerDoesNotCarryScrollAcrossGesturesOrReentry() {
        var motion = MoriReadingMotion()
        XCTAssertNil(motion.observe(40))
        motion.endScroll()
        XCTAssertNil(motion.observe(8))
        motion.setHidden(true)
        XCTAssertNil(motion.observe(-20))
        motion.reset()
        XCTAssertFalse(motion.isHidden)
        XCTAssertNil(motion.observe(8))
    }

    func testTaskIntentOnlyOpensEditorForExplicitRequest() {
        XCTAssertTrue(MoriTaskIntent.requestsTaskEditor("你帮我设置任务"))
        XCTAssertTrue(MoriTaskIntent.requestsTaskEditor("Create a task"))
        XCTAssertFalse(MoriTaskIntent.requestsTaskEditor("你是什么模型"))
        XCTAssertFalse(MoriTaskIntent.requestsTaskEditor("任务怎么样"))
    }
}
