import SwiftUI
import MetalKit
import QuartzCore

/// Shared epoch keeps the source card and full-screen transition renderer on
/// the same particle phase, avoiding a visible reset when the overlay appears.
private enum MoriParticleClock {
    static let epoch = CACurrentMediaTime()
}

/// Native Metal particle organism. SwiftUI owns layout and accessibility;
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
        context.coordinator.expansionBaseScale = Float(max(0.05, min(1, expansionBaseScale)))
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
            var padding: Float = 0
        }

        private var device: MTLDevice?
        private var queue: MTLCommandQueue?
        private var pipeline: MTLRenderPipelineState?
        private var depthState: MTLDepthStencilState?
        private var particles: MTLBuffer?
        private var particleCount = 0
        private var start = MoriParticleClock.epoch
        var action: MoriAction?
        var chatPhase: MoriChatPhase = .idle
        var energyBand: MoriEnergyBand = .balanced
        var motionIntensity: Float = 0.35
        var isFocusActive = false
        var reduceMotion = false
        var prefersReducedCadence = false
        var expansion: Float = 0
        var expansionAnchor = SIMD2<Float>(0.5, 0.5)
        var expansionTarget = SIMD2<Float>(0.5, 0.20)
        var expansionBaseScale: Float = 1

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

            // Fibonacci sphere body plus particle-built Mori identity cues.
            // Marker: 0 = body, 1 = eyes, 2 = leaf/sprout/cape/star accents.
            let count = 2200
            let golden = Float.pi * (3 - sqrt(Float(5)))
            var values: [Particle] = []
            values.reserveCapacity(count + 800)

            func appendParticle(_ x: Float, _ y: Float, _ z: Float, marker: Float, kind: Float = 0) {
                let phase = Float(values.count) * 0.137
                values.append(Particle(
                    position: SIMD4<Float>(x, y, z, marker),
                    seed: SIMD4<Float>(phase, kind, 0, 0)
                ))
            }

            for i in 0..<count {
                let y = 1 - (Float(i) / Float(count - 1)) * 2
                let radius = sqrt(max(0, 1 - y * y))
                let theta = golden * Float(i)
                let x = cos(theta) * radius
                let z = sin(theta) * radius
                let organic = 0.82 + 0.12 * sin(Float(i) * 0.37)
                appendParticle(x * organic, y * 1.08 * organic, z * 0.78 * organic, marker: 0)
            }

            // Two unmistakable, face-locked eyes made from dark particles.
            for eyeX in [-0.27 as Float, 0.27] {
                for row in -2...2 {
                    for col in -2...2 where row * row + col * col <= 5 {
                        let x = eyeX + Float(col) * 0.018
                        let y = 0.18 + Float(row) * 0.018
                        let z = sqrt(max(0.01, 1 - x*x - y*y)) * 0.80
                        appendParticle(x, y, z, marker: 1, kind: 0)
                    }
                }
            }

            // Small top sprout: a curved stem and two soft leaf lobes.
            for i in 0..<20 {
                let t = Float(i) / 19
                appendParticle(sin(t * .pi) * 0.025, 1.02 + t * 0.28, 0.04 + t * 0.05, marker: 2, kind: 1)
            }
            for side in [-1 as Float, 1] {
                for i in 0..<28 {
                    let t = Float(i) / 27
                    let x = side * (0.025 + t * 0.235)
                    let y = 1.24 + sin(t * .pi) * 0.12 - t * 0.085
                    let z = 0.07 + sin(t * .pi) * 0.055
                    for rib in -1...1 {
                        appendParticle(x, y + Float(rib) * 0.018, z, marker: 2, kind: 1)
                    }
                }
            }

            // Blue-grey/teal side leaves extend the silhouette beyond the round body.
            for side in [-1 as Float, 1] {
                for i in 0..<46 {
                    let t = Float(i) / 45
                    let x = side * (0.69 + t * 0.39)
                    let y = 0.18 + sin(t * .pi) * 0.23 - t * 0.18
                    let z = 0.10 + sin(t * .pi) * 0.20
                    for rib in -1...1 {
                        appendParticle(x, y + Float(rib) * 0.024, z, marker: 2, kind: 2)
                    }
                }
            }

            // Teal neck-leaf cape: a curved collar and two gently falling tips.
            for i in 0..<84 {
                let t = Float(i) / 83
                let angle = (t - 0.5) * .pi * 1.45
                let x = sin(angle) * 0.62
                let y = -0.43 - cos(angle) * 0.10
                let z = 0.59 + cos(angle) * 0.075
                appendParticle(x, y, z, marker: 2, kind: 3)
                appendParticle(x * 1.045, y - 0.035, z - 0.015, marker: 2, kind: 3)
            }
            for side in [-1 as Float, 1] {
                for i in 0..<22 {
                    let t = Float(i) / 21
                    appendParticle(side * (0.48 + t * 0.14), -0.48 - t * 0.34, 0.53 - t * 0.09, marker: 2, kind: 3)
                }
            }

            // A small chest star, kept subtle and built entirely from particles.
            for edge in 0..<10 {
                let angle = -Float.pi / 2 + Float(edge) * Float.pi / 5
                let radius: Float = edge.isMultiple(of: 2) ? 0.078 : 0.036
                let x = cos(angle) * radius
                let y = -0.13 + sin(angle) * radius
                let nextAngle = -Float.pi / 2 + Float(edge + 1) * Float.pi / 5
                let nextRadius: Float = (edge + 1).isMultiple(of: 2) ? 0.078 : 0.036
                let nextX = cos(nextAngle) * nextRadius
                let nextY = -0.13 + sin(nextAngle) * nextRadius
                for step in 0..<5 {
                    let t = Float(step) / 5
                    appendParticle(x + (nextX - x) * t, y + (nextY - y) * t, 0.79, marker: 2, kind: 4)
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
            let now = Float(CACurrentMediaTime() - start)
            let actionValue: Float
            switch action {
            case .some(.rest): actionValue = 1
            case .some(.observe): actionValue = 2
            case .some(.stretch): actionValue = 3
            case .some(.acknowledgeTouch): actionValue = 4
            case .some(.breathe), .some(.supportivePresence): actionValue = 5
            case .some(.blink): actionValue = 6
            case .some(.adjustCape): actionValue = 7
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
                viewportScale: 720 / max(1, Float(view.drawableSize.height))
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
