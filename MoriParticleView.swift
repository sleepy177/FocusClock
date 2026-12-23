import SwiftUI
import MetalKit
import QuartzCore

/// Shared epoch keeps the source card and full-screen transition renderer on
/// the same particle phase, avoiding a visible reset when the overlay appears.
private enum MoriParticleClock {
    static let epoch = CACurrentMediaTime()
}

/// Native Metal particle avatar. SwiftUI owns layout and accessibility;
/// Metal owns the continuously evolving particle field.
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

    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    func makeCoordinator() -> Coordinator { Coordinator() }

    func makeUIView(context: Context) -> MTKView {
        let view = MTKView(frame: .zero, device: MTLCreateSystemDefaultDevice())
        view.isPaused = false
        view.enableSetNeedsDisplay = false
        view.preferredFramesPerSecond = 60
        view.framebufferOnly = true
        view.isOpaque = false
        view.backgroundColor = .clear
        view.clearColor = MTLClearColor(red: 0, green: 0, blue: 0, alpha: 0)
        view.colorPixelFormat = .bgra8Unorm
        view.depthStencilPixelFormat = .depth32Float
        view.delegate = context.coordinator
        context.coordinator.configure(view: view)
        return view
    }

    func updateUIView(_ view: MTKView, context: Context) {
        context.coordinator.action = action
        context.coordinator.chatPhase = chatPhase
        context.coordinator.energyBand = energyBand
        context.coordinator.motionIntensity = Float(max(0, min(1, motionIntensity)))
        context.coordinator.isFocusActive = isFocusActive
        context.coordinator.reduceMotion = reduceMotion
        context.coordinator.prefersReducedCadence = prefersReducedCadence
        context.coordinator.expansion = Float(max(0, min(1, expansion)))
        context.coordinator.expansionAnchor = SIMD2<Float>(Float(expansionAnchor.x), Float(expansionAnchor.y))
        context.coordinator.expansionTarget = SIMD2<Float>(Float(expansionTarget.x), Float(expansionTarget.y))
        context.coordinator.expansionBaseScale = Float(max(0.01, min(1, expansionBaseScale)))
        context.coordinator.expansionTargetScale = Float(max(0.01, min(1, expansionTargetScale)))
        view.isPaused = !isActive
        view.preferredFramesPerSecond = (isFocusActive || prefersReducedCadence) ? 30 : 60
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
            var padding: Float = 0
        }

        private var device: MTLDevice?
        private var queue: MTLCommandQueue?
        private var pipeline: MTLRenderPipelineState?
        private var depthState: MTLDepthStencilState?
        private var particles: MTLBuffer?
        private var particleCount = 0
        private var start = MoriParticleClock.epoch
        private var actionChangedAt = CACurrentMediaTime()
        private var chatPhaseChangedAt = CACurrentMediaTime()
        var action: MoriAction? {
            didSet {
                if oldValue != action { actionChangedAt = CACurrentMediaTime() }
            }
        }
        var chatPhase: MoriChatPhase = .idle {
            didSet {
                if oldValue != chatPhase { chatPhaseChangedAt = CACurrentMediaTime() }
            }
        }
        var energyBand: MoriEnergyBand = .balanced
        var motionIntensity: Float = 0.35
        var isFocusActive = false
        var reduceMotion = false
        var prefersReducedCadence = false
        var expansion: Float = 0
        var expansionAnchor = SIMD2<Float>(0.5, 0.5)
        var expansionTarget = SIMD2<Float>(0.5, 0.20)
        var expansionBaseScale: Float = 1
        var expansionTargetScale: Float = 1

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
            let count = 2600
            let golden = Float.pi * (3 - sqrt(Float(5)))
            var values: [Particle] = []
            values.reserveCapacity(count + 140)

            func appendParticle(_ x: Float, _ y: Float, _ z: Float, marker: Float, eyeSide: Float = 0) {
                let phase = Float(values.count) * 0.137
                values.append(Particle(
                    position: SIMD4<Float>(x, y, z, marker),
                    seed: SIMD4<Float>(phase, eyeSide, 0, 0)
                ))
            }

            // A single soft, slightly asymmetric spheroid. The controlled
            // super-ellipsoid contour reads as a living blob, not a mechanical robot.
            func signedPower(_ value: Float, _ power: Float) -> Float {
                (value < 0 ? -1 : 1) * pow(abs(value), power)
            }
            for i in 0..<count {
                let y = 1 - (Float(i) / Float(count - 1)) * 2
                let radius = sqrt(max(0, 1 - y * y))
                let theta = golden * Float(i)
                let sx = cos(theta) * radius
                let sz = sin(theta) * radius
                let organic = 0.955 + 0.028 * sin(Float(i) * 0.31) + 0.017 * cos(Float(i) * 0.073)
                let x = signedPower(sx, 0.88) * 0.84 * organic
                let yy = signedPower(y, 0.88) * 0.78 * organic + 0.015
                let z = signedPower(sz, 0.90) * 0.70 * organic
                appendParticle(x, yy, z, marker: 0)
            }

            // Two white vertical pill eyes, tilted slightly inward at the top.
            // They sit above the visual center and remain face-locked while blinking.
            let eyeTilt: Float = -0.34
            let eyeCenters: [(Float, Float)] = [(-0.06, -1), (0.30, 1)]
            for (eyeX, eyeSide) in eyeCenters {
                for row in -6...6 {
                    for col in -3...3 {
                        let u = Float(col) / 3
                        let v = Float(row) / 6
                        guard u * u + v * v <= 1 else { continue }
                        let localX = u * 0.056
                        let localY = v * 0.15
                        let rotatedX = localX * cos(eyeTilt) - localY * sin(eyeTilt)
                        let rotatedY = localX * sin(eyeTilt) + localY * cos(eyeTilt)
                        let x = eyeX + rotatedX
                        let y = 0.17 + rotatedY
                        let z = 0.70 * sqrt(max(0.08, 1 - (x * x) / (0.84 * 0.84) - (y * y) / (0.78 * 0.78)))
                        appendParticle(x, y, z + 0.012, marker: 1, eyeSide: eyeSide)
                    }
                }
            }

            // Back-to-front painter ordering preserves soft volumetric depth while depth writes stay disabled.
            values.sort { $0.position.z < $1.position.z }
            particleCount = values.count
            particles = device.makeBuffer(bytes: values, length: MemoryLayout<Particle>.stride * values.count, options: .storageModeShared)
        }

        func mtkView(_ view: MTKView, drawableSizeWillChange size: CGSize) {}

        func draw(in view: MTKView) {
            guard let queue, let pipeline, let particles,
                  let drawable = view.currentDrawable,
                  let pass = view.currentRenderPassDescriptor,
                  let command = queue.makeCommandBuffer(),
                  let encoder = command.makeRenderCommandEncoder(descriptor: pass) else { return }
            let frameTime = CACurrentMediaTime()
            let now = Float(frameTime - start)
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
                actionElapsed: Float(max(0, frameTime - actionChangedAt))
            )
            encoder.setRenderPipelineState(pipeline)
            if let depthState { encoder.setDepthStencilState(depthState) }
            encoder.setVertexBuffer(particles, offset: 0, index: 0)
            encoder.setVertexBytes(&uniforms, length: MemoryLayout<Uniforms>.stride, index: 1)
            encoder.drawPrimitives(type: .triangle, vertexStart: 0, vertexCount: 6, instanceCount: particleCount)
            encoder.endEncoding()
            command.present(drawable)
            command.commit()
        }
    }
}
