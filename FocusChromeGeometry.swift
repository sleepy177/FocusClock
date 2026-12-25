import Foundation
import CoreGraphics

/// One logical content grid. It is a spacing policy, not a guessed hardware
/// corner radius. The native container resolves physical corner geometry.
struct FocusVisualGrid: Equatable {
    let horizontalMargin: CGFloat
    let contentMaxWidth: CGFloat

    static func resolve(width: CGFloat, regular: Bool) -> Self {
        if regular && width >= 768 { return Self(horizontalMargin: 28, contentMaxWidth: 640) }
        if width >= 540 { return Self(horizontalMargin: 22, contentMaxWidth: 560) }
        return Self(horizontalMargin: 20, contentMaxWidth: 520)
    }

    func visibleWidth(in viewport: CGFloat) -> CGFloat {
        max(0, min(max(0, viewport), contentMaxWidth) - 2 * horizontalMargin)
    }
}

/// The real travelling composer stays inside the measured viewport. Scaling
/// is uniform, so the actual native controls do not stretch or get covered;
/// native glass continues the final change to the 12 x 48 vertical shape.
struct MoriComposerDragPose: Equatable {
    let offset: CGSize
    let scale: CGFloat
    static let rest = Self(offset: CGSize(width: 0, height: 0), scale: 1)

    static func == (lhs: Self, rhs: Self) -> Bool {
        lhs.offset.width == rhs.offset.width && lhs.offset.height == rhs.offset.height && lhs.scale == rhs.scale
    }

    static func resolve(translation: CGSize, clamped: CGSize, viewportWidth: CGFloat,
                        contentWidth: CGFloat, travelLimit: CGFloat) -> Self {
        guard viewportWidth.isFinite, viewportWidth > 0, contentWidth.isFinite,
              contentWidth > 0, travelLimit > 0,
              translation.width.isFinite, clamped.width.isFinite, clamped.height.isFinite else { return .rest }
        let width = min(contentWidth, viewportWidth)
        let threshold = max(62, viewportWidth * 0.20)
        let freeTravel = max(0, (viewportWidth - width) / 2 - 3)
        let onset = min(freeTravel, min(travelLimit * 0.35, threshold * 0.35))
        let t = min(1, max(0, (abs(translation.width) - onset) / max(1, travelLimit - onset)))
        let eased = t * t * (3 - 2 * t)
        let scale = 1 - 0.58 * eased
        let bound = max(0, (viewportWidth - width * scale) / 2 - 3)
        return Self(offset: CGSize(width: min(bound, max(-bound, clamped.width)), height: clamped.height),
                    scale: scale)
    }
}

/// Slowly changing, broad illumination — no short perimeter traces, chasing
/// light points or angular reset. Angle and luminance are periodic and smooth.
struct MoriAmbientFieldProfile: Equatable {
    let angleDegrees: Double
    let strength: Double
    static func sample(elapsed: Double, docked: Bool, reduceMotion: Bool) -> Self {
        let period = docked ? 9.2 : 10.8
        let phase = reduceMotion || !elapsed.isFinite ? 0.0 : elapsed.truncatingRemainder(dividingBy: period) / period
        let a = phase * 2 * Double.pi
        // The color field moves through a broad, gentle arc and breathes;
        // no luminous tip travels around the perimeter.
        let angle = (docked ? -105.0 : -120.0) + 43.0 * sin(a) + 9.0 * sin(2 * a)
        let level = reduceMotion ? 0.64 : 0.66 + 0.15 * sin(a - 0.5) + 0.05 * cos(2 * a)
        return Self(angleDegrees: angle, strength: min(0.88, max(0.44, level)))
    }
}

/// Main pages change immediately. Mount only visited pages and keep their
/// identity and state; selection ownership is singular and deterministic.
struct FocusDirectDockState<Tab: Hashable> {
    private(set) var active: Tab
    private(set) var mounted: Set<Tab>

    init(initial: Tab) {
        active = initial
        mounted = [initial]
    }

    @discardableResult
    mutating func select(_ tab: Tab) -> Bool {
        guard tab != active else { return false }
        mounted.insert(tab)
        active = tab
        return true
    }
    func owns(_ tab: Tab) -> Bool { active == tab }
    func hasMounted(_ tab: Tab) -> Bool { mounted.contains(tab) }
}

/// Numeric reference of the authored Metal whole-orb navigation path. No
/// particle positions are generated here; the GPU uses the same constants.
struct MoriPortalFlightReference {
    let center: CGPoint
    let scale: CGFloat
    let roll: CGFloat

    static func sample(progress: CGFloat, source: CGPoint, target: CGPoint,
                       sourceScale: CGFloat, targetScale: CGFloat, aspect: CGFloat) -> Self {
        let p = min(1, max(0, progress))
        let flight: CGFloat = p <= 0 || p >= 1 ? 0 : sin(p * .pi)
        let side: CGFloat = source.x + target.x <= 0 ? 1 : -1
        let horizontal = max(0.2, aspect)
        let scale = (sourceScale + (targetScale - sourceScale) * p) * (1 + 0.32 * flight)
        let straight = CGPoint(x: source.x + (target.x - source.x) * p,
                               y: source.y + (target.y - source.y) * p)
        let swept = CGPoint(x: straight.x + side * 0.13 / max(0.65, horizontal) * flight,
                            y: straight.y + 0.10 * flight)
        let xBound = max(0.06, 1 - scale * 1.08 / horizontal - 0.025)
        let yBound = max(0.06, 1 - scale * 1.08 - 0.025)
        let center = CGPoint(x: swept.x + (min(xBound, max(-xBound, swept.x)) - swept.x) * flight,
                             y: swept.y + (min(yBound, max(-yBound, swept.y)) - swept.y) * flight)
        return Self(center: center, scale: scale, roll: side * flight * (0.16 - 0.24 * p))
    }
}

/// Source-only oracle for the independently authored short-radial-tick
/// thinking form. Each radial slot has one existing body representative;
/// eyes are outside this index selection and remain a separate face.
enum MoriThinkingRingReference {
    static let count = 44
    static let stride = 809
    static let offset = 317
    static func leaderIndices(bodyCount: Int) -> [Int] {
        (0..<bodyCount).filter { $0 < count * stride && $0 % stride == offset }
    }

    static func sample(slot: Int, elapsed: Double, reducedMotion: Bool) -> (radius: Double, length: Double, alpha: Double) {
        let clock = reducedMotion ? 0 : elapsed
        let theta = Double(slot) * 2 * .pi / Double(count)
        let breath = 0.5 + 0.5 * sin(theta * 2 - clock * 0.75)
        let whole = 0.5 + 0.5 * sin(clock * 1.1)
        return (0.66 + 0.028 * whole + 0.012 * sin(theta * 3 + clock * 0.65),
                0.060 + 0.014 * breath, 0.80 + 0.10 * breath)
    }
}
