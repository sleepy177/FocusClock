import SwiftUI
import QuartzCore
import CoreGraphics

/// Rounded perimeter measured in normalized arc length. A touch is projected
/// to the nearest edge, not a fixed animation start or a bounding-box angle.
struct FocusBeamGeometry {
    let size: CGSize
    let radius: CGFloat
    private var w: CGFloat { max(1, size.width - 2) }
    private var h: CGFloat { max(1, size.height - 2) }
    private var r: CGFloat { min(max(0.5, radius - 1), min(w, h) / 2) }
    private var horizontal: CGFloat { max(0, w - 2 * r) }
    private var vertical: CGFloat { max(0, h - 2 * r) }
    private var arc: CGFloat { .pi * r / 2 }
    var perimeter: CGFloat { 2 * horizontal + 2 * vertical + 4 * arc }

    func point(at raw: CGFloat) -> CGPoint {
        let wrapped = raw - floor(raw)
        var d = wrapped * perimeter
        let p: CGPoint
        func curve(_ center: CGPoint, _ angle: CGFloat, _ distance: CGFloat) -> CGPoint {
            let a = angle + distance / r
            return CGPoint(x: center.x + r * cos(a), y: center.y + r * sin(a))
        }
        if d < horizontal {
            p = CGPoint(x: r + d, y: 0)
        } else {
            d -= horizontal
            if d < arc { p = curve(CGPoint(x: w - r, y: r), -.pi / 2, d) }
            else {
                d -= arc
                if d < vertical { p = CGPoint(x: w, y: r + d) }
                else {
                    d -= vertical
                    if d < arc { p = curve(CGPoint(x: w - r, y: h - r), 0, d) }
                    else {
                        d -= arc
                        if d < horizontal { p = CGPoint(x: w - r - d, y: h) }
                        else {
                            d -= horizontal
                            if d < arc { p = curve(CGPoint(x: r, y: h - r), .pi / 2, d) }
                            else {
                                d -= arc
                                if d < vertical { p = CGPoint(x: 0, y: h - r - d) }
                                else { p = curve(CGPoint(x: r, y: r), .pi, d - vertical) }
                            }
                        }
                    }
                }
            }
        }
        return CGPoint(x: p.x + 1, y: p.y + 1)
    }

    func nearestFraction(to touch: CGPoint) -> CGFloat {
        let count = 192
        var best: CGFloat = .greatestFiniteMagnitude
        var result: CGFloat = 0
        for index in 0..<count {
            let from = CGFloat(index) / CGFloat(count)
            let a = point(at: from)
            let b = point(at: CGFloat(index + 1) / CGFloat(count))
            let dx = b.x - a.x, dy = b.y - a.y
            let length = dx * dx + dy * dy
            let u = length > 0 ? min(1, max(0, ((touch.x - a.x) * dx + (touch.y - a.y) * dy) / length)) : 0
            let error = hypot(touch.x - a.x - u * dx, touch.y - a.y - u * dy)
            if error < best {
                best = error
                result = (CGFloat(index) + u) / CGFloat(count)
            }
        }
        return result - floor(result)
    }

    static func circularDistance(_ a: CGFloat, _ b: CGFloat) -> CGFloat {
        let d = abs(a - b).truncatingRemainder(dividingBy: 1)
        return min(d, 1 - d)
    }
}

struct FocusBeamPhase {
    let progress: Double
    var coverage: CGFloat {
        let u = min(1, max(0, progress / 0.62))
        return CGFloat(0.008 + 0.492 * (u * u * (3 - 2 * u)))
    }
    var opacity: Double {
        let u = min(1, max(0, (progress - 0.66) / 0.34))
        return 1 - u * u * (3 - 2 * u)
    }
}

/// An original native adaptation of the reference border-beam idea:
/// spread both ways from the touch, then fade. Only the boundary animates.
private struct FocusTapBeam: ViewModifier {
    var cornerRadius: CGFloat?
    var accent: Color
    var colorful: Bool
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var measuredSize: CGSize = .zero
    @State private var pulse: Pulse?
    @State private var clearTask: Task<Void, Never>?

    private struct Pulse {
        let id = UUID()
        let origin: CGFloat
        let started: CFTimeInterval
        let duration: Double
    }

    func body(content: Content) -> some View {
        content
            .background {
                GeometryReader { proxy in
                    Color.clear
                        .onAppear { measuredSize = proxy.size }
                        .onChange(of: proxy.size) { _, size in measuredSize = size }
                }
            }
            .overlay {
                if let pulse {
                    TimelineView(.animation(minimumInterval: 1.0 / 60.0)) { _ in
                        Canvas { context, size in
                            guard size.width > 3, size.height > 3 else { return }
                            let geometry = FocusBeamGeometry(size: size, radius: cornerRadius ?? min(size.width, size.height) / 2)
                            let progress = min(1, max(0, (CACurrentMediaTime() - pulse.started) / pulse.duration))
                            let phase = FocusBeamPhase(progress: progress)
                            let coverage = reduceMotion ? 0.5 : phase.coverage
                            let opacity = phase.opacity
                            let count = 128
                            for index in 0..<count {
                                let f = CGFloat(index) / CGFloat(count)
                                let distance = FocusBeamGeometry.circularDistance(f + 0.5 / CGFloat(count), pulse.origin)
                                guard distance <= coverage + 0.015 else { continue }
                                let edge = min(1, max(0, (coverage + 0.015 - distance) / 0.025))
                                let alpha = opacity * Double(edge)
                                guard alpha > 0.001 else { continue }
                                var line = Path()
                                line.move(to: geometry.point(at: f))
                                // A tiny overlap keeps the joins seamless.
                                line.addLine(to: geometry.point(at: CGFloat(index + 1) / CGFloat(count) + 0.0009))
                                let hue = (0.53 + Double(f - pulse.origin) + progress * 0.08).truncatingRemainder(dividingBy: 1)
                                let tint = colorful && !reduceMotion
                                    ? Color(hue: hue < 0 ? hue + 1 : hue, saturation: 0.75, brightness: 1)
                                    : accent
                                context.stroke(line, with: .color(tint.opacity(alpha * 0.14)), style: StrokeStyle(lineWidth: 5, lineCap: .round))
                                context.stroke(line, with: .color(tint.opacity(alpha * 0.92)), style: StrokeStyle(lineWidth: 1.7, lineCap: .round))
                            }
                        }
                    }
                    .allowsHitTesting(false)
                    .accessibilityHidden(true)
                }
            }
            .simultaneousGesture(
                SpatialTapGesture(coordinateSpace: .local).onEnded { value in
                    guard measuredSize.width > 3, measuredSize.height > 3 else { return }
                    let geometry = FocusBeamGeometry(size: measuredSize,
                        radius: cornerRadius ?? min(measuredSize.width, measuredSize.height) / 2)
                    let newPulse = Pulse(origin: geometry.nearestFraction(to: value.location),
                        started: CACurrentMediaTime(), duration: reduceMotion ? 0.22 : 0.95)
                    clearTask?.cancel()
                    pulse = newPulse
                    clearTask = Task { @MainActor in
                        try? await Task.sleep(for: .seconds(newPulse.duration))
                        guard !Task.isCancelled, pulse?.id == newPulse.id else { return }
                        pulse = nil
                    }
                }
            )
            .onDisappear { clearTask?.cancel(); pulse = nil }
    }
}

extension View {
    func focusTapBeam(cornerRadius: CGFloat? = nil, accent: Color, colorful: Bool = false) -> some View {
        modifier(FocusTapBeam(cornerRadius: cornerRadius, accent: accent, colorful: colorful))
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

/// Small concave necks for the frosted (pre-native-glass) surface. They live
/// behind the controls, leaving their hit regions, icons and text untouched.
struct FocusGooeyBridge: Shape {
    var gap: CGFloat
    var height: CGFloat
    var strength: CGFloat
    var animatableData: AnimatablePair<CGFloat, CGFloat> {
        get { AnimatablePair(gap, strength) }
        set { gap = newValue.first; strength = newValue.second }
    }
    func path(in rect: CGRect) -> Path {
        let x = rect.midX, y = rect.midY
        let halfWidth = max(0, gap / 2 + 3)
        let neck = min(height * 0.18, height * 0.18 * max(0, strength))
        guard neck > 0.5 else { return Path() }
        var path = Path()
        path.move(to: CGPoint(x: x - halfWidth, y: y - neck * 1.6))
        path.addQuadCurve(to: CGPoint(x: x + halfWidth, y: y - neck * 1.6), control: CGPoint(x: x, y: y + neck * 0.5))
        path.addLine(to: CGPoint(x: x + halfWidth, y: y + neck * 1.6))
        path.addQuadCurve(to: CGPoint(x: x - halfWidth, y: y + neck * 1.6), control: CGPoint(x: x, y: y - neck * 0.5))
        path.closeSubpath()
        return path
    }
}

/// Transient glass reflection from the actual touch location. It never intercepts
/// touches, holds no permanent rendering loop, and leaves the existing beam intact.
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
