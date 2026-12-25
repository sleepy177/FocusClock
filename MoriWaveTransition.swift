import SwiftUI
import QuartzCore

/// UI lifecycle is separate from the Metal renderer's sampled expansion.
/// A close tap can reverse a visible opening or dismiss a not-yet-revealed
/// surface immediately, without starting a second travelling renderer.
enum MoriSpaceTransitionDirection: Equatable {
    case opening, closing
}

enum MoriSpaceCloseAction: Equatable {
    case ignore, dismissUnrevealed, reverseVisible, animateReturn

    static func resolve(presented: Bool, direction: MoriSpaceTransitionDirection?,
                        travellingVisible: Bool, reduceMotion: Bool) -> Self {
        guard presented, direction != .closing else { return .ignore }
        if reduceMotion { return .dismissUnrevealed }
        if direction == .opening {
            return travellingVisible ? .reverseVisible : .dismissUnrevealed
        }
        return .animateReturn
    }
}


/// Native Libraries.dev centre wave. The upstream renderer only samples
/// SwiftUI rasterizable views. Keep live Metal and the actual glass controls
/// out of its sampled layers; reveal them with the same wave-front radius.
enum MoriWaveDesign {
    static var style: DistortionWaveStyle {
        var s = DistortionWaveStyle.center
        s.palette = .mono
        s.anticipation = 0.15
        s.travel = 1.65
        s.returnSpeed = 1.25
        s.particleLife = 1.00
        s.linger = -0.18
        s.rimFade = 0.85
        s.hairlineLinger = 0
        s.hairlineFade = 0.78
        s.gatherGlow = 0.90
        s.gatherDots = 0.85
        s.strength = 0.95
        s.rimStrength = 0.60
        s.particleCount = 160
        s.particleSize = 2.1
        s.lead = 48
        s.tail = 160
        s.swell = 18
        s.cornerRadius = 38
        return s
    }
    static var duration: Double { style.duration }
    // Reserve the complete return wave plus bounded renderer preparation,
    // endpoint and keyboard layout time. Only a stuck close uses this.
    static var closeWatchdogDuration: Double {
        max(3.0, duration / style.returnSpeed + 2.4)
    }
}

/// Convert an actual window-space renderer frame exactly once, relative to
/// the corresponding full-screen overlay or mask viewport.
enum MoriWaveGeometry {
    static func localFrame(_ windowFrame: CGRect, in windowViewport: CGRect) -> CGRect {
        windowFrame.offsetBy(dx: -windowViewport.minX, dy: -windowViewport.minY)
    }
}

/// The mask and the upstream Metal lens share their coordinate system and
/// authored front. At either endpoint the live view is completely hidden or
/// visible, with no material snapshot or duplicate interactive controls.
struct MoriWaveMask: View, Animatable {
    var progress: Double
    let source: CGRect
    var style: DistortionWaveStyle = MoriWaveDesign.style
    var animatableData: Double {
        get { progress }
        set { progress = newValue }
    }
    var body: some View {
        GeometryReader { geo in
            let p = min(1, max(0, progress))
            let localSource = MoriWaveGeometry.localFrame(source, in: geo.frame(in: .global))
            let front = WaveFront(progress: p, source: localSource, size: geo.size, style: style)
            let radius = max(1, front.radius)
            if p >= 0.999 || front.hasCleared {
                Color.white
            } else if !front.launched {
                Color.clear
            } else {
                RadialGradient(
                    stops: [
                        .init(color: .white, location: 0),
                        .init(color: .white, location: max(0, (radius - 28) / (radius + 28))),
                        .init(color: .clear, location: 1)
                    ],
                    center: UnitPoint(x: front.origin.x / max(1, geo.size.width),
                                      y: front.origin.y / max(1, geo.size.height)),
                    startRadius: 0, endRadius: radius + 28
                )
                .layerEffect(ShaderLibrary.default.waveLens(
                    .floatArray(front.packed),
                    .float(style.amplitude),
                    .float(style.lensWidth),
                    .float(0), .float(-1)
                ), maxSampleOffset: CGSize(width: 40, height: 40))
            }
        }
    }
}

/// Reveal complete, live foreground components only when the physical
/// particle front reaches their portion of the page. No clipping mask is
/// applied to text, controls or scrolling content. Reverse uses the exact
/// same curve, with the real hero rendered separately.
struct MoriComponentReveal: AnimatableModifier {
    var progress: Double
    let start: Double
    let end: Double
    let travel: CGFloat

    var animatableData: Double {
        get { progress }
        set { progress = newValue }
    }

    static func fraction(progress: Double, start: Double, end: Double) -> Double {
        let x = min(1, max(0, (progress - start) / max(0.001, end - start)))
        return x * x * (3 - 2 * x)
    }

    func body(content: Content) -> some View {
        let visible = Self.fraction(progress: progress, start: start, end: end)
        return content
            .opacity(visible)
            .offset(y: travel * CGFloat(1 - visible))
    }
}

/// Use the actual MIT DistortionWavesKit renderer for its animated lens,
/// gravity, wave band, rim and sparks. Live app layers are masked separately:
/// passing MTKView or UIVisualEffectView to layerEffect causes blank frames.
struct MoriWaveOverlay: View, Animatable {
    var progress: Double
    let source: CGRect
    var animatableData: Double {
        get { progress }
        set { progress = newValue }
    }
    var body: some View {
        DistortionWave(
            isRevealed: false,
            source: source,
            style: MoriWaveDesign.style,
            scrub: min(1, max(0, progress))
        ) {
            Color.clear
        } revealed: {
            Color.clear
        }
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }
}


// The same MIT wave-front/lens is used for Dock changes, but tuned for
// everyday navigation: short duration, low swell, no distracting particles.
enum FocusDockWaveDesign {
    static var style: DistortionWaveStyle {
        var style = DistortionWaveStyle.center
        style.anticipation = 0.025
        style.travel = 0.48
        style.linger = 0
        style.rimFade = 0.48
        style.hairlineLinger = 0
        style.hairlineFade = 0.48
        style.particleLife = 0.48
        style.amplitude = 8
        style.lensWidth = 76
        style.particleCount = 0
        style.gatherDots = 0
        style.gatherGlow = 0
        style.palette = .mono
        return style
    }
    static var duration: Double { style.duration }
}

// The whole new page carries the same opaque theme canvas; only the new
// region is geometrically clipped. An outgoing page is never erased where
// the incoming page has partial alpha (which otherwise creates a visible hole).
// Keep a real native page hierarchy, with no bitmap shader between a List
// or native glass and the system compositor.
struct FocusDockRevealShape: Shape {
    let progress: Double
    let anchorX: CGFloat

    func path(in rect: CGRect) -> Path {
        if progress >= 0.999 { return Path(rect) }
        if progress <= 0.001 { return Path() }
        let source = CGRect(x: rect.width * anchorX - 12, y: rect.height - 8, width: 24, height: 24)
        let front = WaveFront(progress: progress, source: source, size: rect.size,
                              style: FocusDockWaveDesign.style)
        if front.hasCleared { return Path(rect) }
        guard front.launched else { return Path() }
        let radius = max(0, front.radius)
        var result = Path()
        for i in 0...96 {
            let theta = Double(i) * 2 * .pi / 96
            let bend = front.swell * (0.62 * sin(2 * theta + front.time * 1.1) +
                                      0.38 * sin(3 * theta - front.time * 1.5 + 1.7))
            let r = max(0, radius - bend)
            let point = CGPoint(x: rect.minX + front.origin.x + CGFloat(r * cos(theta)),
                                y: rect.minY + front.origin.y + CGFloat(r * sin(theta)))
            if i == 0 { result.move(to: point) } else { result.addLine(to: point) }
        }
        result.closeSubpath()
        return result
    }
}

/// One window-space wave drives the optical surface of the live theme
/// backdrop and each rasterizable health tile. At rest the original material
/// is drawn unmodified. Native controls and the same Metal orb stay separate.
struct MoriPortalOptics: AnimatableModifier {
    var progress: Double
    let source: CGRect
    let viewport: CGRect
    var animatableData: Double {
        get { progress }
        set { progress = newValue }
    }

    func body(content: Content) -> some View {
        let p = min(1, max(0, progress))
        let origin = MoriWaveGeometry.localFrame(source, in: viewport)
        let front = WaveFront(progress: p, source: origin, size: viewport.size, style: MoriWaveDesign.style)
        return content.visualEffect { effect, geometry in
            let localFrame = geometry.frame(in: .global)
            let localOrigin = CGPoint(x: front.origin.x + viewport.minX - localFrame.minX,
                                      y: front.origin.y + viewport.minY - localFrame.minY)
            return effect.layerEffect(ShaderLibrary.default.moriPortalLens(
                .float2(localOrigin), .float(Float(front.radius)),
                .float(Float(min(1, max(0, front.energy + front.gravity / 35)))),
                .float(Float(p)), .boundingRect),
                maxSampleOffset: CGSize(width: 42, height: 42),
                isEnabled: p > 0.001 && p < 0.999 && viewport.width > 0 && source.width > 0)
        }
    }
}
