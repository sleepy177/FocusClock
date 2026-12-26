import SwiftUI
import MetalKit
import QuartzCore

/// Shared epoch keeps the source card and full-screen transition renderer on
/// the same particle phase, avoiding a visible reset when the overlay appears.
private enum MoriParticleClock {
    static let epoch = CACurrentMediaTime()
}

/// Frame-clock transition shared by the same whole-orb flight and return.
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
        // Accessibility can change while the destination is already the
        // same. Settle the stored curve as well as its rendered endpoint.
        if reduceMotion {
            target = next
            origin = next
            beganAt = now
            duration = 0
            return
        }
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

/// Stable deterministic sites. All visible surface and eye geometry is
/// sampled into real point sprites; there is no analytic core primitive.
enum MoriParticleDesign {
    static let bodyCount = 36_864
    static let thoughtTickCount = MoriThinkingRingReference.count
    static let thoughtLeaderStride = MoriThinkingRingReference.stride
    static let thoughtLeaderOffset = MoriThinkingRingReference.offset
    static let eyeColumns = 16
    static let eyeRows = 28
    static let eyeCenters: [(Float, Float)] = [(-0.17, -1), (0.17, 1)]

    static func bodyPoint(at index: Int) -> SIMD3<Float> {
        let golden = Float.pi * (3 - sqrt(Float(5)))
        let y = 1 - (Float(index) / Float(bodyCount - 1)) * 2
        let radius = sqrt(max(0, 1 - y * y))
        let theta = golden * Float(index)
        // Uniform locked shell at rest; individual surface noise belongs
        // only to the released motion. The same sites form both states.
        return SIMD3<Float>(cos(theta) * radius * 0.75,
                            y * 0.75,
                            sin(theta) * radius * 0.71)
    }

    // Mirror the Metal packed footprint for pixel coverage regressions.
    static func packedBodyRadius(at point: SIMD3<Float>) -> Float {
        let u = min(1, max(0, (hypot(point.x, point.y) / 0.75 - 0.68) / 0.24))
        let rim = u * u * (3 - 2 * u)
        return 0.029 * (1 - rim) + 0.018 * rim
    }

    static func eyePoint(column: Int, row: Int, center: Float) -> SIMD3<Float>? {
        let u = Float(column) / Float(eyeColumns)
        let v = Float(row) / Float(eyeRows)
        // Two densely sampled vertical ovals rather than painted eyes.
        guard u * u + v * v <= 1 else { return nil }
        let localX = u * 0.064
        let localY = v * 0.104
        let tilt: Float = 0
        let x = center + localX * cos(tilt) - localY * sin(tilt)
        let y = 0.17 + localX * sin(tilt) + localY * cos(tilt)
        let z = 0.70 * sqrt(max(0.08, 1 - (x * x) / (0.84 * 0.84) - (y * y) / (0.78 * 0.78)))
        return SIMD3<Float>(x, y, z + 0.012)
    }
}

/// A single authored release-and-recapture envelope for a real movement
/// event. It finishes even when an expression changes mid-action.
struct MoriMagneticRelease {
    private var started: TimeInterval?
    private var origin: Float = 0

    mutating func trigger(at now: TimeInterval) {
        origin = value(at: now)
        started = now
    }
    func value(at now: TimeInterval) -> Float {
        guard let started else { return 0 }
        let t = Float(max(0, now - started))
        func smooth(_ x: Float) -> Float {
            let u = min(1, max(0, x))
            return u * u * (3 - 2 * u)
        }
        if t < 0.18 { return origin + (1 - origin) * smooth(t / 0.18) }
        return 1 - smooth((t - 0.22) / 0.50)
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
    var appearance: MoriAppearance = .pearl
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
    @Environment(\.displayScale) private var displayScale

    func makeCoordinator() -> Coordinator { Coordinator() }

    func makeUIView(context: Context) -> MTKView {
        let view = MTKView(frame: .zero, device: Coordinator.renderDevice)
        // Wait until updateUIView has installed the live model and actual
        // readiness generation. A preserved inactive tab allocates no sites.
        view.isPaused = true
        view.enableSetNeedsDisplay = false
        view.preferredFramesPerSecond = 60
        configureDrawableScale(view)
        view.framebufferOnly = true
        view.isOpaque = false
        view.backgroundColor = .clear
        view.clearColor = MTLClearColor(red: 0, green: 0, blue: 0, alpha: 0)
        view.colorPixelFormat = .bgra8Unorm
        view.depthStencilPixelFormat = .depth32Float
        // The actual selected pigment is present before the first drawable.
        context.coordinator.appearance = appearance
        view.delegate = context.coordinator
        context.coordinator.expansionMotion = MoriExpansionMotion(initial: Float(expansion), now: CACurrentMediaTime())
        context.coordinator.presentedExpansion.reset(Float(expansion))
        context.coordinator.expansionAnchor = SIMD2<Float>(Float(expansionAnchor.x), Float(expansionAnchor.y))
        context.coordinator.expansionTarget = SIMD2<Float>(Float(expansionTarget.x), Float(expansionTarget.y))
        context.coordinator.expansionBaseScale = Float(expansionBaseScale)
        context.coordinator.expansionTargetScale = Float(expansionTargetScale)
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
        // SwiftUI's current window/display trait changes in place when the
        // device folds, mirrors or moves to another display. No global screen.
        let nativeScale = displayScale.isFinite && displayScale > 0 ? displayScale
            : max(1, view.traitCollection.displayScale)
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
        context.coordinator.appearance = appearance
        // UIViewRepresentable receives the target value, not guaranteed
        // per-frame animation values. Advance the whole-orb flight in the Metal draw loop.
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
        if isActive { context.coordinator.configure(view: view) }
        configureDrawableScale(view)
        let isFullScreenTransition = expansionBaseScale < 0.9 || expansionTargetScale < 0.9
        let budget = MoriRenderCadence.resolve(active: isActive, reducedMotion: reduceMotion,
            fullScreen: isFullScreenTransition, focusActive: isFocusActive, reducedCadence: prefersReducedCadence)
        view.enableSetNeedsDisplay = budget.eventDriven
        view.isPaused = budget.paused
        view.preferredFramesPerSecond = budget.framesPerSecond
        if budget.eventDriven { view.setNeedsDisplay() }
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
            var actionRelease: Float
            var reducedMotion: Float
            var moriTintRed: Float
            var moriTintGreen: Float
            var moriTintBlue: Float
            var moriTintEnabled: Float
        }

        // The source, travelling sphere, detail, and theme preview share
        // read-only GPU resources. Each still owns distinct uniforms, queue,
        // drawable and handoff generation; no frame/texture identity is shared.
        @MainActor static let renderDevice = MTLCreateSystemDefaultDevice()
        private struct ResourceKey: Hashable {
            let color: UInt
            let depth: UInt
        }
        private struct ParticleBatch {
            let buffer: MTLBuffer
            let count: Int
        }
        private struct SharedResources {
            let pipeline: MTLRenderPipelineState
            let depthState: MTLDepthStencilState?
            let particleBatch: ParticleBatch
        }
        @MainActor private static var cachedResources: [ResourceKey: SharedResources] = [:]
        private var queue: MTLCommandQueue?
        private var resources: SharedResources?
        private let framePermit = DispatchSemaphore(value: 2)
        private var staticRetryScheduled = false
        private var start = MoriParticleClock.epoch
        private var actionChangedAt = CACurrentMediaTime()
        private var actionReleaseMotion = MoriMagneticRelease()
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
                if action == .acknowledgeTouch || action == .stretch || action == .settle {
                    actionReleaseMotion.trigger(at: now)
                }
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
        var appearance: MoriAppearance = .pearl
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
                if !active { presentedExpansion.reset(expansionMotion.target); staticRetryScheduled = false }
            }
        }

        @MainActor
        func configure(view: MTKView) {
            guard resources == nil, let device = view.device else { return }
            let key = ResourceKey(color: view.colorPixelFormat.rawValue,
                                  depth: view.depthStencilPixelFormat.rawValue)
            let shared: SharedResources
            if let cached = Self.cachedResources[key] {
                shared = cached
            } else {
                guard let created = Self.makeResources(device: device, view: view) else { return }
                Self.cachedResources[key] = created
                shared = created
            }
            guard let queue = device.makeCommandQueue() else { return }
            resources = shared
            self.queue = queue
        }

        @MainActor
        private static func makeResources(device: MTLDevice, view: MTKView) -> SharedResources? {
            guard let library = device.makeDefaultLibrary(),
                  let vertex = library.makeFunction(name: "moriParticleVertex"),
                  let fragment = library.makeFunction(name: "moriParticleFragment") else { return nil }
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
            guard let pipeline = try? device.makeRenderPipelineState(descriptor: descriptor) else { return nil }
            let depthDescriptor = MTLDepthStencilDescriptor()
            // Particle instances are emitted in organic surface order, not depth-sorted.
            // Disable depth writes so one particle cannot incorrectly punch holes in later layers.
            depthDescriptor.depthCompareFunction = .always
            depthDescriptor.isDepthWriteEnabled = false
            let depthState = device.makeDepthStencilState(descriptor: depthDescriptor)

            // A dense organic shell plus dark oval face sites. Every one of
            // these points is submitted for idle, thinking, entrance and
            // return, avoiding the former analytic-core crossfade.
            var values: [Particle] = []
            values.reserveCapacity(MoriParticleDesign.bodyCount + 3_000)
            func append(_ point: SIMD3<Float>, marker: Float, eyeSide: Float = 0) {
                let phase = Float(values.count) * 0.137
                values.append(Particle(
                    position: SIMD4<Float>(point.x, point.y, point.z, marker),
                    seed: SIMD4<Float>(phase, eyeSide, 0, 0)
                ))
            }

            for index in 0..<MoriParticleDesign.bodyCount {
                append(MoriParticleDesign.bodyPoint(at: index), marker: 0)
            }
            for (center, side) in MoriParticleDesign.eyeCenters {
                for row in -MoriParticleDesign.eyeRows...MoriParticleDesign.eyeRows {
                    for col in -MoriParticleDesign.eyeColumns...MoriParticleDesign.eyeColumns {
                        if let point = MoriParticleDesign.eyePoint(column: col, row: row, center: center) {
                            append(point, marker: 1, eyeSide: side)
                        }
                    }
                }
            }
            // Body first, eye particles after; source and full-screen
            // renderers share the same deterministic order and clock.
            guard let buffer = device.makeBuffer(bytes: values, length: MemoryLayout<Particle>.stride * values.count,
                                                 options: .storageModeShared) else { return nil }
            return SharedResources(pipeline: pipeline, depthState: depthState,
                                   particleBatch: ParticleBatch(buffer: buffer, count: values.count))
        }

        // CPU retargeting and GPU drawing must sample the same spring age.
        private func poseAge(at time: CFTimeInterval) -> Float {
            let elapsed = Float(max(0, time - chatPhaseChangedAt))
            let distance = abs(chatTargetPose.scatter - chatFromPose.scatter)
            return elapsed / (1 + 0.82 * distance)
        }

        private func interpolatedChatPose(at time: CFTimeInterval) -> ChatPose {
            // Keep the entire analytic spring in Float, matching the Metal uniforms.
            // Explicit constants prevent Swift from mixing Double/Float overloads.
            let age: Float = poseAge(at: time)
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

        func mtkView(_ view: MTKView, drawableSizeWillChange size: CGSize) {
            if rendererActive && reduceMotion && size.width > 0 && size.height > 0 { view.setNeedsDisplay() }
        }

        private func scheduleStaticRetry(_ view: MTKView) {
            guard rendererActive, reduceMotion, !staticRetryScheduled else { return }
            staticRetryScheduled = true
            let generation = frameGeneration
            DispatchQueue.main.asyncAfter(deadline: .now() + .milliseconds(16)) { [weak self, weak view] in
                guard let self, let view, self.frameGeneration == generation else { return }
                self.staticRetryScheduled = false
                if self.rendererActive && self.reduceMotion { view.setNeedsDisplay() }
            }
        }

        func draw(in view: MTKView) {
            guard rendererActive, let queue, let resources,
                  view.drawableSize.width > 0, view.drawableSize.height > 0 else { return }
            // Do not let a delayed GPU back up the main interaction thread
            // with more commands waiting for drawable acquisition. Timed
            // rendering tries again on its next tick; static mode retries.
            let permit = framePermit
            guard permit.wait(timeout: .now()) == .success else {
                scheduleStaticRetry(view)
                return
            }
            var submitted = false
            defer { if !submitted { permit.signal() } }
            guard let drawable = view.currentDrawable,
                  let pass = view.currentRenderPassDescriptor,
                  let command = queue.makeCommandBuffer(),
                  let encoder = command.makeRenderCommandEncoder(descriptor: pass) else { return }
            let frameTime = CACurrentMediaTime()
            let now = Float(frameTime - start)
            let desiredExpansion = expansionMotion.value(at: frameTime)
            let fullScreen = expansionBaseScale < 0.9 || expansionTargetScale < 0.9
            let expansion = fullScreen ? presentedExpansion.advance(toward: desiredExpansion, reducedMotion: reduceMotion) : desiredExpansion
            if abs(expansion - expansionMotion.target) > 0.001 { lastCompletedEndpoint = nil }
            // One immutable GPU buffer for all particle identities. Phase
            // transitions only move, resize and shade its existing sites.
            let selectedBatch = resources.particleBatch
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
                chatElapsed: poseAge(at: frameTime),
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
                darkBackground: darkBackground ? 1 : 0,
                actionRelease: reduceMotion || fullScreen ? 0 : actionReleaseMotion.value(at: frameTime),
                reducedMotion: reduceMotion ? 1 : 0,
                moriTintRed: appearance.red,
                moriTintGreen: appearance.green,
                moriTintBlue: appearance.blue,
                moriTintEnabled: appearance.isCustom ? 1 : 0
            )
            encoder.setRenderPipelineState(resources.pipeline)
            if let depthState = resources.depthState { encoder.setDepthStencilState(depthState) }
            encoder.setVertexBuffer(selectedBatch.buffer, offset: 0, index: 0)
            encoder.setVertexBytes(&uniforms, length: MemoryLayout<Uniforms>.stride, index: 1)
            encoder.drawPrimitives(type: .point, vertexStart: 0, vertexCount: 1, instanceCount: selectedBatch.count)
            encoder.endEncoding()
            if rendererActive, awaitingFirstFrame, frameReadyHandler != nil {
                awaitingFirstFrame = false
                let generation = frameGeneration
                command.addCompletedHandler { [weak self] completed in
                    let succeeded = completed.status == .completed
                    DispatchQueue.main.async {
                        guard let self, self.rendererActive, self.frameGeneration == generation else { return }
                        guard succeeded else {
                            self.awaitingFirstFrame = true
                            return
                        }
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
                    let succeeded = completed.status == .completed
                    DispatchQueue.main.async {
                        guard let self, self.rendererActive, self.frameGeneration == generation,
                              self.expansionMotion.target == targetEndpoint else { return }
                        guard succeeded else {
                            if self.lastCompletedEndpoint == targetEndpoint { self.lastCompletedEndpoint = nil }
                            return
                        }
                        self.endpointHandler?(targetEndpoint)
                    }
                }
            }
            command.addCompletedHandler { _ in permit.signal() }
            command.present(drawable)
            submitted = true
            command.commit()
        }
    }
}
