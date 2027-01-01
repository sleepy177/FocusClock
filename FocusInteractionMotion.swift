import SwiftUI
import QuartzCore
import CoreGraphics

/// A Material-style outline, driven only by text input focus. No overlay
/// gesture competes with iOS text selection, caret placement or scrolling.
struct FocusFieldOutline {
    let focused: Bool
    let highContrast: Bool
    var width: CGFloat { focused ? (highContrast ? 3 : 2) : 0 }
    var opacity: Double { focused ? 1 : 0 }
}

private struct FocusFieldStyle: ViewModifier {
    let focused: Bool
    let accent: Color
    let cornerRadius: CGFloat?
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.colorSchemeContrast) private var contrast
    @Environment(\.colorScheme) private var scheme

    func body(content: Content) -> some View {
        let outline = FocusFieldOutline(focused: focused, highContrast: contrast == .increased)
        let ink = focusIndicatorInk(for: accent, colorScheme: scheme, increased: contrast == .increased)
        content
            .tint(accent)
            .overlay {
                if let cornerRadius {
                    RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                        .strokeBorder(ink, lineWidth: outline.width)
                        .opacity(outline.opacity)
                        .allowsHitTesting(false)
                        .accessibilityHidden(true)
                } else {
                    Capsule().strokeBorder(ink, lineWidth: outline.width)
                        .opacity(outline.opacity)
                        .allowsHitTesting(false)
                        .accessibilityHidden(true)
                }
            }
            .animation(reduceMotion ? nil : .easeOut(duration: 0.16), value: focused)
    }
}

extension View {
    func focusFieldOutline(_ focused: Bool, accent: Color, cornerRadius: CGFloat? = nil) -> some View {
        modifier(FocusFieldStyle(focused: focused, accent: accent, cornerRadius: cornerRadius))
    }

    @ViewBuilder
    func focusNavigationSource<ID: Hashable>(_ id: ID, in namespace: Namespace.ID, enabled: Bool = true, cornerRadius: CGFloat) -> some View {
        if #available(iOS 18.0, *), enabled {
            self.matchedTransitionSource(id: id, in: namespace) {
                $0.clipShape(RoundedRectangle(cornerRadius: cornerRadius, style: .continuous))
            }
        }
        else { self }
    }

    @ViewBuilder
    func focusNavigationDestination<ID: Hashable>(_ id: ID, in namespace: Namespace.ID, enabled: Bool = true) -> some View {
        if #available(iOS 18.0, *), enabled { self.navigationTransition(.zoom(sourceID: id, in: namespace)) }
        else { self }
    }
}

/// Smooth a physical connection into both native rounded silhouettes.
/// Sample the real curve at the shoulder so the neck is tangent to the
/// card and to the next lobe, even when the latter is still very small.
struct FocusGooeyBridge {
    let strength: CGFloat

    struct UpperContour {
        let left: CGPoint
        let leftTangent: CGPoint
        let leftThroatControl: CGPoint
        let throat: CGPoint
        let rightThroatControl: CGPoint
        let rightTangent: CGPoint
        let right: CGPoint
    }

    private func sideX(_ path: Path, bounds: CGRect, y: CGFloat, trailing: Bool) -> CGFloat {
        // The horizontal slice of a rounded rectangle is a single interval.
        // Bisection is bounded and reuses its native Path rather than
        // introducing a raster mask or an unrelated circular approximation.
        var lo = trailing ? bounds.midX : bounds.minX
        var hi = trailing ? bounds.maxX : bounds.midX
        for _ in 0..<12 {
            let x = (lo + hi) / 2
            if path.contains(CGPoint(x: x, y: y)) == trailing { lo = x }
            else { hi = x }
        }
        return (lo + hi) / 2
    }

    func upperContour(left: Path, leftBounds: CGRect, right: Path, rightBounds: CGRect) -> UpperContour? {
        let u = min(1, max(0, strength))
        let h = min(leftBounds.height, rightBounds.height)
        guard u > 0.001, h > 0 else { return nil }
        let center = leftBounds.midY
        let shoulder = h * (0.25 + 0.17 * u)
        let y = center - shoulder
        let throatY = center - h * 0.13 * u
        let lx = sideX(left, bounds: leftBounds, y: y, trailing: true)
        let rx = sideX(right, bounds: rightBounds, y: y, trailing: false)
        let span = rx - lx
        guard span > 0 else { return nil }
        let delta = min(0.45, max(0.04, h * 0.025))
        let leftSlope = max(0, (sideX(left, bounds: leftBounds, y: y + delta, trailing: true)
                              - sideX(left, bounds: leftBounds, y: y - delta, trailing: true)) / (2 * delta))
        let rightSlope = max(0, (sideX(right, bounds: rightBounds, y: y - delta, trailing: false)
                               - sideX(right, bounds: rightBounds, y: y + delta, trailing: false)) / (2 * delta))
        // The two outer Bézier derivatives match the rounded shoulders.
        // Limit their length, not direction, to keep the neck monotonic.
        let maxDy = (throatY - y) * 0.62
        let dyL = min(maxDy, span * 0.23 / max(0.01, leftSlope))
        let dyR = min(maxDy, span * 0.23 / max(0.01, rightSlope))
        let mid = (lx + rx) / 2
        let inset = min(0.2, span * 0.015)
        let p = CGPoint(x: lx - inset, y: y)
        let q = CGPoint(x: rx + inset, y: y)
        return UpperContour(
            left: p, leftTangent: CGPoint(x: p.x + leftSlope * dyL, y: y + dyL),
            leftThroatControl: CGPoint(x: mid - span * 0.15, y: throatY),
            throat: CGPoint(x: mid, y: throatY),
            rightThroatControl: CGPoint(x: mid + span * 0.15, y: throatY),
            rightTangent: CGPoint(x: q.x - rightSlope * dyR, y: y + dyR), right: q)
    }

    func path(left: Path, leftBounds: CGRect, right: Path, rightBounds: CGRect) -> Path? {
        guard let c = upperContour(left: left, leftBounds: leftBounds, right: right, rightBounds: rightBounds) else { return nil }
        let y = leftBounds.midY
        func reflect(_ p: CGPoint) -> CGPoint { CGPoint(x: p.x, y: 2 * y - p.y) }
        var result = Path()
        result.move(to: c.left)
        result.addCurve(to: c.throat, control1: c.leftTangent, control2: c.leftThroatControl)
        result.addCurve(to: c.right, control1: c.rightThroatControl, control2: c.rightTangent)
        result.addLine(to: reflect(c.right))
        result.addCurve(to: reflect(c.throat), control1: reflect(c.rightTangent), control2: reflect(c.rightThroatControl))
        result.addCurve(to: reflect(c.left), control1: reflect(c.leftThroatControl), control2: reflect(c.leftTangent))
        result.closeSubpath()
        return result
    }
}

/// Transient glass reflection from the actual touch location. It never intercepts
/// touches or runs a permanent rendering loop.
private struct FocusSurfacePulse: ViewModifier {
    let accent: Color
    var cornerRadius: CGFloat?
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var origin: CGPoint?
    @State private var started: CFTimeInterval = 0
    @State private var clearTask: Task<Void, Never>?
    func body(content: Content) -> some View {
        content
            .overlay {
                if let origin {
                    TimelineView(.animation(minimumInterval: 1.0 / 60)) { _ in
                        Canvas { context, size in
                            let t = min(1, max(0, (CACurrentMediaTime() - started) / (reduceMotion ? 0.22 : 0.52)))
                            let end = max(1, hypot(size.width, size.height))
                            let radius = reduceMotion ? end : end * CGFloat(0.08 + 0.92 * (1 - pow(1 - t, 3)))
                            let alpha = 0.22 * pow(1 - t, 1.5)
                            let shape = Path(roundedRect: CGRect(origin: .zero, size: size),
                                cornerRadius: cornerRadius ?? min(size.width, size.height) / 2, style: .continuous)
                            context.fill(shape, with: .radialGradient(
                                Gradient(colors: [accent.opacity(alpha), accent.opacity(alpha * 0.35), .clear]),
                                center: origin, startRadius: 0, endRadius: radius))
                        }
                    }
                    .allowsHitTesting(false)
                    .accessibilityHidden(true)
                }
            }
            .simultaneousGesture(SpatialTapGesture(coordinateSpace: .local).onEnded { event in
                clearTask?.cancel()
                origin = event.location
                started = CACurrentMediaTime()
                clearTask = Task { @MainActor in
                    try? await Task.sleep(for: .seconds(reduceMotion ? 0.22 : 0.52))
                    guard !Task.isCancelled else { return }
                    origin = nil
                }
            })
            .onDisappear { clearTask?.cancel(); origin = nil }
    }
}

extension View {
    func focusSurfacePulse(accent: Color, cornerRadius: CGFloat? = nil) -> some View {
        modifier(FocusSurfacePulse(accent: accent, cornerRadius: cornerRadius))
    }
}


/// A stationary progressive soft edge for custom headers and floating docks.
/// Separate the soft material and alpha ramp from the scroll itself, so even
/// when the system's .soft scroll edge style is absent there is no hard cut.
private struct FocusEdgeFrost: View {
    let top: Bool
    private var edge: UnitPoint { top ? .top : .bottom }
    private var inner: UnitPoint { top ? .bottom : .top }

    var body: some View {
        ZStack {
            Rectangle().fill(.ultraThinMaterial)
                .mask(LinearGradient(stops: [
                    .init(color: .clear, location: 0),
                    .init(color: .black.opacity(0.88), location: 0.14),
                    .init(color: .black.opacity(0.54), location: 0.40),
                    .init(color: .clear, location: 1)
                ], startPoint: edge, endPoint: inner))
            Rectangle().fill(.regularMaterial)
                .mask(LinearGradient(stops: [
                    .init(color: .clear, location: 0),
                    .init(color: .black.opacity(0.55), location: 0.12),
                    .init(color: .clear, location: 0.58)
                ], startPoint: edge, endPoint: inner))
        }
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }
}

private struct FocusSoftScrollEdges: ViewModifier {
    let top: CGFloat
    let bottom: CGFloat
    let enabled: Bool
    @Environment(\.accessibilityReduceTransparency) private var reduceTransparency

    @ViewBuilder
    func body(content: Content) -> some View {
        if enabled && !reduceTransparency {
            content
                .mask {
                    GeometryReader { proxy in
                        let height = max(1, proxy.size.height)
                        let head = min(0.25, max(0, top / height))
                        let foot = min(0.25, max(0, bottom / height))
                        LinearGradient(stops: [
                            .init(color: .clear, location: 0),
                            .init(color: .black.opacity(0.62), location: head * 0.42),
                            .init(color: .black, location: head),
                            .init(color: .black, location: 1 - foot),
                            .init(color: .black.opacity(0.62), location: 1 - foot * 0.42),
                            .init(color: .clear, location: 1)
                        ], startPoint: .top, endPoint: .bottom)
                    }
                }
                .overlay(alignment: .top) {
                    FocusEdgeFrost(top: true).frame(height: top)
                }
                .overlay(alignment: .bottom) {
                    FocusEdgeFrost(top: false).frame(height: bottom)
                }
        } else {
            content
        }
    }
}

extension View {
    /// Use the public system effect once; keep the older material fallback.
    @ViewBuilder
    func focusSoftScrollEdges(top: CGFloat = 24, bottom: CGFloat = 32, enabled: Bool = true) -> some View {
        if #available(iOS 26.0, *) {
            self.scrollEdgeEffectStyle(.soft, for: .vertical)
                .scrollEdgeEffectHidden(!enabled, for: .vertical)
        } else {
            modifier(FocusSoftScrollEdges(top: top, bottom: bottom, enabled: enabled))
        }
    }
}


/// Insets belong to scroll content only, not its physical viewport. That
/// lets rows travel behind the floating title and Dock without clipping.
struct FocusChromeMargins: Equatable {
    var top: CGFloat = 0
    var bottom: CGFloat = 0
    var horizontal: CGFloat = 20
    var topClearance: CGFloat = 0
    var bottomClearance: CGFloat = 0
    var nativeVerticalEdges = false
    var hasBottomControl = true
}
private struct FocusChromeMarginsKey: EnvironmentKey {
    static let defaultValue = FocusChromeMargins()
}
extension EnvironmentValues {
    var focusChromeMargins: FocusChromeMargins {
        get { self[FocusChromeMarginsKey.self] }
        set { self[FocusChromeMarginsKey.self] = newValue }
    }
}

private struct FocusScrollCoverageSinkKey: EnvironmentKey {
    static let defaultValue: (FocusScrollEdgeCoverage) -> Void = { _ in }
}
extension EnvironmentValues {
    var focusScrollCoverageSink: (FocusScrollEdgeCoverage) -> Void {
        get { self[FocusScrollCoverageSinkKey.self] }
        set { self[FocusScrollCoverageSinkKey.self] = newValue }
    }
}

private struct FocusEdgeCanvasKey: EnvironmentKey {
    static let defaultValue = Color.clear
}
extension EnvironmentValues {
    var focusEdgeCanvas: Color {
        get { self[FocusEdgeCanvasKey.self] }
        set { self[FocusEdgeCanvasKey.self] = newValue }
    }
}

// The physical safe-area strip cannot sample a List clipped below the
// header. Sample live pixels on the inside of that List, then resolve
// the final few points to the same canvas as the other side of the cut.
private struct FocusViewportBlend: View {
    let coverage: FocusScrollEdgeCoverage
    @Environment(\.accessibilityReduceTransparency) private var reduceTransparency
    @Environment(\.focusWallpaperSample) private var wallpaper
    @Environment(\.focusEdgeCanvas) private var canvas

    var body: some View {
        GeometryReader { geometry in
            let depth = min(48, max(0, geometry.size.height * 0.14))
            VStack(spacing: 0) {
                if coverage.showsTopMaterial {
                    strip(top: true, amount: coverage.top, depth: depth)
                }
                Spacer(minLength: 0)
                if coverage.showsBottomMaterial {
                    strip(top: false, amount: coverage.bottom, depth: depth)
                }
            }
            .frame(width: geometry.size.width, height: geometry.size.height)
        }
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }

    private func strip(top: Bool, amount: CGFloat, depth: CGFloat) -> some View {
        let edge: UnitPoint = top ? .top : .bottom
        let inside: UnitPoint = top ? .bottom : .top
        return ZStack {
            if !reduceTransparency {
                Rectangle().fill(.ultraThinMaterial)
                    .mask(LinearGradient(colors: [.black, .black.opacity(0.65), .clear],
                                         startPoint: edge, endPoint: inside))
                Rectangle().fill(.regularMaterial)
                    .mask(LinearGradient(stops: [
                        .init(color: .black, location: 0),
                        .init(color: .black.opacity(0.55), location: 0.28),
                        .init(color: .clear, location: 0.74)
                    ], startPoint: edge, endPoint: inside))
            }
            Group {
                if let wallpaper { wallpaper.layer(extraBlur: 0) }
                else { canvas }
            }
            .mask(LinearGradient(stops: [
                .init(color: .black, location: 0),
                .init(color: .black, location: 0.06),
                .init(color: .clear, location: reduceTransparency ? 1 : 0.46)
            ], startPoint: edge, endPoint: inside))
        }
        .frame(height: depth)
        .opacity(Double(amount))
    }
}

struct FocusScrollCoverageObserver: ViewModifier {
    var enabled: Bool = true
    @State private var visible = FocusScrollEdgeCoverage()
    var topClearance: CGFloat = 0
    var bottomClearance: CGFloat = 0
    let onChange: (FocusScrollEdgeCoverage) -> Void

    @ViewBuilder
    func body(content: Content) -> some View {
        if #available(iOS 18.0, *) {
            content.onScrollGeometryChange(for: FocusScrollEdgeCoverage.self) { geometry in
                FocusScrollEdgeCoverage.resolve(offset: geometry.contentOffset.y,
                                                contentHeight: geometry.contentSize.height,
                                                viewportHeight: geometry.containerSize.height,
                                                topInset: geometry.contentInsets.top,
                                                bottomInset: geometry.contentInsets.bottom,
                                                topClearance: topClearance,
                                                bottomClearance: bottomClearance)
            } action: { _, coverage in
                visible = coverage
                onChange(coverage)
            }
            .overlay {
                if enabled { FocusViewportBlend(coverage: visible) }
            }
        } else {
            // iOS 17 has no public SwiftUI scroll geometry callback.
            content.onAppear { onChange(.full) }
        }
    }
}

private struct FocusMainScrollMargins: ViewModifier {
    @Environment(\.focusChromeMargins) private var margins
    @Environment(\.focusScrollCoverageSink) private var onCoverage
    @Environment(\.focusDockLayerOwner) private var ownsPage
    @ViewBuilder
    func body(content: Content) -> some View {
        if margins.top > 0 || margins.bottom > 0 {
            content.contentMargins(.vertical, EdgeInsets(top: margins.top, leading: 0,
                                                         bottom: margins.bottom, trailing: 0),
                                   for: .scrollContent)
                .modifier(FocusScrollCoverageObserver(enabled: !margins.nativeVerticalEdges,
                    topClearance: margins.topClearance, bottomClearance: margins.bottomClearance,
                    onChange: onCoverage))
                .focusExteriorScrollEdgesOnly(native: margins.nativeVerticalEdges && ownsPage,
                                               showsBottom: margins.hasBottomControl)
        } else {
            content
        }
    }
}

// Use the same native scroll-edge effect for solid and photo themes on iOS 26+.
// Older systems retain the sampled wallpaper fallback.
func focusUsesNativeScrollFrost(wallpaper _: FocusWallpaperSample?) -> Bool {
    if #available(iOS 26.0, *) { return true }
    return false
}

extension View {
    func focusMainScrollMargins() -> some View { modifier(FocusMainScrollMargins()) }

    @ViewBuilder
    func focusExteriorScrollEdgesOnly(native: Bool = false, showsTop: Bool = true,
                                      showsBottom: Bool = true) -> some View {
        if #available(iOS 26.0, *) {
            self.scrollEdgeEffectStyle(.soft, for: .vertical)
                .scrollEdgeEffectHidden(!native || !showsTop, for: .top)
                .scrollEdgeEffectHidden(!native || !showsBottom, for: .bottom)
        } else {
            self
        }
    }

    // The actual measured controls stay exactly once in their outer overlay.
    // Native safe-area bars reserve that same space without clipping the
    // scroll's backdrop. A zero-height bar retains the non-native fallback layout.
    @ViewBuilder
    func focusReservedVerticalChrome(top: CGFloat, bottom: CGFloat, native: Bool) -> some View {
        if #available(iOS 26.0, *) {
            self.safeAreaBar(edge: .top, spacing: 0) {
                Color.clear.frame(height: native ? top : 0)
                    .allowsHitTesting(false).accessibilityHidden(true)
            }
            .safeAreaBar(edge: .bottom, spacing: 0) {
                Color.clear.frame(height: native ? bottom : 0)
                    .allowsHitTesting(false).accessibilityHidden(true)
            }
            .padding(.top, native ? 0 : top)
            .padding(.bottom, native ? 0 : bottom)
        } else {
            self.padding(.top, top).padding(.bottom, bottom)
        }
    }
}

/// The original selected image, in the same actual physical window
/// coordinates used by the theme. No screenshot, captured UI or new file.
struct FocusWallpaperSample {
    let image: Image
    let window: CGRect
    let userBlur: CGFloat
    var veil: Color? = nil

    func layer(extraBlur: CGFloat, verticalEdge: Bool? = nil) -> some View {
        GeometryReader { geometry in
            let local = geometry.frame(in: .global)
            let radius = userBlur + extraBlur
            // Crop an overscanned source region *before* blurring, so a
            // narrow status/home strip does not allocate a second full
            // screen offscreen blur texture. Samples retain window origin.
            let crop = FocusWallpaperGeometry.blurCrop(window: window, local: local, radius: radius + (verticalEdge == nil ? 0 : 9))
            let sample = FocusWallpaperGeometry.resolve(window: window, local: crop)
            ZStack {
                ZStack {
                    image.resizable().scaledToFill()
                        .frame(width: sample.width, height: sample.height)
                        .scaleEffect(userBlur > 0 ? 1.06 : 1.0)
                        .clipped()
                        .position(x: sample.midX, y: sample.midY)
                }
                .frame(width: crop.width, height: crop.height)
                .clipped()
                .blur(radius: radius, opaque: true)
                .modifier(FocusVariableEdgeBlur(top: verticalEdge, startY: local.minY - crop.minY, height: local.height))
                .position(x: crop.midX - local.minX, y: crop.midY - local.minY)
                if let veil { veil }
            }
        }
        .clipped()
    }
}

private struct FocusVariableEdgeBlur: ViewModifier {
    let top: Bool?
    let startY: CGFloat
    let height: CGFloat

    private func pass(top: Bool, horizontal: Bool) -> Shader {
        ShaderLibrary.default.focusEdgeGaussian(
            .float(Float(startY)), .float(Float(height)), .float(top ? 1 : 0),
            .float(horizontal ? 1 : 0), .boundingRect)
    }

    @ViewBuilder func body(content: Content) -> some View {
        if let top, height > 0 {
            content
                .layerEffect(pass(top: top, horizontal: false), maxSampleOffset: CGSize(width: 0, height: 25))
                .layerEffect(pass(top: top, horizontal: true), maxSampleOffset: CGSize(width: 25, height: 0))
        } else {
            content
        }
    }
}

private struct FocusWallpaperSampleKey: EnvironmentKey {
    static let defaultValue: FocusWallpaperSample? = nil
}
extension EnvironmentValues {
    var focusWallpaperSample: FocusWallpaperSample? {
        get { self[FocusWallpaperSampleKey.self] }
        set { self[FocusWallpaperSampleKey.self] = newValue }
    }
}

/// Fixed, layered backdrop blur in the measured exterior strip. No row,
/// editor or title is masked. A selected photo is blurred in its actual
/// original window coordinates rather than tinted by a gray material plate.
struct FocusFloatingChromeFrost: View {
    enum Boundary { case top, bottom, leading, trailing }
    let boundary: Boundary
    let coverage: CGFloat

    init(top: Bool, coverage: CGFloat = 1) {
        self.init(boundary: top ? .top : .bottom, coverage: coverage)
    }
    init(boundary: Boundary, coverage: CGFloat = 1) {
        self.boundary = boundary
        self.coverage = coverage
    }
    @Environment(\.accessibilityReduceTransparency) private var reduceTransparency
    @Environment(\.colorScheme) private var scheme
    @Environment(\.focusWallpaperSample) private var wallpaper
    private var edge: UnitPoint {
        switch boundary {
        case .top: return .top
        case .bottom: return .bottom
        case .leading: return .leading
        case .trailing: return .trailing
        }
    }
    private var inner: UnitPoint {
        switch boundary {
        case .top: return .bottom
        case .bottom: return .top
        case .leading: return .trailing
        case .trailing: return .leading
        }
    }

    var body: some View {
        ZStack {
            if coverage <= 0 && wallpaper == nil {
                Color.clear
            } else if reduceTransparency {
                Rectangle().fill(scheme == .dark ? Color.black : Color.white)
                    .mask(LinearGradient(colors: [.black, .black, .clear],
                                         startPoint: edge, endPoint: inner))
            } else if let wallpaper {
                switch boundary {
                case .top, .bottom:
                    wallpaper.layer(extraBlur: 0, verticalEdge: boundary == .top)
                case .leading, .trailing:
                    // Two real radii over identical pixels, with continuous
                    // zero-alpha inner edges. Only these decorative photo
                    // layers are masked, never the actual control/content.
                    wallpaper.layer(extraBlur: 7)
                        .mask(LinearGradient(stops: [
                            .init(color: .black, location: 0),
                            .init(color: .black.opacity(0.68), location: 0.38),
                            .init(color: .black.opacity(0.20), location: 0.77),
                            .init(color: .clear, location: 1)
                        ], startPoint: edge, endPoint: inner))
                    wallpaper.layer(extraBlur: 18)
                        .mask(LinearGradient(stops: [
                            .init(color: .black, location: 0),
                            .init(color: .black.opacity(0.55), location: 0.32),
                            .init(color: .clear, location: 0.84),
                            .init(color: .clear, location: 1)
                        ], startPoint: edge, endPoint: inner))
                }
            } else {
                Rectangle().fill(.ultraThinMaterial)
                    .mask(LinearGradient(stops: [
                        .init(color: .black, location: 0),
                        .init(color: .black.opacity(0.96), location: 0.45),
                        .init(color: .black.opacity(0.45), location: 0.72),
                        .init(color: .clear, location: 1)
                    ], startPoint: edge, endPoint: inner))
                Rectangle().fill(.regularMaterial)
                    .mask(LinearGradient(stops: [
                        .init(color: .black, location: 0),
                        .init(color: .black.opacity(0.9), location: 0.30),
                        .init(color: .black.opacity(0.28), location: 0.62),
                        .init(color: .clear, location: 0.92)
                    ], startPoint: edge, endPoint: inner))
            }
        }
        .opacity(wallpaper != nil && !reduceTransparency ? 1 : Double(min(1, max(wallpaper == nil ? 0 : 0.28, coverage))))
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }
}


/// Semantic calendar emphasis, independent of decorative styling. A day
/// with no recorded focus does not compete with selected/recorded days.
enum FocusCalendarDayRole: Equatable {
    case ordinary, today, recorded, selected

    static func resolve(selected: Bool, today: Bool, hasRecords: Bool) -> Self {
        if selected { return .selected }
        if hasRecords { return .recorded }
        return today ? .today : .ordinary
    }
}

/// One native glass surface from closed through fully extended. The canvas
/// travels with the card, extending only on its trailing side. No rectangle
/// is used to crop the visible part of a rounded button.
struct FocusSwipeFusionShape: Shape {
    let layout: LiquidSwipeGeometry
    let pull: CGFloat
    var showsNecks = true

    func path(in rect: CGRect) -> Path {
        let card = CGRect(origin: rect.origin, size: CGSize(width: layout.width, height: layout.height))
        let base = RoundedRectangle(cornerRadius: layout.cornerRadius, style: .continuous).path(in: card)
        let travel = -layout.cardTranslation(pull)
        var merged = base
        for item in layout.actions(pull) {
            let frame = item.rect.offsetBy(dx: rect.minX + travel, dy: rect.minY)
            let rounded = RoundedRectangle(cornerRadius: layout.buttonRadius, style: .continuous).path(in: frame)
            // Only the innermost emerging action is connected to the card.
            // Fully exposed earlier actions have already separated.
            if showsNecks, item.neck > 0.001,
               let connection = FocusGooeyBridge(strength: item.neck).path(
                    left: base, leftBounds: card, right: rounded, rightBounds: frame) {
                merged = merged.union(connection)
            }
            merged = merged.union(rounded)
        }
        return merged
    }
}

/// Leading boundary of the red fill. Both native continuous rectangles
/// share the same top/bottom edges. Boolean subtraction of those coincident
/// segments can leave the entire tint on top of the card. Draw the exposed
/// region directly and let the button's native clip own its outer corners.
struct FocusSwipeTint: Shape {
    let layout: LiquidSwipeGeometry
    let covered: CGFloat

    func path(in rect: CGRect) -> Path {
        guard covered > 0 else {
            return RoundedRectangle(cornerRadius: layout.buttonRadius, style: .continuous).path(in: rect)
        }
        guard covered < rect.width else { return Path() }
        let edge = rect.minX + covered
        let radius = min(rect.height * 0.5, layout.cornerRadius)
        // The tint stops at the shoulder and never crosses the flat part
        // of the card. Taper its reach on the first and last exposed pixels.
        let reach = min(radius, covered, (rect.width - covered) * 0.75)
        let top = rect.minY, bottom = rect.maxY
        var visible = Path()
        visible.move(to: CGPoint(x: edge, y: top + radius))
        visible.addCurve(to: CGPoint(x: edge - reach, y: top),
                         control1: CGPoint(x: edge, y: top + radius * 0.22),
                         control2: CGPoint(x: edge - reach * 0.22, y: top))
        visible.addLine(to: CGPoint(x: rect.maxX, y: top))
        visible.addLine(to: CGPoint(x: rect.maxX, y: bottom))
        visible.addLine(to: CGPoint(x: edge - reach, y: bottom))
        visible.addCurve(to: CGPoint(x: edge, y: bottom - radius),
                         control1: CGPoint(x: edge - reach * 0.22, y: bottom),
                         control2: CGPoint(x: edge, y: bottom - radius * 0.22))
        visible.closeSubpath()
        return visible
    }
}


/// The visible date control offers its live layout bounds, not a snapshot.
struct FocusInsightAnchorKey: PreferenceKey {
    static var defaultValue: [Date: Anchor<CGRect>] { [:] }
    static func reduce(value: inout [Date: Anchor<CGRect>],
                       nextValue: () -> [Date: Anchor<CGRect>]) {
        value.merge(nextValue(), uniquingKeysWith: { _, next in next })
    }
}
private struct FocusDockLayerOwnerKey: EnvironmentKey {
    static let defaultValue = true
}
extension EnvironmentValues {
    var focusDockLayerOwner: Bool {
        get { self[FocusDockLayerOwnerKey.self] }
        set { self[FocusDockLayerOwnerKey.self] = newValue }
    }
}

private struct FocusInsightAnchorOwnerModifier: ViewModifier {
    @Environment(\.focusDockLayerOwner) private var ownsPage
    let date: Date
    func body(content: Content) -> some View {
        content.anchorPreference(key: FocusInsightAnchorKey.self, value: .bounds) {
            ownsPage ? [date: $0] : [:]
        }
    }
}
extension View {
    func focusInsightAnchor(_ date: Date) -> some View {
        modifier(FocusInsightAnchorOwnerModifier(date: date))
    }
}

enum FocusInsightMorphGeometry {
    static func rect(from source: CGRect, to target: CGRect, progress: CGFloat) -> CGRect {
        let t = min(1, max(0, progress))
        return CGRect(x: source.minX + (target.minX - source.minX) * t,
                      y: source.minY + (target.minY - source.minY) * t,
                      width: source.width + (target.width - source.width) * t,
                      height: source.height + (target.height - source.height) * t)
    }

    static func contentOpacity(progress: CGFloat) -> Double {
        let t = min(1, max(0, (progress - 0.32) / 0.68))
        return Double(t * t * (3 - 2 * t))
    }
}

/// Only the material morphs through the source rectangle. Neither the
/// wallpaper, date glyphs, nor a screenshot of the destination is scaled.
struct FocusInsightMorphSurface: View, Animatable {
    var progress: CGFloat
    let source: CGRect
    let target: CGRect
    let useLiquidGlass: Bool
    let scheme: ColorScheme

    var animatableData: CGFloat {
        get { progress }
        set { progress = newValue }
    }

    var body: some View {
        let frame = FocusInsightMorphGeometry.rect(from: source, to: target, progress: progress)
        let radius = min(frame.height * 0.48, frame.width * 0.48, 24)
        let shape = RoundedRectangle(cornerRadius: max(1, radius), style: .continuous)
        ZStack {
            if #available(iOS 26.0, *), useLiquidGlass {
                Color.clear.glassEffect(.regular, in: shape)
            } else {
                shape.fill(.ultraThinMaterial)
                    .overlay(shape.fill((scheme == .dark ? Color.black : Color.white).opacity(0.24)))
            }
            shape.strokeBorder(Color.primary.opacity(0.10), lineWidth: 0.7)
        }
        .frame(width: max(1, frame.width), height: max(1, frame.height))
        .position(x: frame.midX, y: frame.midY)
        .opacity(1 - FocusInsightMorphGeometry.contentOpacity(progress: progress))
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }
}

/// Render live content with an independent, staged fade. Do not scale
/// glyphs or wallpaper during the material expansion.
struct FocusInsightContentReveal: AnimatableModifier {
    var progress: CGFloat
    var animatableData: CGFloat {
        get { progress }
        set { progress = newValue }
    }
    func body(content: Content) -> some View {
        content
            .opacity(FocusInsightMorphGeometry.contentOpacity(progress: progress))
            .offset(y: 10 * (1 - min(1, max(0, progress))))
    }
}

/// Only the active Dock page may register a source for a date; previously
/// visited pages stay mounted but cannot steal its native transition anchor.
private struct FocusInsightNavigationSource: ViewModifier {
    @Environment(\.focusDockLayerOwner) private var ownsPage
    let date: Date
    let namespace: Namespace.ID
    let enabled: Bool
    let cornerRadius: CGFloat

    @ViewBuilder
    func body(content: Content) -> some View {
        if #available(iOS 18.0, *), ownsPage && enabled {
            // Configure the system's own interpolated source shape; this
            // is not a clipping overlay on the live destination content.
            content.matchedTransitionSource(id: date, in: namespace) {
                $0.clipShape(RoundedRectangle(cornerRadius: cornerRadius, style: .continuous))
            }
        } else { content }
    }
}

extension View {
    func focusInsightNavigationSource(_ date: Date, in namespace: Namespace.ID,
                                      enabled: Bool, cornerRadius: CGFloat) -> some View {
        modifier(FocusInsightNavigationSource(date: date, namespace: namespace, enabled: enabled, cornerRadius: cornerRadius))
    }
}
