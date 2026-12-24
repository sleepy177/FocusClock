import SwiftUI
import QuartzCore

// Geometry is shared by the displayed progress arc and the transient light
// waves, so the optical endpoint cannot drift away from the timer.
enum FocusDialGeometry {
    static func fraction(_ raw: Double) -> Double {
        raw.isFinite ? min(1, max(0, raw)) : 0
    }

    static func point(in size: CGSize, radius: CGFloat, fraction: Double) -> CGPoint {
        let safeRadius = min(max(0, radius), max(0, min(size.width, size.height) / 2))
        let angle = (fraction.isFinite ? fraction : 0) * 2 * Double.pi - Double.pi / 2
        return CGPoint(x: size.width / 2 + safeRadius * CGFloat(cos(angle)),
                       y: size.height / 2 + safeRadius * CGFloat(sin(angle)))
    }
}

enum FocusDialPhase: Equatable {
    case ready, focusing, paused, resting

    var isEnergized: Bool { self == .focusing || self == .resting }
}

/// A single, bounded motion. Start/resume expands from the timer endpoint;
/// pause/return draws the two light fronts back to that same endpoint.
struct FocusDialWave {
    let progress: Double
    let expanding: Bool

    private var t: Double { FocusDialGeometry.fraction(progress) }
    var distance: Double {
        let eased = t * t * (3 - 2 * t)
        return 0.5 * (expanding ? eased : 1 - eased)
    }
    var opacity: Double {
        let rise = min(1, t / 0.14)
        let fade = max(0, min(1, (1 - t) / 0.34))
        return rise * fade
    }
    var radialInset: CGFloat {
        // No line moves beyond the dial boundary.
        CGFloat( expanding ? 7 - 5 * t : 2 + 5 * t )
    }
}

struct FocusDialVisual: View {
    let progress: Double
    let phase: FocusDialPhase
    let accent: Color
    let scheme: ColorScheme
    let visible: Bool

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.scenePhase) private var scenePhase
    @State private var pulse: Pulse?
    @State private var clearTask: Task<Void, Never>?

    private struct Pulse {
        let id = UUID()
        let started: CFTimeInterval
        let origin: Double
        let expanding: Bool
    }
    private let duration = 0.76
    private var mayAnimate: Bool { visible && scenePhase == .active && !reduceMotion }

    var body: some View {
        ZStack {
            Circle().fill(.ultraThinMaterial)
                .overlay(Circle().fill((scheme == .dark ? Color.black : .white).opacity(0.32)))
            // This lighting is fixed relative to the surface, not a looping
            // texture. The central label is always clear.
            Circle().fill(LinearGradient(colors: [
                .white.opacity(scheme == .dark ? 0.09 : 0.36),
                .clear, .black.opacity(scheme == .dark ? 0.12 : 0.025)
            ], startPoint: .topLeading, endPoint: .bottomTrailing))
            Circle().strokeBorder(.white.opacity(scheme == .dark ? 0.13 : 0.56), lineWidth: 0.8)
            Circle().strokeBorder(Color.primary.opacity(0.065), lineWidth: 1).padding(20)

            FocusDialArc(progress: FocusDialGeometry.fraction(progress),
                         phase: phase, accent: accent, scheme: scheme)
                .animation(reduceMotion ? nil : .easeInOut(duration: 0.34), value: progress)
                .animation(reduceMotion ? nil : .easeInOut(duration: 0.24), value: phase)

            if let pulse, mayAnimate {
                TimelineView(.animation(minimumInterval: 1.0 / 60)) { _ in
                    Canvas { context, size in
                        let elapsed = max(0, CACurrentMediaTime() - pulse.started)
                        let wave = FocusDialWave(progress: elapsed / duration, expanding: pulse.expanding)
                        let radius = max(0, min(size.width, size.height) / 2 - 8)
                        guard radius > 12, wave.opacity > 0.001 else { return }
                        // Paired caustic lines: at most four short paths per
                        // frame; no allocation of texture or particle buffers.
                        for direction in [-1.0, 1.0] {
                            for layer in 0..<2 {
                                let trailing = min(wave.distance, 0.105 - Double(layer) * 0.040)
                                guard trailing > 0.0001 else { continue }
                                var path = Path()
                                let r = radius - wave.radialInset - CGFloat(layer) * 5
                                for index in 0...24 {
                                    let u = Double(index) / 24
                                    let fraction = pulse.origin + direction * (wave.distance - trailing * (1-u))
                                    let point = FocusDialGeometry.point(in: size, radius: r, fraction: fraction)
                                    if index == 0 { path.move(to: point) } else { path.addLine(to: point) }
                                }
                                context.stroke(path,
                                    with: .color((layer == 0 ? accent : .white).opacity(wave.opacity * (layer == 0 ? 0.90 : 0.58))),
                                    style: StrokeStyle(lineWidth: layer == 0 ? 2.6 : 1.1, lineCap: .round))
                            }
                        }
                    }
                }
            }
        }
        .allowsHitTesting(false)
        .accessibilityHidden(true)
        .onChange(of: phase) { _, new in
            guard mayAnimate else { stopPulse(); return }
            clearTask?.cancel()
            let next = Pulse(started: CACurrentMediaTime(),
                             origin: FocusDialGeometry.fraction(progress),
                             expanding: new.isEnergized)
            pulse = next
            clearTask = Task { @MainActor in
                try? await Task.sleep(nanoseconds: UInt64((duration + 0.04) * 1_000_000_000))
                guard !Task.isCancelled, pulse?.id == next.id else { return }
                pulse = nil
                clearTask = nil
            }
        }
        .onChange(of: mayAnimate) { _, allowed in if !allowed { stopPulse() } }
        .onDisappear { stopPulse() }
    }

    private func stopPulse() {
        clearTask?.cancel()
        clearTask = nil
        pulse = nil
    }
}

/// Animatable progress and cap use the exact same interpolated fraction;
/// independent animations cannot cause the cap to lead or lag the arc.
private struct FocusDialArc: View, Animatable {
    var progress: Double
    let phase: FocusDialPhase
    let accent: Color
    let scheme: ColorScheme

    var animatableData: Double {
        get { progress }
        set { progress = newValue }
    }

    var body: some View {
        GeometryReader { proxy in
            let value = FocusDialGeometry.fraction(progress)
            let radius = max(0, min(proxy.size.width, proxy.size.height) / 2 - 8)
            let cap = FocusDialGeometry.point(in: proxy.size, radius: radius, fraction: value)
            ZStack {
                Circle().stroke(accent.opacity(scheme == .dark ? 0.16 : 0.11), lineWidth: 14).padding(8)
                if value > 0 {
                    Circle().trim(from: 0, to: CGFloat(value))
                        .stroke(AngularGradient(colors: [accent.opacity(0.76), accent, accent, accent.opacity(0.76)],
                                                center: .center),
                                style: StrokeStyle(lineWidth: 13, lineCap: .round))
                        .rotationEffect(.degrees(-90))
                        .padding(8)
                        .opacity(phase == .paused ? 0.60 : 1)
                    Circle().trim(from: 0, to: CGFloat(value))
                        .stroke(.white.opacity(scheme == .dark ? 0.16 : 0.23),
                                style: StrokeStyle(lineWidth: 1.1, lineCap: .round))
                        .rotationEffect(.degrees(-90))
                        .padding(8)
                    if phase != .ready || value < 0.9999 {
                        Circle().fill(accent)
                            .overlay(Circle().strokeBorder(.white.opacity(0.72), lineWidth: 1.5))
                            .frame(width: 12, height: 12)
                            .position(cap)
                            .opacity(phase == .paused ? 0.70 : 1)
                    }
                }
            }
        }
    }
}

/// Shared chart material: interpolate the normalized fraction (not just raw
/// minutes, because the denominator can change too). Empty data stays empty.
struct FocusInsightBar: View {
    enum Direction: Equatable { case horizontal, vertical }
    let ratio: Double
    let direction: Direction
    let tint: Color
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var revealed = false

    var body: some View {
        let fraction = revealed || reduceMotion ? FocusDialGeometry.fraction(ratio) : 0
        GeometryReader { proxy in
            let length = direction == .horizontal ? proxy.size.width : proxy.size.height
            let fillLength = CGFloat(fraction) * length
            ZStack(alignment: direction == .horizontal ? .leading : .bottom) {
                Capsule().fill(Color.primary.opacity(0.06))
                Capsule().fill(LinearGradient(colors: [tint.opacity(0.78), tint],
                    startPoint: direction == .horizontal ? .leading : .bottom,
                    endPoint: direction == .horizontal ? .trailing : .top))
                    .frame(width: direction == .horizontal ? fillLength : proxy.size.width,
                           height: direction == .horizontal ? proxy.size.height : fillLength)
                    .opacity(fraction > 0 ? 1 : 0)
            }
        }
        .clipShape(Capsule())
        .animation(reduceMotion ? nil : .easeInOut(duration: 0.42), value: fraction)
        .onAppear {
            revealed = true
        }
        .accessibilityHidden(true)
    }
}
