import Foundation
import CoreGraphics

/// Bounds for the forward image of the live tile through moriCardSuction.
/// Project the card onto the two screen axes in the current moving frame.
/// The spin preserves radius. On [-R, R] the cubic-looking hook u*abs(u)
/// differs from k*R*u by at most (1-k)*R*R, k = 2*(sqrt(2)-1).
enum MoriTidalBounds {
    static func padding(size: CGSize, inward: CGPoint, progress: Double, delay: Double) -> CGSize {
        let a = Double(size.width) * 0.5, b = Double(size.height) * 0.5
        guard a > 0, b > 0, progress > 0, progress < 1 else { return .zero }
        let span = max(1, hypot(a, b))
        let p = progress, pulse = sin(Double.pi * p)
        let cutoff = max(0.018, pow(1 - p, 1.35))
        let stretch = cutoff * (1 + 2.30 * pulse)
        let squeeze = cutoff * (1 - 0.62 * pulse)
        let hook = 0.42 * pulse / span
        let spin = 0.64 * pulse + delay * 0.75 * p
        let fringe = 2 + 1.071 * min(4.8, (2.4 + 3.2 * p) * pulse)
        let radius = span + fringe
        let nx = Double(inward.x) + 0.00001, ny = Double(inward.y)
        let scale = max(1e-9, hypot(nx, ny))
        let ix = nx / scale, iy = ny / scale
        let k = 2 * (sqrt(2.0) - 1)
        var width = 8.0, height = 8.0
        // Two radial intervals tighten the bound on rotation without
        // sampling pixels or feeding an animated frame back into layout.
        for shell in 0..<2 {
            let r = radius * Double(shell + 1) * 0.5
            let low = spin * max(0, 1 - r / (2 * span))
            let high = spin * max(0, 1 - radius * Double(shell) / (4 * span))
            let mid = (low + high) * 0.5
            let jx = ix * cos(mid) - iy * sin(mid)
            let jy = ix * sin(mid) + iy * cos(mid)
            func reach(_ axis: Double, _ tangent: Double) -> Double {
                let u = axis * stretch + tangent * hook * k * r
                let v = tangent * squeeze
                let length = hypot(u, v)
                let support = a * abs(u * jx - v * jy) + b * abs(u * jy + v * jx)
                let spread = (fringe + r * (high - low) * 0.5) * length
                let error = abs(tangent) * hook * (1 - k) * r * r
                return min(r * length, support + spread) + error
            }
            width = max(width, reach(ix, -iy) - a + 1)
            height = max(height, reach(iy, ix) - b + 1)
        }
        return CGSize(width: ceil(width / 8) * 8, height: ceil(height / 8) * 8)
    }
}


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

/// Equal chart cells share the same bottom baseline. Size arithmetic is
/// platform-independent; actual intrinsic text measurement belongs to SwiftUI.
struct FocusHourlyChartGeometry: Equatable {
    static let spacing: CGFloat = 5
    static let inset: CGFloat = 2
    let width: CGFloat
    let columnWidth: CGFloat

    func centerX(for index: Int) -> CGFloat {
        Self.inset + columnWidth * 0.5 + CGFloat(index) * (columnWidth + Self.spacing)
    }
}

/// Measured compact layouts: do not manufacture a minimum dial or hide
/// native controls when the actual parent is smaller than normal.
enum FocusCompactGeometry {
    static func dialDiameter(width: CGFloat, height: CGFloat, preferredMin: CGFloat, preferredMax: CGFloat) -> CGFloat {
        guard width.isFinite, height.isFinite, preferredMin.isFinite, preferredMax.isFinite else { return 0 }
        let candidate: CGFloat = min(width * CGFloat(0.74), height - CGFloat(12))
        let preferred: CGFloat = max(0, max(candidate, preferredMin))
        let physicalLimit: CGFloat = min(width, height)
        return max(0, min(physicalLimit, min(preferredMax, preferred)))
    }

    static func composerStacks(visibleWidth: CGFloat, keyboardFocused: Bool) -> Bool {
        // Editor + send (and actual independent dismiss action) remain 44pt.
        let actions: CGFloat = keyboardFocused ? 2 : 1
        return visibleWidth < 30 + 44 + actions * (44 + 10)
    }

    static func compactControls(width: CGFloat, accessibilityText: Bool, minimum: CGFloat) -> Bool {
        accessibilityText || !width.isFinite || width < minimum
    }

    static func photoColumns(available: CGFloat, accessibilityText: Bool) -> Int {
        guard available.isFinite, available > 0 else { return 1 }
        // Two disjoint 44pt zones share each real tile. Keep the same
        // thumbnail and xmark style; reduce columns only when they cannot
        // fit, instead of letting the delete target take the next tile.
        let maximum: CGFloat = accessibilityText ? 3 : 4
        let fit: CGFloat = (available + CGFloat(10)) / CGFloat(98)
        return Int(max(1, min(maximum, fit)).rounded(.down))
    }

    static func photoCellWidth(available: CGFloat, columns: Int) -> CGFloat {
        let count = max(1, columns)
        return max(0, (available - CGFloat(count - 1) * CGFloat(10)) / CGFloat(count))
    }

    /// A chart column is sized from the actual intrinsic localized text, not
    /// simply the phone's size class. Keep the established 5pt spacing and
    /// 2pt edge insets. Accessible layouts still reserve their old roomy
    /// minimum; otherwise, a short label uses only the width it needs.
    static func hourlyChartGeometry(available: CGFloat, measuredWidths: [CGFloat],
                                    labelSize: CGFloat, compact: Bool) -> FocusHourlyChartGeometry {
        let viewport = available.isFinite ? max(0, available) : 0
        guard !measuredWidths.isEmpty else { return .init(width: viewport, columnWidth: 0) }
        let measured = measuredWidths.filter { $0.isFinite && $0 >= 0 }.max() ?? 0
        let accessibleFloor = compact ? max(32, (labelSize.isFinite ? max(0, labelSize) : 0) * 3.3) : 16
        let minimumCell = max(accessibleFloor, measured + 2)
        let count = CGFloat(measuredWidths.count)
        let gutters = (count - 1) * FocusHourlyChartGeometry.spacing + 2 * FocusHourlyChartGeometry.inset
        let width = max(viewport, count * minimumCell + gutters)
        return .init(width: width, columnWidth: (width - gutters) / count)
    }

    static func adjustedWheelValue(_ current: Int, step: Int, range: ClosedRange<Int>) -> Int {
        let (candidate, overflow) = current.addingReportingOverflow(step)
        return overflow ? (step > 0 ? range.upperBound : range.lowerBound)
            : min(range.upperBound, max(range.lowerBound, candidate))
    }

    static func healthColumns(visibleWidth: CGFloat, accessibilityText: Bool) -> Int {
        // Two cards, each at least 114pt wide including its inner margins.
        accessibilityText || visibleWidth < 240 ? 1 : 2
    }

    static func calendarWidth(available: CGFloat, accessibilityText: Bool) -> CGFloat {
        let cell: CGFloat = accessibilityText ? 60 : 44
        return max(available, CGFloat(7) * cell)
    }

    static func calendarGap(available: CGFloat, accessibilityText: Bool) -> CGFloat {
        let cell: CGFloat = accessibilityText ? 60 : 44
        let width = calendarWidth(available: available, accessibilityText: accessibilityText)
        let remainder: CGFloat = width - CGFloat(7) * cell
        return min(3, max(0, remainder / CGFloat(6)))
    }
}

/// Programmatic scroll/layout never owns the chosen duration. Only a real
/// user drag/scroll grants permission to derive a new selection from offset.
struct FocusWheelInteractionGate: Equatable {
    private(set) var allowsGeometry = false
    private(set) var requestedAlignment: Int?
    mutating func align(to value: Int) {
        requestedAlignment = value
        allowsGeometry = false
    }
    mutating func beginUserScroll() {
        requestedAlignment = nil
        allowsGeometry = true
    }
    func ownsAlignment(_ value: Int) -> Bool {
        !allowsGeometry && requestedAlignment == value
    }
}

/// Preserve ordinary 60/30 Hz cadence. Reduced Motion is event-driven,
/// and an inactive preserved page never requests a GPU frame.
struct MoriRenderCadence: Equatable {
    let paused: Bool
    let eventDriven: Bool
    let framesPerSecond: Int

    static func resolve(active: Bool, reducedMotion: Bool, fullScreen: Bool,
                        focusActive: Bool, reducedCadence: Bool) -> Self {
        let fps = fullScreen && !reducedMotion ? 60 : ((focusActive || reducedCadence || reducedMotion) ? 30 : 60)
        return Self(paused: !active || reducedMotion, eventDriven: active && reducedMotion, framesPerSecond: fps)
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
        let breath = 0.5 + 0.32 * sin(theta * 2 - clock * 1.68)
            + 0.18 * sin(theta * 3 + clock * 1.12)
        let whole = 0.5 + 0.5 * sin(clock * 1.1)
        return (0.66 + 0.028 * whole + 0.012 * sin(theta * 3 + clock * 0.65),
                0.060 + 0.014 * breath, 0.80 + 0.10 * breath)
    }
}


/// Coalesce only an ordinary idle wheel draft. The app retains immediate
/// local digits; this ticket never establishes a shared active timer owner.
/// The actual caller must still validate and commit the widget snapshot.
struct FocusIdleWheelPublicationGate: Equatable {
    struct Ticket: Equatable {
        let sequence: UInt64
        let minutes: Int
    }
    enum Disposition: Equatable { case superseded, wait, publish }
    private var sequence: UInt64 = 0
    private(set) var pending: Ticket?

    @discardableResult
    mutating func stage(minutes: Int) -> Ticket {
        let bounded = min(720, max(1, minutes))
        if let pending, pending.minutes == bounded { return pending }
        sequence &+= 1
        let next = Ticket(sequence: sequence, minutes: bounded)
        pending = next
        return next
    }

    func disposition(for ticket: Ticket, currentMinutes: Int?, dragging: Bool,
                     foreground: Bool, explicitBoundary: Bool) -> Disposition {
        guard pending == ticket, currentMinutes == ticket.minutes else { return .superseded }
        return explicitBoundary || (foreground && !dragging) ? .publish : .wait
    }

    @discardableResult
    mutating func confirm(_ ticket: Ticket, committedSeconds: Int?, verified: Bool) -> Bool {
        guard verified, pending == ticket, committedSeconds == ticket.minutes * 60 else { return false }
        pending = nil
        return true
    }

    mutating func discard(_ ticket: Ticket) {
        if pending == ticket { pending = nil }
    }

    mutating func cancel() { pending = nil }

    static func anyWheelDragging(hours: Bool, minutes: Bool) -> Bool { hours || minutes }
}


/// Semantic edge supplied by the OS in contexts that use vertical bars.
/// Never infer it from a particular phone model or aspect ratio.
enum FocusVerticalDockEdge: Equatable {
    case leading, trailing
}

enum FocusDockPlacementPolicy {
    // Bound the native host, not the system's internal selection capsule.
    // Keep four 44pt destinations when the viewport permits them.
    static func nativeWidth(available: CGFloat, maximum: CGFloat, margin: CGFloat) -> CGFloat {
        guard available.isFinite, maximum.isFinite, margin.isFinite, available > 0 else { return 0 }
        let inset = min(max(0, margin), max(0, (available - 176) / 2))
        return min(available, max(min(176, available), min(maximum, available - 2 * inset)))
    }

    static func sideWidth(available: CGFloat, edge: FocusVerticalDockEdge?) -> CGFloat {
        // Reserve one true 44pt target plus outer glass without starving the
        // smallest usable content pane. An extremely narrow actual window
        // retains every destination through the existing horizontal choice.
        guard edge != nil, available.isFinite, available >= 204 else { return 0 }
        return 60
    }
    static func usesCompactMenu(available: CGFloat) -> Bool {
        !available.isFinite || available < 176
    }
}

/// A single persistent interactive scene occupies a real safe pane when the
/// fold/camera divides or covers its viewport. The background can span both
/// regions. Fully open, ordinary phones and iPad use the whole usable view.
/// Inputs are local, actual system reserved-region frames, not screen bounds.
struct FocusReservedViewport: Equatable {
    let viewport: CGRect
    let pane: CGRect

    var leading: CGFloat { max(0, pane.minX - viewport.minX) }
    var trailing: CGFloat { max(0, viewport.maxX - pane.maxX) }
    var top: CGFloat { max(0, pane.minY - viewport.minY) }
    var bottom: CGFloat { max(0, viewport.maxY - pane.maxY) }
    var isConstrained: Bool {
        leading > 0 || trailing > 0 || top > 0 || bottom > 0
    }

    static func resolve(size: CGSize, divisions: [CGRect], occlusions: [CGRect],
                        dockEdge: FocusVerticalDockEdge?) -> Self {
        let width = size.width.isFinite ? max(0, size.width) : 0
        let height = size.height.isFinite ? max(0, size.height) : 0
        let bounds = CGRect(x: 0, y: 0, width: width, height: height)
        guard width > 0, height > 0 else { return Self(viewport: bounds, pane: bounds) }

        func valid(_ rect: CGRect) -> Bool {
            rect.minX.isFinite && rect.minY.isFinite && rect.maxX.isFinite && rect.maxY.isFinite &&
                !rect.isNull && !rect.isInfinite && rect.width >= 0 && rect.height >= 0
        }
        func area(_ rect: CGRect) -> CGFloat { rect.width * rect.height }
        // Subtract an actual occlusion or division. Keeping the maximal
        // candidates (rather than four nonoverlapping tiles) lets a corner
        // camera leave the larger adjacent pane available.
        func subtract(_ region: CGRect, from candidate: CGRect, division: Bool) -> [CGRect] {
            let hit = candidate.intersection(region)
            guard !hit.isNull else { return [candidate] }
            if hit.width == 0 || hit.height == 0 {
                guard division else { return [candidate] }
                // An active zero-thickness division still separates contents.
                if region.height >= region.width, region.minX > candidate.minX, region.minX < candidate.maxX,
                   hit.height > 0 {
                    return [CGRect(x: candidate.minX, y: candidate.minY, width: region.minX - candidate.minX, height: candidate.height),
                            CGRect(x: region.minX, y: candidate.minY, width: candidate.maxX - region.minX, height: candidate.height)]
                }
                if region.width > region.height, region.minY > candidate.minY, region.minY < candidate.maxY,
                   hit.width > 0 {
                    return [CGRect(x: candidate.minX, y: candidate.minY, width: candidate.width, height: region.minY - candidate.minY),
                            CGRect(x: candidate.minX, y: region.minY, width: candidate.width, height: candidate.maxY - region.minY)]
                }
                return [candidate]
            }
            let pieces = [
                CGRect(x: candidate.minX, y: candidate.minY, width: hit.minX - candidate.minX, height: candidate.height),
                CGRect(x: hit.maxX, y: candidate.minY, width: candidate.maxX - hit.maxX, height: candidate.height),
                CGRect(x: candidate.minX, y: candidate.minY, width: candidate.width, height: hit.minY - candidate.minY),
                CGRect(x: candidate.minX, y: hit.maxY, width: candidate.width, height: candidate.maxY - hit.maxY)
            ]
            return pieces.filter { $0.width > 0 && $0.height > 0 }
        }

        var panes = [bounds]
        for (regions, isDivision) in [(divisions, true), (occlusions, false)] {
            for region in regions where valid(region) {
                let pieces = panes.flatMap { subtract(region.standardized, from: $0, division: isDivision) }
                var maximal: [CGRect] = []
                for candidate in pieces.sorted(by: { area($0) > area($1) }) {
                    if !maximal.contains(where: { $0.contains(candidate) }) { maximal.append(candidate) }
                }
                panes = maximal
            }
        }
        // If a real reported area occupies the entire viewport, keep state
        // alive but grant no covered hit target until usable space returns.
        guard let largest = panes.max(by: { area($0) < area($1) }) else {
            return Self(viewport: bounds, pane: .zero)
        }
        // When the system presents a side bar, keep the pane touching that
        // actual edge if it has real working room and comparable area.
        let edgeAligned = panes.filter { candidate in
            guard let dockEdge,
                  candidate.width >= min(224, width * 0.32),
                  candidate.height >= min(160, height),
                  area(candidate) >= area(largest) * 0.70 else { return false }
            return dockEdge == .leading ? candidate.minX <= bounds.minX + 0.5
                : candidate.maxX >= bounds.maxX - 0.5
        }
        let chosen = edgeAligned.max(by: { area($0) < area($1) }) ?? largest
        return Self(viewport: bounds, pane: chosen)
    }
}

/// Exterior frost never expands across a title, input or navigation control.
/// The only additional bottom space is the actual gap outside a composer.
struct FocusPhysicalEdgeFrost: Equatable {
    let top: CGFloat
    let bottom: CGFloat
    let side: CGFloat

    static func resolve(topSafe: CGFloat, bottomSafe: CGFloat, leadingSafe: CGFloat = 0,
                        trailingSafe: CGFloat = 0, verticalDock: FocusVerticalDockEdge? = nil,
                        keyboardFocused: Bool, bottomControl: Bool, outsideGap: CGFloat = 0) -> Self {
        func positive(_ value: CGFloat) -> CGFloat { value.isFinite ? max(0, value) : 0 }
        let top = positive(topSafe)
        let bottom = bottomControl && verticalDock == nil
            ? FocusScrollEdgeCoverage.composerBottomInset(positive(bottomSafe), keyboardFocused: keyboardFocused) + positive(outsideGap)
            : 0
        let side: CGFloat
        switch verticalDock {
        case .leading?: side = positive(leadingSafe)
        case .trailing?: side = positive(trailingSafe)
        case nil: side = 0
        }
        return Self(top: top, bottom: bottom, side: side)
    }
}

/// Native scroll coverage, rather than opacity based on time or the mere
/// presence of a toolbar. At either resting edge no obscured content means
/// no frost. Quantize only the short fade ramp to limit view rebuilds.
struct FocusScrollEdgeCoverage: Equatable {
    var top: CGFloat = 0
    var bottom: CGFloat = 0
    static let full = Self(top: 1, bottom: 1)
    // A zero-coverage chrome effect should not exist in the view tree.
    // Even an invisible overlay can obscure native accessibility hit tests.
    var showsTopMaterial: Bool { top > 0 }
    var showsBottomMaterial: Bool { bottom > 0 }

    static func resolve(offset: CGFloat, contentHeight: CGFloat, viewportHeight: CGFloat,
                        topInset: CGFloat, bottomInset: CGFloat,
                        topClearance: CGFloat = 0, bottomClearance: CGFloat = 0) -> Self {
        func amount(_ distance: CGFloat) -> CGFloat {
            let t = min(1, max(0, distance / 24))
            let eased = t * t * (3 - 2 * t)
            return (eased * 32).rounded() / 32
        }
        // A scroll entering the foreground header/control chrome has not yet
        // reached the exterior strip. Wait until it actually crosses that edge.
        let topHidden = offset + topInset - max(0, topClearance)
        let bottomHidden = contentHeight + bottomInset - (offset + viewportHeight) - max(0, bottomClearance)
        return Self(top: amount(topHidden), bottom: amount(bottomHidden))
    }

    // Keyboard safe-area values can include the entire keyboard.
    // Only the physical home-indicator inset belongs to the frost.
    static func composerBottomInset(_ reportedInset: CGFloat, keyboardFocused: Bool) -> CGFloat {
        keyboardFocused ? 0 : min(44, max(0, reportedInset))
    }

    static func feather(viewportHeight: CGFloat) -> CGFloat {
        min(120, max(44, viewportHeight * 0.13))
    }
}


/// Actual sharp chrome occupies layout space. Reserve it before proposing a
/// viewport to the ScrollView rather than adding only scroll-content insets.
/// During a genuine health-card transfer its separately measured warp may
/// overflow this viewport toward the orb; ordinary messages never do.
struct FocusMoriViewportGeometry: Equatable {
    let top: CGFloat
    let bottom: CGFloat
    let contentHeight: CGFloat

    static func resolve(viewport: CGSize, headerHeight: CGFloat, bottomHeight: CGFloat,
                        keyboardFocused: Bool) -> Self {
        func valid(_ n: CGFloat) -> CGFloat { n.isFinite ? max(0, n) : 0 }
        let h = valid(viewport.height)
        let wantedTop = valid(headerHeight)
        let wantedBottom = valid(bottomHeight)
        // Before the first actual measurement don't invent a screen size.
        guard h > 0 else { return Self(top: wantedTop, bottom: wantedBottom, contentHeight: 0) }
        let bottom = min(h, wantedBottom)
        let top = min(max(0, h - bottom), wantedTop)
        return Self(top: top, bottom: bottom, contentHeight: max(0, h - top - bottom))
    }

    static func heroHeight(viewport: CGSize, keyboardFocused: Bool) -> CGFloat {
        guard viewport.height.isFinite, viewport.height > 0, viewport.width.isFinite, viewport.width > 0 else { return 126 }
        // The ordinary screen keeps the existing 126pt expressive orb. A
        // short keyboard / landscape pane leaves actual space for messages.
        let availableHeight = viewport.height < 420 || keyboardFocused
            ? max(44, min(126, viewport.height * 0.32))
            : 126
        return max(44, min(126, availableHeight, max(44, (viewport.width - 128) * 126 / 146)))
    }
}

/// One image fit for all surfaces. Offsets are in the local destination
/// coordinate space, including signed offsets for a physically clipped pane.
enum FocusWallpaperGeometry {
    static func resolve(window: CGRect, local: CGRect) -> CGRect {
        guard !window.isNull, !window.isInfinite, !window.isEmpty,
              window.origin.x.isFinite, window.origin.y.isFinite,
              window.width.isFinite, window.height.isFinite,
              local.origin.x.isFinite, local.origin.y.isFinite else {
            return CGRect(origin: .zero, size: local.size)
        }
        return window.offsetBy(dx: -local.minX, dy: -local.minY)
    }

    static func blurCrop(window: CGRect, local: CGRect, radius: CGFloat) -> CGRect {
        guard !window.isEmpty, !window.isInfinite, radius.isFinite else { return local }
        let overscan = ceil(max(0, radius) * 3) + 2
        let crop = local.insetBy(dx: -overscan, dy: -overscan).intersection(window)
        return crop.isNull || crop.isEmpty ? local : crop
    }
}

/// The tile's maximum native shader read is below 42pt (26 radial, 7
/// tangent, 3.2+1.5 dispersion or 4pt soft tap). Transparent overscan must
/// remain wider than that, including fractional sample coordinates.
enum FocusMoriPortalSampling {
    static let sampleBudget: CGFloat = 42
    static let tileOverscan: CGFloat = 44

    static func isInside(_ sample: CGPoint, bounds: CGRect) -> Bool {
        sample.x.isFinite && sample.y.isFinite && bounds.width >= 1 && bounds.height >= 1 &&
            sample.x >= bounds.minX + 0.5 && sample.x <= bounds.maxX - 0.5 &&
            sample.y >= bounds.minY + 0.5 && sample.y <= bounds.maxY - 0.5
    }
}


/// The physical parked pill and its transparent target mirror at both edges.
enum MoriComposerParkedEdge {
    static let visualWidth: CGFloat = 12
    static let hitWidth: CGFloat = 44
    static let edgeInset: CGFloat = 2

    static func hitCenterX(viewportWidth: CGFloat, leading: Bool) -> CGFloat {
        let half = hitWidth / 2
        let edgeDistance = edgeInset + half
        let x = leading ? edgeDistance : viewportWidth - edgeDistance
        return min(max(x, half), max(half, viewportWidth - half))
    }

    static func visualCenterX(hitCenterX: CGFloat, leading: Bool) -> CGFloat {
        let delta = (hitWidth - visualWidth) / 2
        return hitCenterX + (leading ? -delta : delta)
    }
}

/// Stable real material frame: one glass surface throughout a held gesture
/// and its damped return. All dimensions remain inside the actual viewport.
enum MoriSingleGlassGeometry {
    static func rest(viewport: CGSize, width: CGFloat, rowHeight: CGFloat) -> CGRect {
        let w = min(max(1, width), max(1, viewport.width))
        let h = min(max(1, rowHeight), max(1, viewport.height - 8))
        return CGRect(x: max(0, (viewport.width - w) / 2),
                      y: max(0, viewport.height - 8 - h), width: w, height: h)
    }

    static func bounded(_ rect: CGRect, viewport: CGSize) -> CGRect {
        // An already valid presentation frame must stay numerically
        // identical, particularly when the user interrupts a live spring.
        // Reconstructing its center and extents needlessly adds rounding.
        if rect.width >= 1 && rect.height >= 1 && rect.minX >= 0 && rect.minY >= 0 &&
            rect.maxX <= viewport.width && rect.maxY <= viewport.height { return rect }
        let w = min(max(1, rect.width), max(1, viewport.width))
        let h = min(max(1, rect.height), max(1, viewport.height))
        return CGRect(x: min(max(0, rect.midX - w / 2), max(0, viewport.width - w)),
                      y: min(max(0, rect.midY - h / 2), max(0, viewport.height - h)),
                      width: w, height: h)
    }

    static func held(start: CGRect, pose: MoriComposerDragPose, destination: CGRect?,
                     translationWidth: CGFloat, threshold: CGFloat, travelLimit: CGFloat,
                     viewport: CGSize) -> CGRect {
        let dragged = CGRect(x: start.midX + pose.offset.width - start.width * pose.scale / 2,
                            y: start.midY + pose.offset.height - start.height * pose.scale / 2,
                            width: start.width * pose.scale, height: start.height * pose.scale)
        guard let destination else { return bounded(dragged, viewport: viewport) }
        let t = min(1, max(0, (abs(translationWidth) - threshold) / max(1, travelLimit - threshold)))
        let f = t * t * (3 - 2 * t)
        func blend(_ a: CGFloat, _ b: CGFloat) -> CGFloat { a + (b - a) * f }
        let w = blend(dragged.width, destination.width), h = blend(dragged.height, destination.height)
        let cx = blend(dragged.midX, destination.midX), cy = blend(dragged.midY, destination.midY)
        return bounded(CGRect(x: cx - w / 2, y: cy - h / 2, width: w, height: h), viewport: viewport)
    }
}

/// Real timestamped gesture deltas, not an invented constant release
/// speed. Stale stopped fingers settle with zero velocity.
struct MoriDragVelocity {
    private var previous: (translation: CGSize, time: Double)?
    private var velocity: CGSize = .zero

    mutating func reset(at time: Double) {
        previous = (.zero, time)
        velocity = .zero
    }

    mutating func observe(_ translation: CGSize, at time: Double) {
        guard time.isFinite, translation.width.isFinite, translation.height.isFinite else { return }
        guard let previous else { self.previous = (translation, time); return }
        let elapsed = time - previous.time
        guard elapsed > 0 else { return }
        let dx = translation.width - previous.translation.width
        let dy = translation.height - previous.translation.height
        // UIKit may emit the final identical location immediately after a
        // changed event. This is not evidence that the finger stopped.
        if abs(dx) + abs(dy) < 0.05 && elapsed < 0.08 { return }
        if elapsed > 0.14 {
            velocity = .zero
        } else {
            let mix: CGFloat = 0.60
            func limited(_ v: CGFloat) -> CGFloat { min(1800, max(-1800, v)) }
            velocity = CGSize(width: limited(velocity.width * (1 - mix) + dx / CGFloat(elapsed) * mix),
                              height: limited(velocity.height * (1 - mix) + dy / CGFloat(elapsed) * mix))
        }
        self.previous = (translation, time)
    }

    func release(at time: Double) -> CGSize {
        guard let previous, time >= previous.time, time - previous.time <= 0.12 else { return .zero }
        return velocity
    }
}

/// Critically damped physical settlement of a single actual glass frame.
/// At an interrupted return, the same sampled presentation rectangle and
/// its live derivative are reused. No linear time tween or second shell.
struct MoriSingleGlassFlight {
    static let duration: Double = 0.64
    let from: CGRect
    let to: CGRect
    let start: Double
    let initialVelocity: CGSize
    let viewport: CGSize

    private func solve(_ x: CGFloat, _ target: CGFloat, velocity: CGFloat, time: Double) -> CGFloat {
        let omega = 15.0
        let d = Double(x - target)
        return target + CGFloat((d + (Double(velocity) + omega * d) * time) * exp(-omega * time))
    }

    func sample(at time: Double) -> CGRect {
        let elapsed = max(0, time - start)
        if elapsed == 0 { return MoriSingleGlassGeometry.bounded(from, viewport: viewport) }
        if elapsed >= Self.duration - 0.000_001 { return MoriSingleGlassGeometry.bounded(to, viewport: viewport) }
        let width = solve(from.width, to.width, velocity: 0, time: elapsed)
        let height = solve(from.height, to.height, velocity: 0, time: elapsed)
        let x = solve(from.midX, to.midX, velocity: initialVelocity.width, time: elapsed)
        let y = solve(from.midY, to.midY, velocity: initialVelocity.height, time: elapsed)
        return MoriSingleGlassGeometry.bounded(CGRect(x: x - width / 2, y: y - height / 2,
            width: width, height: height), viewport: viewport)
    }
}


enum FocusMoriHistoryControl {
    /// There is exactly one alternate destination when a history exists,
    /// or when the actual conversation is currently displayed. An empty
    /// initial health page has no redundant scroll-to-itself control.
    static func isVisible(hasHistory: Bool, showingConversation: Bool) -> Bool {
        hasHistory || showingConversation
    }
}
