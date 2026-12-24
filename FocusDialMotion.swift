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

/// The original simple frosted circle; digits and status convey the timer.
/// No track, arc or start/stop line effects compete with the clock.
struct FocusDialVisual: View {
    let progress: Double
    let running: Bool
    let accent: Color
    let scheme: ColorScheme

    var body: some View {
        Circle().fill(.ultraThinMaterial)
            .overlay(Circle().fill((scheme == .dark ? Color.black : Color.white).opacity(0.32)))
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
