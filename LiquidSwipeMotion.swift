import Foundation
import CoreGraphics

/// A monotonic, bounded settle curve. A new touch samples the displayed position,
/// not the old animation target, so dragging right during a left settle is continuous.
struct LiquidSwipeMotion {
    let from: CGFloat
    let to: CGFloat
    let start: TimeInterval
    let duration: TimeInterval
    func value(at time: TimeInterval) -> CGFloat {
        let t = min(1, max(0, (time - start) / max(0.001, duration)))
        let progress = CGFloat(1 - pow(1 - t, 3))
        return from + (to - from) * progress
    }
}

struct LiquidSwipeGeometry {
    let width: CGFloat
    let height: CGFloat
    let count: CGFloat
    let gap: CGFloat
    var actionSize: CGFloat { max(1, height) }
    var fullReveal: CGFloat {
        // Each action is square at rest. Narrow windows still keep the row
        // within its own bounds; the content retains at least 72 points.
        min(max(0, width - 72), count * (actionSize + gap))
    }
    func fraction(_ pull: CGFloat) -> CGFloat { min(1, max(0, pull / max(1, fullReveal))) }
    // The visible width is a viewport for a constant-size card, not a
    // proposal to reflow its contents. Its leading edge travels by this amount.
    func cardTranslation(_ pull: CGFloat) -> CGFloat { -fullReveal * fraction(pull) }
    func cardWidth(_ pull: CGFloat) -> CGFloat { max(1, width + cardTranslation(pull)) }
    func actionWidth(_ pull: CGFloat) -> CGFloat {
        max(0, fullReveal / max(1, count) - gap) * fraction(pull)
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
