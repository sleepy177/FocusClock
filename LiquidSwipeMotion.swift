import Foundation
import CoreGraphics

/// Critically damped, velocity-continuous settle. The rail has physical
/// bounds, so a hard edge can absorb an outward flick without overshooting.
/// A new touch still samples the visible position, never the old target.
struct LiquidSwipeMotion {
    let from: CGFloat
    let to: CGFloat
    let start: TimeInterval
    let duration: TimeInterval
    let initialVelocity: CGFloat
    let upperBound: CGFloat

    init(from: CGFloat, to: CGFloat, start: TimeInterval, duration: TimeInterval,
         initialVelocity: CGFloat = 0, upperBound: CGFloat? = nil) {
        self.from = from
        self.to = to
        self.start = start
        self.duration = duration
        self.upperBound = max(from, max(to, upperBound ?? 0))
        self.initialVelocity = initialVelocity.isFinite ? min(2500, max(-2500, initialVelocity)) : 0
    }

    func value(at time: TimeInterval) -> CGFloat {
        let elapsed = max(0, time - start)
        // At an analytically completed endpoint, subtraction of two absolute
        // timestamps may round a fraction below duration (e.g. 1.42 - 1.12).
        // Snap only within nanosecond rounding tolerance, not a visible frame.
        guard elapsed + 1e-9 < duration else { return to }
        let t = CGFloat(elapsed)
        let omega = CGFloat(11 / max(0.001, duration))
        let offset = from - to
        // Exact solution for x'' + 2ωx' + ω²x = 0.
        // Its derivative at t=0 is the actual release velocity.
        let displacement = (offset + (initialVelocity + omega * offset) * t) * exp(-omega * t)
        return min(upperBound, max(0, to + displacement))
    }
}

struct LiquidSwipeGeometry {
    let width: CGFloat
    let height: CGFloat
    let count: CGFloat
    let gap: CGFloat
    var actionSize: CGFloat { max(1, height) }
    var minimumVisibleCard: CGFloat {
        // Three actions stay as tall as the original row, but may be
        // narrower on phone layouts. Reserve useful leading title space
        // instead of reducing every tall task to a 72-point sliver.
        min(max(0, width), max(72, min(128, width * 0.38)))
    }
    var fullReveal: CGFloat {
        min(max(0, width - minimumVisibleCard), max(0, count) * (actionSize + gap))
    }
    func fraction(_ pull: CGFloat) -> CGFloat { min(1, max(0, pull / max(1, fullReveal))) }
    // The visible width is a viewport for a constant-size card, not a
    // proposal to reflow its contents. This measures the trailing-edge displacement.
    func cardTranslation(_ pull: CGFloat) -> CGFloat { -fullReveal * fraction(pull) }
    func cardWidth(_ pull: CGFloat) -> CGFloat { max(1, width + cardTranslation(pull)) }
    var buttonWidth: CGFloat { max(0, fullReveal / max(1, count) - gap) }
    func actionWidth(_ pull: CGFloat) -> CGFloat { buttonWidth * fraction(pull) }
    func actionHeight(_ pull: CGFloat) -> CGFloat { actionSize * fraction(pull) }

    // The reference has ~1/10 row spacing, and the same curvature on both sides.
    static func spacing(width: CGFloat, height: CGFloat, count: CGFloat) -> CGFloat {
        let available = width - min(128, max(72, width * 0.38))
        return max(0, min(10, height * 0.10, available / max(1, count) - 44))
    }
    // Notification-style controls keep a continuous, generously rounded
    // silhouette even on a narrow phone. Clamp by the remaining card and
    // action widths so neither shape degenerates into a clipped rectangle.
    var cornerRadius: CGFloat { min(actionSize * 0.44, minimumVisibleCard * 0.5) }
    var buttonRadius: CGFloat { min(cornerRadius, buttonWidth * 0.5) }

    // Work incrementally so reversing immediately after overdrag has no dead zone.
    func drag(from visible: CGFloat, previousX: CGFloat, currentX: CGFloat) -> CGFloat {
        min(fullReveal, max(0, visible + previousX - currentX))
    }
    // Keep a visible neck attached during most of the finger travel,
    // then let each lobe separate only as the rail reaches its resting gap.
    // The same geometry is sampled on either drag direction.
    func bridgeStrength(_ pull: CGFloat) -> CGFloat {
        let t = fraction(pull)
        guard t > 0, t < 1 else { return 0 }
        func smooth(_ value: CGFloat) -> CGFloat {
            let x = min(1, max(0, value))
            return x * x * (3 - 2 * x)
        }
        return smooth(t / 0.20) * smooth((1 - t) / 0.36)
    }
    func bridgeOverlap(_ pull: CGFloat) -> CGFloat {
        let w = actionWidth(pull)
        let h = actionHeight(pull)
        // Extend under the actual curved silhouette; a fixed 6pt
        // overlap often stopped short of a large continuous corner.
        return min(w * 0.42, max(6, h * 0.32))
    }
}

enum MoriTaskIntent {
    static func requestsTaskEditor(_ text: String) -> Bool {
        let value = text.lowercased()
        return (value.contains("任务") && ["创建", "新建", "设置", "添加", "安排"].contains(where: value.contains))
            || ["create a task", "add a task", "set a task", "schedule a task"].contains(where: value.contains)
    }
}


// Signed, accumulated user scroll motion with hysteresis. Small jitter,
// overscroll and a reversal cannot toggle the composer back and forth.
struct MoriReadingMotion {
    private(set) var isHidden = false
    private var accumulated: CGFloat = 0

    mutating func observe(_ delta: CGFloat) -> Bool? {
        guard delta.isFinite, abs(delta) >= 0.5 else { return nil }
        if (accumulated > 0 && delta < 0) || (accumulated < 0 && delta > 0) {
            accumulated = 0
        }
        accumulated += delta
        if !isHidden && accumulated >= 44 {
            accumulated = 0
            return true
        }
        if isHidden && accumulated <= -32 {
            accumulated = 0
            return false
        }
        return nil
    }

    mutating func setHidden(_ hidden: Bool) {
        isHidden = hidden
        accumulated = 0
    }

    mutating func endScroll() { accumulated = 0 }
    mutating func reset() { setHidden(false) }
}
