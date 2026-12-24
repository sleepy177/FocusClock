import SwiftUI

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
    var animatableData: Double {
        get { progress }
        set { progress = newValue }
    }
    var body: some View {
        GeometryReader { geo in
            let p = min(1, max(0, progress))
            let localSource = MoriWaveGeometry.localFrame(source, in: geo.frame(in: .global))
            let front = WaveFront(progress: p, source: localSource, size: geo.size, style: MoriWaveDesign.style)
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
                    .float(MoriWaveDesign.style.amplitude),
                    .float(MoriWaveDesign.style.lensWidth),
                    .float(0), .float(-1)
                ), maxSampleOffset: CGSize(width: 40, height: 40))
            }
        }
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
