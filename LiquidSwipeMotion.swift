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
        return min(upperBound, max(min(0, from), to + displacement))
    }
}


/// Shared with the user's proven start/pause/end timer capsule fusion.
/// Equal settled spacing lets native Liquid Glass separate when parked and
/// physically join again as the actual silhouettes approach each other.
enum FocusLiquidGlassFusion {
    static let spacing: CGFloat = 14
}

/// Scalar layout in points. The notification stays at its original width.
/// Distances are measured leftwards from the fixed trailing margin.
struct NotificationTravel {
    let width: CGFloat
    let height: CGFloat
    let count: Int

    var corner: CGFloat { min(26, height * 0.35) }
    var gap: CGFloat {
        // Preserve the proven 14-point spacing on ordinary widths; narrow
        // split views reserve at least 44 points for a parked action when
        // room permits rather than squashing an icon into a sliver.
        let available = (width - min(100, width * 0.27)) / CGFloat(max(1, count))
        return min(FocusLiquidGlassFusion.spacing, max(6, available - 44))
    }
    var step: CGFloat {
        // Reserve a tappable piece of the original card in the resting state.
        let available = (width - min(100, width * 0.27)) / CGFloat(count)
        return min(available, min(108, max(82, height * 1.28 + gap)))
    }
    var open: CGFloat { step * CGFloat(count) }
    var merged: CGFloat { open + min(60, (width - open) * 0.60) }
    var confirm: CGFloat { max(merged, width * 0.78) }
    var limit: CGFloat { width + gap }
    var threshold: CGFloat { max(merged, width * 0.72) }

    func drag(_ distance: CGFloat) -> CGFloat {
        if distance >= 0 { return min(distance, limit) }
        let range = max(1, width * 0.35)
        return -range * (1 - 1 / (1 - distance / range))
    }

    struct Slot {
        let trailing: CGFloat
        let width: CGFloat
        let visibility: Double
        let symbol: Double
    }

    func slot(_ index: Int, at distance: CGFloat) -> Slot {
        func ease(_ x: CGFloat) -> CGFloat {
            let t = min(1, max(0, x))
            return t * t * (3 - 2 * t)
        }
        let d = min(limit, max(0, distance))
        // In the recording the trailing control appears first. Once all
        // controls are visible, their space transfers to the trailing one.
        let fold = ease((d - open) / max(1, merged - open))
        let base = max(0, min(step, d - CGFloat(index) * step))
        let retained = (1 - fold) * step
        let first = min(step, d) + max(0, d - open) + fold * (open - step)
        let portion = index == 0 ? first : min(base, retained)
        let trailing = index == 0 ? 0 : first + CGFloat(index - 1) * retained
        let fraction = portion / max(1, step)
        // The small overlap connects the two native glass surfaces at the
        // neck. Never draw a very thin rectangle or scale a symbol.
        let separation = gap * (2 * ease((fraction - 0.42) / 0.56) - 1)
        let span = max(min(step - gap, height * 0.84), portion - separation)
        return Slot(trailing: trailing, width: min(width, span),
                    visibility: Double(ease((fraction - 0.18) / 0.47)),
                    symbol: Double(ease((fraction - 0.39) / 0.30)))
    }
}
struct LiquidSwipeGeometry {
    let width: CGFloat
    let height: CGFloat
    let count: CGFloat
    let gap: CGFloat

    /// Keep a visible trailing portion of the notification when parked.
    var minimumVisibleCard: CGFloat { min(max(0, width), max(72, min(128, width * 0.38))) }
    var fullReveal: CGFloat {
        // While Clear absorbs the other actions, one full-size button still
        // has to fit under the travelling card, even on a narrow split view.
        let limit = count > 1 ? width * count / (count + 1.36) : width
        return min(max(0, width - minimumVisibleCard), max(0, count) * (max(1, height) + gap), limit)
    }
    var step: CGFloat { fullReveal / max(1, count) }
    var buttonWidth: CGFloat { max(0, step - gap) }
    var cornerRadius: CGFloat { min(height * 0.35, minimumVisibleCard * 0.5) }
    var buttonRadius: CGFloat { min(cornerRadius, buttonWidth * 0.5) }
    var maximumPull: CGFloat { max(0, width + gap) }
    var confirmationPull: CGFloat {
        min(maximumPull, max(fullReveal + mergeDistance, width * 0.69))
    }
    private var mergeDistance: CGFloat {
        let room = count > 1 ? width - fullReveal - step : (maximumPull - fullReveal) * 0.54
        return max(1, min(step * 0.66, room))
    }

    static func spacing(width: CGFloat, height: CGFloat, count: CGFloat) -> CGFloat {
        let available = width - min(128, max(72, width * 0.38))
        return max(0, min(10, height * 0.115, available / max(1, count) - 44))
    }

    func cardTranslation(_ pull: CGFloat) -> CGFloat { -min(maximumPull, max(0, pull)) }
    func cardWidth(_ pull: CGFloat) -> CGFloat { max(0, width + cardTranslation(pull)) }

    /// Keep the distance incremental so the first reversed point always counts.
    func drag(from visible: CGFloat, previousX: CGFloat, currentX: CGFloat) -> CGFloat {
        min(maximumPull, max(0, visible + previousX - currentX))
    }

    // Swipes only choose between two non-destructive resting positions.
    func restingPull(_ pull: CGFloat, origin: CGFloat, projected: CGFloat) -> CGFloat {
        let threshold = fullReveal * (origin > fullReveal * 0.5 ? 0.43 : 0.48)
        guard pull > 0, projected > threshold,
              origin > 0 || pull > min(20, fullReveal * 0.22) else { return 0 }
        return fullReveal
    }

    private func smooth(_ value: CGFloat) -> CGFloat {
        let x = min(1, max(0, value))
        return x * x * (3 - 2 * x)
    }

    struct Item {
        /// Index zero is always delete. All frames are in stationary row coordinates.
        let index: Int
        let rect: CGRect
        let exposure: CGFloat
        let neck: CGFloat
        let glyphOpacity: Double
    }

    /// In the reference, stationary actions emerge from underneath the passing
    /// card, one at a time. A deeper pull then expands Clear from the right
    /// edge, using exactly the same geometry when scrubbing backwards.
    func actions(_ pull: CGFloat) -> [Item] {
        let distance = -cardTranslation(pull)
        guard distance > 0, buttonWidth > 0, count >= 1 else { return [] }
        let extra = max(0, distance - fullReveal)
        let absorbed = smooth(extra / mergeDistance) * (fullReveal - step)
        var right = width
        var result: [Item] = []
        for index in 0..<Int(count) {
            let w = buttonWidth + (index == 0 ? extra + absorbed : 0)
            let exposed = right - (width - distance)
            guard exposed > 0.001 else { break }
            // Snap only subpixel subtraction noise at a fully parked slot.
            let t: CGFloat = exposed + 1e-8 >= w + gap ? 1 : exposed / (w + gap)
            let rect = CGRect(x: right - w, y: 0, width: w, height: height)
            // Stretch briefly at the shoulder, then leave a true air gap.
            let neck = smooth((t - 0.46) / 0.23) * smooth((1 - t) / 0.23)
            let ink = smooth((exposed - w / 2 - 7) / min(14, w * 0.28))
            result.append(Item(index: index, rect: rect, exposure: t,
                               neck: neck, glyphOpacity: Double(ink)))
            right = rect.minX - gap
        }
        return result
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
