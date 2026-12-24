import SwiftUI
import MetalKit
import QuartzCore

/// Shared epoch keeps the source card and full-screen transition renderer on
/// the same particle phase, avoiding a visible reset when the overlay appears.
private enum MoriParticleClock {
    static let epoch = CACurrentMediaTime()
}

/// Frame-clock transition shared by the fullscreen Metal bloom and return.
struct MoriExpansionMotion {
    private(set) var target: Float
    private var origin: Float
    private var beganAt: CFTimeInterval
    private var duration: CFTimeInterval = 0

    init(initial: Float = 0, now: CFTimeInterval = 0) {
        target = initial
        origin = initial
        beganAt = now
    }

    func value(at now: CFTimeInterval) -> Float {
        guard duration > 0 else { return target }
        let progress = Float(min(1, max(0, (now - beganAt) / duration)))
        let eased = progress * progress * (3 - 2 * progress)
        return origin + (target - origin) * eased
    }

    mutating func retarget(_ next: Float, at now: CFTimeInterval, reduceMotion: Bool = false, transitionDuration: CFTimeInterval? = nil) {
        let next = min(Float(1), max(Float(0), next))
        guard next != target else { return }
        origin = value(at: now)
        target = next
        beganAt = now
        duration = reduceMotion ? 0 : max(0, transitionDuration ?? (next > origin ? 0.92 : 0.86))
    }
}

/// A severely delayed drawable must not jump from the source orb directly to
/// the target. Normal 60/30-Hz rendering follows the authored time curve;
/// a slow frame advances by at most one tenth of the life-cycle.
struct MoriPresentedExpansion {
    private(set) var value: Float = 0
    mutating func reset(_ value: Float) { self.value = min(1, max(0, value)) }
    mutating func advance(toward desired: Float, reducedMotion: Bool = false) -> Float {
        let target = min(1, max(0, desired))
        value = reducedMotion ? target : value + min(0.10, max(-0.10, target - value))
        return value
    }
}

/// Native Metal morph engine: one continuously rendered particle surface
/// owns idle, thinking, response, and fullscreen entrance/return motion.
struct MoriParticleView: UIViewRepresentable {
    var action: MoriAction?
    var chatPhase: MoriChatPhase
    var energyBand: MoriEnergyBand
    var motionIntensity: Double
    var isActive: Bool
    var isFocusActive: Bool
    var prefersReducedCadence: Bool
    var expansion: Double = 0
    var expansionAnchor: CGPoint = CGPoint(x: 0.5, y: 0.5)
    var expansionTarget: CGPoint = CGPoint(x: 0.5, y: 0.20)
    var expansionBaseScale: Double = 1
    var expansionTargetScale: Double = 1
    /// The fullscreen overlay shares the authored wave's travel duration.
    var expansionTransitionDuration: CFTimeInterval? = nil
    /// Called on the main queue only after the first newly activated GPU
    /// frame finishes. Source/target ownership must not change on a timer alone.
    var onFirstFrameReady: (() -> Void)? = nil
    var onTransitionEndpointReady: ((Float) -> Void)? = nil

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.colorScheme) private var colorScheme

    func makeCoordinator() -> Coordinator { Coordinator() }

    func makeUIView(context: Context) -> MTKView {
        let view = MTKView(frame: .zero, device: MTLCreateSystemDefaultDevice())
        view.isPaused = !isActive
        view.enableSetNeedsDisplay = false
        view.preferredFramesPerSecond = 60
        configureDrawableScale(view)
        view.framebufferOnly = true
        view.isOpaque = false
        view.backgroundColor = .clear
        view.clearColor = MTLClearColor(red: 0, green: 0, blue: 0, alpha: 0)
        view.colorPixelFormat = .bgra8Unorm
        view.depthStencilPixelFormat = .depth32Float
        view.delegate = context.coordinator
        context.coordinator.expansionMotion = MoriExpansionMotion(initial: Float(expansion), now: CACurrentMediaTime())
        context.coordinator.presentedExpansion.reset(Float(expansion))
        context.coordinator.expansionAnchor = SIMD2<Float>(Float(expansionAnchor.x), Float(expansionAnchor.y))
        context.coordinator.expansionTarget = SIMD2<Float>(Float(expansionTarget.x), Float(expansionTarget.y))
        context.coordinator.expansionBaseScale = Float(expansionBaseScale)
        context.coordinator.expansionTargetScale = Float(expansionTargetScale)
        context.coordinator.configure(view: view)
        context.coordinator.setReadinessTracking(active: isActive, handler: onFirstFrameReady)
        context.coordinator.endpointHandler = onTransitionEndpointReady
        return view
    }

    /// Keep full-screen particles at a predictable raster budget; the tiny
    /// local sphere retains the native display scale. Oversampled Retina
    /// transparent layers were expensive on the simulator and older devices.
    @MainActor
    private func configureDrawableScale(_ view: MTKView) {
        let fullScreen = expansionBaseScale < 0.9 || expansionTargetScale < 0.9
        let nativeScale = view.window?.screen.scale ?? UIScreen.main.scale
        #if targetEnvironment(simulator)
        let budget: CGFloat = 1.5
        #else
        let budget: CGFloat = 2.0
        #endif
        let scale = fullScreen ? min(nativeScale, budget) : nativeScale
        if abs(view.contentScaleFactor - scale) > 0.01 { view.contentScaleFactor = scale }
    }

    func updateUIView(_ view: MTKView, context: Context) {
        context.coordinator.action = action
        context.coordinator.chatPhase = chatPhase
        context.coordinator.energyBand = energyBand
        context.coordinator.motionIntensity = Float(max(0, min(1, motionIntensity)))
        context.coordinator.isFocusActive = isFocusActive
        context.coordinator.reduceMotion = reduceMotion
        context.coordinator.prefersReducedCadence = prefersReducedCadence
        // UIViewRepresentable receives the target value, not guaranteed
        // per-frame animation values. Advance the bloom in the Metal draw loop.
        context.coordinator.expansionMotion.retarget(
            Float(expansion), at: CACurrentMediaTime(), reduceMotion: reduceMotion,
            transitionDuration: expansionTransitionDuration
        )
        context.coordinator.darkBackground = colorScheme == .dark
        context.coordinator.expansionAnchor = SIMD2<Float>(Float(expansionAnchor.x), Float(expansionAnchor.y))
        context.coordinator.expansionTarget = SIMD2<Float>(Float(expansionTarget.x), Float(expansionTarget.y))
        context.coordinator.expansionBaseScale = Float(max(0.01, min(1, expansionBaseScale)))
        context.coordinator.expansionTargetScale = Float(max(0.01, min(1, expansionTargetScale)))
        context.coordinator.setReadinessTracking(active: isActive, handler: onFirstFrameReady)
        context.coordinator.endpointHandler = onTransitionEndpointReady
        view.isPaused = !isActive
        configureDrawableScale(view)
        let isFullScreenTransition = expansionBaseScale < 0.9 || expansionTargetScale < 0.9
        view.preferredFramesPerSecond = isFullScreenTransition && !reduceMotion
            ? 60 : ((isFocusActive || prefersReducedCadence || reduceMotion) ? 30 : 60)
    }

    final class Coordinator: NSObject, MTKViewDelegate {
        private struct Particle {
            var position: SIMD4<Float>
            var seed: SIMD4<Float>
        }
        private struct Uniforms {
            var time: Float
            var intensity: Float
            var action: Float
            var chat: Float
            var energy: Float
            var aspect: Float
            var expansion: Float
            var anchorX: Float
            var anchorY: Float
            var baseScale: Float
            var targetX: Float
            var targetY: Float
            var viewportScale: Float
            var targetScale: Float
            var chatElapsed: Float
            var actionElapsed: Float
            var chatScatterFrom: Float
            var chatScatterTo: Float
            var chatCurlFrom: Float
            var chatCurlTo: Float
            var chatEyeHeightFrom: Float
            var chatEyeHeightTo: Float
            var chatEyeWidthFrom: Float
            var chatEyeWidthTo: Float
            var chatGazeXFrom: Float
            var chatGazeXTo: Float
            var chatGazeYFrom: Float
            var chatGazeYTo: Float
            var chatBodyPulseFrom: Float
            var chatBodyPulseTo: Float
            var chatEyeAngleFrom: Float
            var chatEyeAngleTo: Float
            var chatEyeSpacingFrom: Float
            var chatEyeSpacingTo: Float
            var chatEyeRaiseFrom: Float
            var chatEyeRaiseTo: Float
            var chatEyeAsymmetryFrom: Float
            var chatEyeAsymmetryTo: Float
            var chatBodyLeanXFrom: Float
            var chatBodyLeanXTo: Float
            var chatBodyLeanYFrom: Float
            var chatBodyLeanYTo: Float
            var chatBodyRollFrom: Float
            var chatBodyRollTo: Float
            var darkBackground: Float
            var padding: Float = 0
        }

        private var device: MTLDevice?
        private var queue: MTLCommandQueue?
        private var pipeline: MTLRenderPipelineState?
        private var depthState: MTLDepthStencilState?
        private struct ParticleBatch {
            let buffer: MTLBuffer
            let count: Int
        }
        private var surfaceBatch: ParticleBatch?
        private var motionBatch: ParticleBatch?
        private var thoughtBatch: ParticleBatch?
        private var start = MoriParticleClock.epoch
        private var actionChangedAt = CACurrentMediaTime()
        private var chatPhaseChangedAt = CACurrentMediaTime()

        /// The avatar's body, particle field, and eyes share one interpolated pose.
        /// Retargeting starts from the currently rendered pose, so rapid phase
        /// changes never restart from a stale "idle" or "thinking" endpoint.
        // Umbra-inspired expression is authored as one pose vector: eye geometry,
        // gaze, and whole-orb posture transition on the same Metal spring.
        private struct ChatPose {
            var scatter: Float
            var curl: Float
            var eyeHeight: Float
            var eyeWidth: Float
            var gazeX: Float
            var gazeY: Float
            var bodyPulse: Float
            var eyeAngle: Float
            var eyeSpacing: Float
            var eyeRaise: Float
            var eyeAsymmetry: Float
            var bodyLeanX: Float
            var bodyLeanY: Float
            var bodyRoll: Float

            /// Face and body are one pose. The mood target changes eye geometry,
            /// gaze, and the orb's centre of mass together rather than swapping
            /// a pre-rendered expression.
            static func target(for phase: MoriChatPhase, action: MoriAction = .quietIdle) -> ChatPose {
                switch phase {
                case .thinking:
                    return ChatPose(
                        scatter: 0.92, curl: 0.42,
                        eyeHeight: 0.72, eyeWidth: 0.90,
                        gazeX: 0.020, gazeY: -0.018,
                        bodyPulse: -0.036,
                        eyeAngle: -0.075, eyeSpacing: 0.965,
                        eyeRaise: -0.018, eyeAsymmetry: -0.025,
                        bodyLeanX: 0.014, bodyLeanY: -0.022, bodyRoll: -0.030
                    )
                case .responding:
                    return ChatPose(
                        scatter: 0.0, curl: 0.035,
                        eyeHeight: 1.15, eyeWidth: 1.10,
                        gazeX: 0.002, gazeY: 0.002,
                        bodyPulse: 0.046,
                        eyeAngle: 0.018, eyeSpacing: 1.025,
                        eyeRaise: 0.012, eyeAsymmetry: 0.020,
                        bodyLeanX: 0.002, bodyLeanY: 0.006, bodyRoll: 0.012
                    )
                case .failed:
                    return ChatPose(
                        scatter: 0.0, curl: 0.10,
                        eyeHeight: 0.72, eyeWidth: 0.91,
                        gazeX: -0.014, gazeY: 0.012,
                        bodyPulse: -0.040,
                        eyeAngle: -0.11, eyeSpacing: 0.95,
                        eyeRaise: -0.010, eyeAsymmetry: 0.025,
                        bodyLeanX: -0.012, bodyLeanY: -0.010, bodyRoll: -0.025
                    )
                case .cancelled:
                    return ChatPose(
                        scatter: 0.0, curl: 0.045,
                        eyeHeight: 0.88, eyeWidth: 0.96,
                        gazeX: 0, gazeY: 0.008,
                        bodyPulse: -0.012,
                        eyeAngle: -0.025, eyeSpacing: 0.985,
                        eyeRaise: 0.002, eyeAsymmetry: 0.008,
                        bodyLeanX: 0, bodyLeanY: -0.006, bodyRoll: -0.008
                    )
                case .idle:
                    switch action {
                    case .curiousLook:
                        return ChatPose(
                            scatter: 0.0, curl: 0.085,
                            eyeHeight: 1.06, eyeWidth: 0.98,
                            gazeX: 0.045, gazeY: 0.022,
                            bodyPulse: 0.018,
                            eyeAngle: 0.115, eyeSpacing: 0.975,
                            eyeRaise: 0.026, eyeAsymmetry: 0.105,
                            bodyLeanX: 0.022, bodyLeanY: 0.014, bodyRoll: 0.060
                        )
                    case .observe:
                        return ChatPose(
                            scatter: 0.0, curl: 0.055,
                            eyeHeight: 1.02, eyeWidth: 0.99,
                            gazeX: 0.018, gazeY: 0.008,
                            bodyPulse: 0.010,
                            eyeAngle: 0.050, eyeSpacing: 0.99,
                            eyeRaise: 0.012, eyeAsymmetry: 0.040,
                            bodyLeanX: 0.010, bodyLeanY: 0.008, bodyRoll: 0.026
                        )
                    case .rest:
                        return ChatPose(
                            scatter: 0.0, curl: 0.010,
                            eyeHeight: 0.93, eyeWidth: 1.015,
                            gazeX: 0, gazeY: -0.008,
                            bodyPulse: -0.018,
                            eyeAngle: -0.010, eyeSpacing: 1.005,
                            eyeRaise: -0.006, eyeAsymmetry: 0,
                            bodyLeanX: 0, bodyLeanY: -0.012, bodyRoll: 0
                        )
                    case .stretch:
                        return ChatPose(
                            scatter: 0.0, curl: 0.025,
                            eyeHeight: 1.04, eyeWidth: 0.98,
                            gazeX: 0, gazeY: 0.014,
                            bodyPulse: 0.025,
                            eyeAngle: 0.015, eyeSpacing: 1.015,
                            eyeRaise: 0.014, eyeAsymmetry: 0.010,
                            bodyLeanX: 0, bodyLeanY: 0.018, bodyRoll: 0.010
                        )
                    case .acknowledgeTouch:
                        // A tap is the start of curiosity, not a separate
                        // static "pressed" face. Its pose leads smoothly into
                        // the longer curious-look action after the touch settles.
                        return ChatPose(
                            scatter: 0.0, curl: 0.075,
                            eyeHeight: 1.08, eyeWidth: 1.02,
                            gazeX: 0.034, gazeY: 0.018,
                            bodyPulse: 0.042,
                            eyeAngle: 0.105, eyeSpacing: 0.975,
                            eyeRaise: 0.024, eyeAsymmetry: 0.085,
                            bodyLeanX: 0.018, bodyLeanY: 0.012, bodyRoll: 0.055
                        )
                    default:
                        return ChatPose(
                            scatter: 0.0, curl: 0.018,
                            eyeHeight: 1, eyeWidth: 1,
                            gazeX: 0, gazeY: 0,
                            bodyPulse: 0,
                            eyeAngle: 0, eyeSpacing: 1,
                            eyeRaise: 0, eyeAsymmetry: 0,
                            bodyLeanX: 0, bodyLeanY: 0, bodyRoll: 0
                        )
                    }
                }
            }

            func interpolated(to target: ChatPose, progress: Float) -> ChatPose {
                func mix(_ a: Float, _ b: Float) -> Float { a + (b - a) * progress }
                return ChatPose(
                    scatter: mix(scatter, target.scatter),
                    curl: mix(curl, target.curl),
                    eyeHeight: mix(eyeHeight, target.eyeHeight),
                    eyeWidth: mix(eyeWidth, target.eyeWidth),
                    gazeX: mix(gazeX, target.gazeX),
                    gazeY: mix(gazeY, target.gazeY),
                    bodyPulse: mix(bodyPulse, target.bodyPulse),
                    eyeAngle: mix(eyeAngle, target.eyeAngle),
                    eyeSpacing: mix(eyeSpacing, target.eyeSpacing),
                    eyeRaise: mix(eyeRaise, target.eyeRaise),
                    eyeAsymmetry: mix(eyeAsymmetry, target.eyeAsymmetry),
                    bodyLeanX: mix(bodyLeanX, target.bodyLeanX),
                    bodyLeanY: mix(bodyLeanY, target.bodyLeanY),
                    bodyRoll: mix(bodyRoll, target.bodyRoll)
                )
            }
        }

        private var chatFromPose = ChatPose.target(for: .idle)
        private var chatTargetPose = ChatPose.target(for: .idle)

        var action: MoriAction? {
            didSet {
                guard oldValue != action else { return }
                let now = CACurrentMediaTime()
                actionChangedAt = now
                chatFromPose = interpolatedChatPose(at: now)
                chatTargetPose = ChatPose.target(for: chatPhase, action: action ?? .quietIdle)
                chatPhaseChangedAt = now
            }
        }
        var chatPhase: MoriChatPhase = .idle {
            didSet {
                guard oldValue != chatPhase else { return }
                let now = CACurrentMediaTime()
                chatFromPose = interpolatedChatPose(at: now)
                chatTargetPose = ChatPose.target(for: chatPhase, action: action ?? .quietIdle)
                chatPhaseChangedAt = now
            }
        }
        var energyBand: MoriEnergyBand = .balanced
        var motionIntensity: Float = 0.35
        var isFocusActive = false
        var reduceMotion = false
        var prefersReducedCadence = false
        var expansionMotion = MoriExpansionMotion()
        var presentedExpansion = MoriPresentedExpansion()
        var endpointHandler: ((Float) -> Void)?
        private var lastCompletedEndpoint: Float?
        var darkBackground = false
        var expansionAnchor = SIMD2<Float>(0.5, 0.5)
        var expansionTarget = SIMD2<Float>(0.5, 0.20)
        var expansionBaseScale: Float = 1
        var expansionTargetScale: Float = 1
        private var rendererActive = false
        private var frameGeneration = UUID()
        private var awaitingFirstFrame = false
        private var frameReadyHandler: (() -> Void)?

        func setReadinessTracking(active: Bool, handler: (() -> Void)?) {
            frameReadyHandler = handler
            if rendererActive != active {
                rendererActive = active
                frameGeneration = UUID()
                awaitingFirstFrame = active
                lastCompletedEndpoint = nil
                if !active { presentedExpansion.reset(expansionMotion.target) }
            }
        }

        func configure(view: MTKView) {
            guard let device = view.device,
                  let library = device.makeDefaultLibrary(),
                  let vertex = library.makeFunction(name: "moriParticleVertex"),
                  let fragment = library.makeFunction(name: "moriParticleFragment"),
                  let queue = device.makeCommandQueue() else { return }
            self.device = device
            self.queue = queue
            let descriptor = MTLRenderPipelineDescriptor()
            descriptor.vertexFunction = vertex
            descriptor.fragmentFunction = fragment
            descriptor.colorAttachments[0].pixelFormat = view.colorPixelFormat
            descriptor.depthAttachmentPixelFormat = view.depthStencilPixelFormat
            descriptor.colorAttachments[0].isBlendingEnabled = true
            descriptor.colorAttachments[0].sourceRGBBlendFactor = .sourceAlpha
            descriptor.colorAttachments[0].destinationRGBBlendFactor = .oneMinusSourceAlpha
            descriptor.colorAttachments[0].sourceAlphaBlendFactor = .one
            descriptor.colorAttachments[0].destinationAlphaBlendFactor = .oneMinusSourceAlpha
            pipeline = try? device.makeRenderPipelineState(descriptor: descriptor)
            let depthDescriptor = MTLDepthStencilDescriptor()
            // Particle instances are emitted in organic surface order, not depth-sorted.
            // Disable depth writes so one particle cannot incorrectly punch holes in later layers.
            depthDescriptor.depthCompareFunction = .always
            depthDescriptor.isDepthWriteEnabled = false
            depthState = device.makeDepthStencilState(descriptor: depthDescriptor)

            // Particle-built Grok Bot-inspired blob identity: one continuous,
            // softly asymmetric body and two expressive white pill eyes.
            // The previous leaf/cape/star mascot geometry is intentionally absent.
            let count = 24_000
            let golden = Float.pi * (3 - sqrt(Float(5)))
            var values: [Particle] = []
            values.reserveCapacity(count + 420)
            // One core instance belongs to the same Metal draw call. It dissolves
            // into the shell during a bloom; at rest it fills transparent pinholes.
            values.append(Particle(position: SIMD4<Float>(0, 0, 0, 2), seed: .zero))

            func appendParticle(_ x: Float, _ y: Float, _ z: Float, marker: Float, eyeSide: Float = 0) {
                let phase = Float(values.count) * 0.137
                values.append(Particle(
                    position: SIMD4<Float>(x, y, z, marker),
                    seed: SIMD4<Float>(phase, eyeSide, 0, 0)
                ))
            }

            // A single soft, slightly asymmetric spheroid. The controlled
            // super-ellipsoid contour reads as a living blob, not a mechanical robot.
            for i in 0..<count {
                let y = 1 - (Float(i) / Float(count - 1)) * 2
                let radius = sqrt(max(0, 1 - y * y))
                let theta = golden * Float(i)
                let sx = cos(theta) * radius
                let sz = sin(theta) * radius
                let organic = 0.972 + 0.010 * sin(Float(i) * 0.31) + 0.008 * cos(Float(i) * 0.073)
                let x = sx * 0.76 * organic
                let yy = y * 0.76 * organic
                let z = sz * 0.71 * organic
                appendParticle(x, yy, z, marker: 0)
            }

            // Two white vertical pill eyes, tilted slightly inward at the top.
            // They sit above the visual center and remain face-locked while blinking.
            let eyeTilt: Float = -0.10
            let eyeCenters: [(Float, Float)] = [(-0.17, -1), (0.17, 1)]
            for (eyeX, eyeSide) in eyeCenters {
                for row in -10...10 {
                    for col in -5...5 {
                        let u = Float(col) / 5
                        let v = Float(row) / 10
                        guard u * u + v * v <= 1 else { continue }
                        let localX = u * 0.064
                        let localY = v * 0.128
                        let rotatedX = localX * cos(eyeTilt) - localY * sin(eyeTilt)
                        let rotatedY = localX * sin(eyeTilt) + localY * cos(eyeTilt)
                        let x = eyeX + rotatedX
                        let y = 0.17 + rotatedY
                        let z = 0.70 * sqrt(max(0.08, 1 - (x * x) / (0.84 * 0.84) - (y * y) / (0.78 * 0.78)))
                        appendParticle(x, y, z + 0.012, marker: 1, eyeSide: eyeSide)
                    }
                }
            }

            // Analytic eyes use two additional instances of this same rig.
            // The sampled eye points are reserved for full-screen dissolution.
            for (eyeX, eyeSide) in eyeCenters {
                let y: Float = 0.17
                let z = 0.70 * sqrt(max(0.08, 1 - (eyeX * eyeX) / (0.84 * 0.84) - (y * y) / (0.78 * 0.78)))
                appendParticle(eyeX, y, z + 0.012, marker: 3, eyeSide: eyeSide)
            }
            // Core first, travelling particles second, smooth white eyes last.
            values.sort {
                func layer(_ p: Particle) -> Int {
                    if p.position.w > 2.5 { return 3 }
                    if p.position.w > 1.5 { return 0 }
                    return p.position.w > 0.5 ? 2 : 1
                }
                let a = layer($0), b = layer($1)
                return a == b ? $0.position.z < $1.position.z : a < b
            }
            // Preserve stable particle identities across pose changes, but
            // never submit thousands of instances whose shader discards them.
            // Surface: body and both eyes; motion: every third body point plus
            // every thinking-volume point; settled thinking: the sparse volume.
            func batch(_ points: [Particle]) -> ParticleBatch? {
                guard let buffer = device.makeBuffer(bytes: points, length: MemoryLayout<Particle>.stride * points.count, options: .storageModeShared) else { return nil }
                return ParticleBatch(buffer: buffer, count: points.count)
            }
            func stableIndex(_ p: Particle) -> Int { Int((p.seed.x / 0.137).rounded()) }
            surfaceBatch = batch(values.filter { $0.position.w > 1.5 })
            motionBatch = batch(values.filter { p in
                let index = stableIndex(p)
                return p.position.w > 0.5 || index % 3 == 0 || index % 13 == 0
            })
            thoughtBatch = batch(values.filter { p in
                p.position.w > 1.5 || (p.position.w < 0.5 && stableIndex(p) % 13 == 0)
            })
        }

        private func interpolatedChatPose(at time: CFTimeInterval) -> ChatPose {
            // Keep the entire analytic spring in Float, matching the Metal uniforms.
            // Explicit constants prevent Swift from mixing Double/Float overloads.
            let age: Float = Float(max(0.0, time - chatPhaseChangedAt))
            let omega: Float = sqrt(Float(170.0))
            let dampingRatio: Float = Float(18.0) / (Float(2.0) * omega)
            let dampedOmega: Float = omega * sqrt(
                max(Float(0.0001), Float(1.0) - dampingRatio * dampingRatio)
            )
            let decay: Float = exp(-dampingRatio * omega * age)
            let cosineTerm: Float = cos(dampedOmega * age)
            let sineTerm: Float = sin(dampedOmega * age)
            let response: Float = cosineTerm
                + (dampingRatio * omega / dampedOmega) * sineTerm
            let progress: Float = min(Float(1.0), max(Float(0.0), Float(1.0) - decay * response))
            return chatFromPose.interpolated(to: chatTargetPose, progress: progress)
        }

        func mtkView(_ view: MTKView, drawableSizeWillChange size: CGSize) {}

        func draw(in view: MTKView) {
            guard let queue, let pipeline,
                  let drawable = view.currentDrawable,
                  let pass = view.currentRenderPassDescriptor,
                  let command = queue.makeCommandBuffer(),
                  let encoder = command.makeRenderCommandEncoder(descriptor: pass) else { return }
            let frameTime = CACurrentMediaTime()
            let now = Float(frameTime - start)
            let desiredExpansion = expansionMotion.value(at: frameTime)
            let fullScreen = expansionBaseScale < 0.9 || expansionTargetScale < 0.9
            let expansion = fullScreen ? presentedExpansion.advance(toward: desiredExpansion, reducedMotion: reduceMotion) : desiredExpansion
            if abs(expansion - expansionMotion.target) > 0.001 { lastCompletedEndpoint = nil }
            let scatter = interpolatedChatPose(at: frameTime).scatter
            let settled = expansion <= 0.001 || expansion >= 0.999
            let local = expansionBaseScale > 0.9 && expansionTargetScale > 0.9
            let selectedBatch = settled && scatter <= 0.10 ? surfaceBatch
                : (local && scatter >= 0.80 ? thoughtBatch : motionBatch)
            guard let selectedBatch else { encoder.endEncoding(); return }
            let actionValue: Float
            switch action {
            case .some(.rest): actionValue = 1
            case .some(.observe): actionValue = 2
            case .some(.stretch): actionValue = 3
            case .some(.acknowledgeTouch): actionValue = 4
            case .some(.breathe), .some(.supportivePresence): actionValue = 5
            case .some(.blink): actionValue = 6
            case .some(.settle): actionValue = 7
            case .some(.curiousLook): actionValue = 8
            case .some(.quietIdle), .none: actionValue = 0
            }
            let chatValue: Float
            switch chatPhase {
            case .thinking: chatValue = 1
            case .responding: chatValue = 2
            case .failed: chatValue = 3
            case .cancelled: chatValue = 4
            case .idle: chatValue = 0
            }
            let energy: Float = energyBand == .low ? 0 : (energyBand == .high ? 2 : 1)
            var uniforms = Uniforms(
                time: now,
                intensity: reduceMotion ? 0.18 : max(0.22, motionIntensity) * (isFocusActive ? 0.58 : 1),
                action: actionValue,
                chat: chatValue,
                energy: energy,
                aspect: Float(view.drawableSize.width / max(1, view.drawableSize.height)),
                expansion: expansion,
                anchorX: expansionAnchor.x,
                anchorY: expansionAnchor.y,
                baseScale: expansionBaseScale,
                targetX: expansionTarget.x,
                targetY: expansionTarget.y,
                viewportScale: 720 / max(1, Float(view.drawableSize.height)),
                targetScale: expansionTargetScale,
                chatElapsed: Float(max(0, frameTime - chatPhaseChangedAt)),
                actionElapsed: Float(max(0, frameTime - actionChangedAt)),
                chatScatterFrom: chatFromPose.scatter,
                chatScatterTo: chatTargetPose.scatter,
                chatCurlFrom: chatFromPose.curl,
                chatCurlTo: chatTargetPose.curl,
                chatEyeHeightFrom: chatFromPose.eyeHeight,
                chatEyeHeightTo: chatTargetPose.eyeHeight,
                chatEyeWidthFrom: chatFromPose.eyeWidth,
                chatEyeWidthTo: chatTargetPose.eyeWidth,
                chatGazeXFrom: chatFromPose.gazeX,
                chatGazeXTo: chatTargetPose.gazeX,
                chatGazeYFrom: chatFromPose.gazeY,
                chatGazeYTo: chatTargetPose.gazeY,
                chatBodyPulseFrom: chatFromPose.bodyPulse,
                chatBodyPulseTo: chatTargetPose.bodyPulse,
                chatEyeAngleFrom: chatFromPose.eyeAngle,
                chatEyeAngleTo: chatTargetPose.eyeAngle,
                chatEyeSpacingFrom: chatFromPose.eyeSpacing,
                chatEyeSpacingTo: chatTargetPose.eyeSpacing,
                chatEyeRaiseFrom: chatFromPose.eyeRaise,
                chatEyeRaiseTo: chatTargetPose.eyeRaise,
                chatEyeAsymmetryFrom: chatFromPose.eyeAsymmetry,
                chatEyeAsymmetryTo: chatTargetPose.eyeAsymmetry,
                chatBodyLeanXFrom: chatFromPose.bodyLeanX,
                chatBodyLeanXTo: chatTargetPose.bodyLeanX,
                chatBodyLeanYFrom: chatFromPose.bodyLeanY,
                chatBodyLeanYTo: chatTargetPose.bodyLeanY,
                chatBodyRollFrom: chatFromPose.bodyRoll,
                chatBodyRollTo: chatTargetPose.bodyRoll,
                darkBackground: darkBackground ? 1 : 0
            )
            encoder.setRenderPipelineState(pipeline)
            if let depthState { encoder.setDepthStencilState(depthState) }
            encoder.setVertexBuffer(selectedBatch.buffer, offset: 0, index: 0)
            encoder.setVertexBytes(&uniforms, length: MemoryLayout<Uniforms>.stride, index: 1)
            encoder.drawPrimitives(type: .triangle, vertexStart: 0, vertexCount: 6, instanceCount: selectedBatch.count)
            encoder.endEncoding()
            if rendererActive, awaitingFirstFrame, frameReadyHandler != nil {
                awaitingFirstFrame = false
                let generation = frameGeneration
                command.addCompletedHandler { [weak self] completed in
                    guard completed.status == .completed else { return }
                    DispatchQueue.main.async {
                        guard let self, self.rendererActive, self.frameGeneration == generation else { return }
                        self.frameReadyHandler?()
                    }
                }
            }
            // Destination ownership transfers only after submitting and
            // completing a frame at the actual endpoint, even if the GPU has
            // dropped frames during the expansion.
            let targetEndpoint = expansionMotion.target
            if fullScreen && endpointHandler != nil && abs(expansion - targetEndpoint) <= 0.001 &&
                lastCompletedEndpoint != targetEndpoint {
                lastCompletedEndpoint = targetEndpoint
                let generation = frameGeneration
                command.addCompletedHandler { [weak self] completed in
                    guard completed.status == .completed else { return }
                    DispatchQueue.main.async {
                        guard let self, self.rendererActive, self.frameGeneration == generation,
                              self.expansionMotion.target == targetEndpoint else { return }
                        self.endpointHandler?(targetEndpoint)
                    }
                }
            }
            command.present(drawable)
            command.commit()
        }
    }
}
