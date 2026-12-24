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
    func focusNavigationSource<ID: Hashable>(_ id: ID, in namespace: Namespace.ID, enabled: Bool = true) -> some View {
        if #available(iOS 18.0, *), enabled { self.matchedTransitionSource(id: id, in: namespace) }
        else { self }
    }

    @ViewBuilder
    func focusNavigationDestination<ID: Hashable>(_ id: ID, in namespace: Namespace.ID, enabled: Bool = true) -> some View {
        if #available(iOS 18.0, *), enabled { self.navigationTransition(.zoom(sourceID: id, in: namespace)) }
        else { self }
    }
}

/// Layers freeze at exactly their visible reveal when a new tab is selected.
/// The next wave covers that composition; rapid retargets never pretend the
/// outgoing layer is already fully visible.
struct FocusDockWaveStack {
    struct Layer: Identifiable {
        let id: UUID
        let tab: DockTab
        let anchorX: CGFloat
        var frozenProgress: Double
        var began: CFTimeInterval?
        var duration: CFTimeInterval

        func progress(at now: CFTimeInterval) -> Double {
            guard let began, duration > 0 else { return frozenProgress }
            let u = min(1, max(0, (now - began) / duration))
            return frozenProgress + (1 - frozenProgress) * u
        }
    }

    private(set) var layers: [Layer]
    init(tab: DockTab = .timer) {
        layers = [Layer(id: UUID(), tab: tab, anchorX: 0.5, frozenProgress: 1, began: nil, duration: 0)]
    }
    var isAnimating: Bool { layers.last?.began != nil }
    var activeID: UUID? { layers.last?.id }
    // A frozen outgoing copy may still exist for the physical wave. It never
    // owns live commands, source anchors, or expensive active renderers.
    func owns(_ id: UUID) -> Bool { activeID == id }

    @discardableResult
    mutating func select(_ tab: DockTab, anchorX: CGFloat, at now: CFTimeInterval, duration: Double) -> UUID? {
        guard layers.last?.tab != tab else { return nil }
        if duration <= 0 {
            layers = [Layer(id: UUID(), tab: tab, anchorX: anchorX, frozenProgress: 1, began: nil, duration: 0)]
            return activeID
        }
        for index in layers.indices {
            let visibleProgress = layers[index].progress(at: now)
            layers[index].frozenProgress = visibleProgress
            layers[index].began = nil
        }
        if let covered = layers.lastIndex(where: { $0.frozenProgress >= 0.999 }), covered > 0 {
            layers.removeFirst(covered)
        }
        let layer = Layer(id: UUID(), tab: tab, anchorX: min(1, max(0, anchorX)),
                          frozenProgress: 0, began: now, duration: duration)
        layers.append(layer)
        return layer.id
    }

    mutating func finish(_ id: UUID) {
        guard var last = layers.last, last.id == id else { return }
        last.began = nil
        last.frozenProgress = 1
        layers = [last]
    }
}

/// Taper the material at the center of each gap as the two lobes part.
/// The ends stay under the rounded controls, never on top of the labels.
struct FocusGooeyBridge: Shape {
    let strength: CGFloat

    func path(in rect: CGRect) -> Path {
        let y = rect.midY
        let shoulder = rect.height * 0.34
        let throat = shoulder * 0.72 * min(1, max(0, strength))
        let x = rect.midX
        let bend = rect.width * 0.30
        var path = Path()
        path.move(to: CGPoint(x: rect.minX, y: y - shoulder))
        path.addCurve(to: CGPoint(x: x, y: y - throat),
                      control1: CGPoint(x: rect.minX + bend, y: y - throat),
                      control2: CGPoint(x: x - bend, y: y - throat))
        path.addCurve(to: CGPoint(x: rect.maxX, y: y - shoulder),
                      control1: CGPoint(x: x + bend, y: y - throat),
                      control2: CGPoint(x: rect.maxX - bend, y: y - throat))
        path.addLine(to: CGPoint(x: rect.maxX, y: y + shoulder))
        path.addCurve(to: CGPoint(x: x, y: y + throat),
                      control1: CGPoint(x: rect.maxX - bend, y: y + throat),
                      control2: CGPoint(x: x + bend, y: y + throat))
        path.addCurve(to: CGPoint(x: rect.minX, y: y + shoulder),
                      control1: CGPoint(x: x - bend, y: y + throat),
                      control2: CGPoint(x: rect.minX + bend, y: y + throat))
        path.closeSubpath()
        return path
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
                                cornerRadius: cornerRadius ?? min(size.width, size.height) / 2)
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
    /// Custom native material fallback works on iOS 17 and later, drawing
    /// no extra strip over a toolbar and never intercepting touch or scroll.
    @ViewBuilder
    func focusSoftScrollEdges(top: CGFloat = 24, bottom: CGFloat = 32, enabled: Bool = true) -> some View {
        if #available(iOS 26.0, *) {
            self.scrollEdgeEffectHidden(enabled, for: .vertical)
                .modifier(FocusSoftScrollEdges(top: top, bottom: bottom, enabled: enabled))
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
                        topInset: CGFloat, bottomInset: CGFloat) -> Self {
        func amount(_ distance: CGFloat) -> CGFloat {
            let t = min(1, max(0, distance / 24))
            let eased = t * t * (3 - 2 * t)
            return (eased * 32).rounded() / 32
        }
        let topHidden = offset + topInset
        let bottomHidden = contentHeight + bottomInset - (offset + viewportHeight)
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

private struct FocusScrollCoverageSinkKey: EnvironmentKey {
    static let defaultValue: (FocusScrollEdgeCoverage) -> Void = { _ in }
}
extension EnvironmentValues {
    var focusScrollCoverageSink: (FocusScrollEdgeCoverage) -> Void {
        get { self[FocusScrollCoverageSinkKey.self] }
        set { self[FocusScrollCoverageSinkKey.self] = newValue }
    }
}

struct FocusScrollCoverageObserver: ViewModifier {
    let onChange: (FocusScrollEdgeCoverage) -> Void

    @ViewBuilder
    func body(content: Content) -> some View {
        if #available(iOS 18.0, *) {
            content.onScrollGeometryChange(for: FocusScrollEdgeCoverage.self) { geometry in
                FocusScrollEdgeCoverage.resolve(offset: geometry.contentOffset.y,
                                                contentHeight: geometry.contentSize.height,
                                                viewportHeight: geometry.containerSize.height,
                                                topInset: geometry.contentInsets.top,
                                                bottomInset: geometry.contentInsets.bottom)
            } action: { _, coverage in
                onChange(coverage)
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
    @ViewBuilder
    func body(content: Content) -> some View {
        if margins.top > 0 || margins.bottom > 0 {
            content.contentMargins(.vertical, EdgeInsets(top: margins.top, leading: 0,
                                                         bottom: margins.bottom, trailing: 0),
                                   for: .scrollContent)
                .modifier(FocusScrollCoverageObserver(onChange: onCoverage))
        } else {
            content
        }
    }
}
extension View {
    func focusMainScrollMargins() -> some View { modifier(FocusMainScrollMargins()) }
}

/// Fixed, layered backdrop blur above real scrolling content. Unlike a
/// viewport mask, it does not erase or cut off the rows; the title and
/// tab controls are separate sharp foreground layers.
struct FocusFloatingChromeFrost: View {
    let top: Bool
    let coverage: CGFloat

    init(top: Bool, coverage: CGFloat = 1) {
        self.top = top
        self.coverage = coverage
    }
    @Environment(\.accessibilityReduceTransparency) private var reduceTransparency
    @Environment(\.colorScheme) private var scheme
    private var edge: UnitPoint { top ? .top : .bottom }
    private var inner: UnitPoint { top ? .bottom : .top }

    var body: some View {
        ZStack {
            if coverage <= 0 {
                Color.clear
            } else if reduceTransparency {
                Rectangle().fill(scheme == .dark ? Color.black : Color.white)
                    .mask(LinearGradient(colors: [.black, .black, .clear],
                                         startPoint: edge, endPoint: inner))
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
        .opacity(Double(min(1, max(0, coverage))))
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

/// A single connected filled path for the actual card, expanding button
/// lobes and the intervening necks. Boolean union removes the internal seams
/// between the overlapped paths so light glass shows one continuous contour.
struct FocusSwipeFusionShape: Shape {
    let layout: LiquidSwipeGeometry
    let pull: CGFloat

    func path(in rect: CGRect) -> Path {
        let fraction = layout.fraction(pull)
        let cardWidth = layout.cardWidth(pull)
        let width = layout.actionWidth(pull)
        let height = layout.actionHeight(pull)
        let gap = layout.gap * fraction
        let strength = layout.bridgeStrength(pull)
        let overlap = layout.bridgeOverlap(pull)
        let card = CGRect(x: rect.minX, y: rect.minY, width: cardWidth, height: rect.height)
        var merged = RoundedRectangle(cornerRadius: layout.cornerRadius, style: .continuous).path(in: card)
        guard fraction > 0, width > 0, height > 0 else { return merged }
        let radius = layout.buttonRadius * fraction
        for index in 0..<Int(layout.count) {
            let seamX = rect.minX + cardWidth + CGFloat(index) * (width + gap)
            let lobe = CGRect(x: seamX + gap, y: rect.midY - height / 2,
                              width: width, height: height)
            let rounded = RoundedRectangle(cornerRadius: radius, style: .continuous).path(in: lobe)
            if strength > 0.001 && overlap > 0 {
                let neck = CGRect(x: seamX - overlap, y: rect.midY - height / 2,
                                  width: gap + overlap * 2, height: height)
                let connection = FocusGooeyBridge(strength: strength).path(in: neck)
                merged = merged.union(connection)
            }
            merged = merged.union(rounded)
        }
        return merged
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
