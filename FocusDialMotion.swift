import SwiftUI

enum FocusDialGeometry {
    static func fraction(_ raw: Double) -> Double {
        raw.isFinite ? min(1, max(0, raw)) : 0
    }

    // Reset, changing mode, and the hour rollover must never draw a lap.
    static func animatesTick(_ progress: Double, running: Bool, reduceMotion: Bool) -> Bool {
        running && !reduceMotion && progress > 0 && progress < 1
    }
}

/// The original theme-colored timer ring: one track and its elapsed portion
/// share the same centerline. No additional line or start/end decoration.
struct FocusDialVisual: View {
    let progress: Double
    let running: Bool
    let accent: Color
    let scheme: ColorScheme

    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        let value = FocusDialGeometry.fraction(progress)
        let smooth = FocusDialGeometry.animatesTick(value, running: running, reduceMotion: reduceMotion)
        ZStack {
            Circle().fill(.ultraThinMaterial)
                .overlay(Circle().fill((scheme == .dark ? Color.black : Color.white).opacity(0.32)))
            Circle().stroke(accent.opacity(0.18), lineWidth: 14)
            Circle().trim(from: 0, to: CGFloat(value))
                .stroke(accent, style: StrokeStyle(lineWidth: 14, lineCap: .round))
                .rotationEffect(.degrees(-90))
                .opacity(value > 0 ? 1 : 0)
                .animation(smooth ? .easeInOut(duration: 0.35) : nil, value: value)
        }
        .padding(7)
        .allowsHitTesting(false)
        .accessibilityHidden(true)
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
