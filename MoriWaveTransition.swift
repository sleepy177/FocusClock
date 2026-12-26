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
        // Refraction, broad spectral wake and the reveal share one reversible front.
        s.palette = DistortionWavePalette(
            colors: [DistortionWaveColor(255, 78, 160), DistortionWaveColor(255, 165, 52),
                     DistortionWaveColor(255, 248, 92), DistortionWaveColor(73, 250, 255),
                     DistortionWaveColor(226, 139, 255)],
            ahead: DistortionWaveColor(189, 74, 255),
            behind: DistortionWaveColor(255, 87, 141)
        )
        s.anticipation = 0.08
        s.travel = 1.30
        s.returnSpeed = 1.20
        s.particleLife = 0.92 // authored optical duration; particleCount is zero
        s.linger = -0.10
        s.rimFade = 0.62
        s.hairlineLinger = 0
        s.hairlineFade = 0.45
        s.hairlineOpacity = 0
        s.hairlineWhite = 0
        s.gatherGlow = 0.18
        s.gatherDots = 0
        s.strength = 0.44
        s.rimStrength = 0.32
        s.rimPulse = 0.10
        s.rimWidth = 28
        s.particleCount = 0
        s.lead = 74
        s.tail = 132
        s.swell = 12
        s.amplitude = 21
        s.lensWidth = 82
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
                        .init(color: .white, location: max(0, (radius - 38) / (radius + 38))),
                        .init(color: .clear, location: 1)
                    ],
                    center: UnitPoint(x: front.origin.x / max(1, geo.size.width),
                                      y: front.origin.y / max(1, geo.size.height)),
                    startRadius: 0, endRadius: radius + 38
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

/// Reveal complete, live foreground components only when the optical
/// wave front reaches their portion of the page. No clipping mask is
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
/// a wide optical arc, restrained refraction and rim, without emitted sparks.
/// Live app layers are revealed separately:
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
        .overlay {
            GeometryReader { geo in
                let p = min(1, max(0, progress))
                let front = WaveFront(progress: p, source: source, size: geo.size, style: MoriWaveDesign.style)
                let span = min(235, max(96, min(geo.size.width, geo.size.height) * 0.43))
                if p > 0 && p < 1 && front.launched {
                    Rectangle().fill(Color.white)
                        .colorEffect(ShaderLibrary.default.moriPrismFront(
                            .float2(front.origin), .float(Float(front.radius)),
                            .float(Float(span)), .float(Float(p))))
                }
            }
        }
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }
}


// Main Dock pages switch directly by owner direction. Mori's distinct
// optical portal below is retained, as are the native task/date transitions.

/// One window-space wave drives the optical surface of the live theme
/// backdrop and each rasterizable health tile. At rest the original material
/// is drawn unmodified. Native controls and the same Metal orb stay separate.
struct MoriPortalOptics: AnimatableModifier {
    var progress: Double
    let source: CGRect
    let viewport: CGRect
    var transparentTile: Bool = false
    var animatableData: Double {
        get { progress }
        set { progress = newValue }
    }

    func body(content: Content) -> some View {
        let p = min(1, max(0, progress))
        let origin = MoriWaveGeometry.localFrame(source, in: viewport)
        let front = WaveFront(progress: p, source: origin, size: viewport.size, style: MoriWaveDesign.style)
        // A finite tile must supply real transparent overscan before the
        // refraction samples it. Sampling a clamped opaque edge on a rounded
        // tile repeats its dark pixels and turns the corner into a block.
        // The full wallpaper is intentionally opaque and needs no tile pad.
        let pad = transparentTile ? FocusMoriPortalSampling.tileOverscan : 0
        return content
            .compositingGroup()
            .padding(pad)
            .visualEffect { effect, geometry in
            let localFrame = geometry.frame(in: .global)
            let localOrigin = CGPoint(x: front.origin.x + viewport.minX - localFrame.minX,
                                      y: front.origin.y + viewport.minY - localFrame.minY)
            return effect.layerEffect(ShaderLibrary.default.moriPortalLens(
                .float2(localOrigin), .float(Float(front.radius)),
                .float(Float(min(1, max(0, front.energy + front.gravity / 35)))),
                .float(Float(p)), .float(transparentTile ? 1 : 0), .boundingRect),
                maxSampleOffset: CGSize(width: FocusMoriPortalSampling.sampleBudget, height: FocusMoriPortalSampling.sampleBudget),
                isEnabled: p > 0.001 && p < 0.999 && viewport.width > 0 && source.width > 0)
            }
            .padding(-pad)
    }
}
