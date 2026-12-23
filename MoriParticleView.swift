import SwiftUI
import MetalKit
import QuartzCore

/// Shared epoch keeps the source card and full-screen transition renderer on
/// the same particle phase, avoiding a visible reset when the overlay appears.
private enum MoriParticleClock {
    static let epoch = CACurrentMediaTime()
}

/// Native Metal particle robot. SwiftUI owns layout and accessibility;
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

            // Particle-built compact robot: rounded-square head, connected torso,
            // side audio/optical pods, antenna, expressive eyes and a small core.
            // No legacy character artwork or leaf-shaped identity geometry is used.
            let count = 1900
            let golden = Float.pi * (3 - sqrt(Float(5)))
            var values: [Particle] = []
            values.reserveCapacity(3000)

            func appendParticle(_ x: Float, _ y: Float, _ z: Float, marker: Float, kind: Float = 0) {
                let phase = Float(values.count) * 0.137
                values.append(Particle(
                    position: SIMD4<Float>(x, y, z, marker),
                    seed: SIMD4<Float>(phase, kind, 0, 0)
                ))
            }

            func signedPower(_ value: Float, _ power: Float) -> Float {
                (value < 0 ? -1 : 1) * pow(abs(value), power)
            }

            // Large rounded-square robot head. A super-ellipsoid gives it a
            // friendly mechanical silhouette without referring to the former mascot.
            for i in 0..<count {
                let y = 1 - (Float(i) / Float(count - 1)) * 2
                let radius = sqrt(max(0, 1 - y * y))
                let theta = golden * Float(i)
                let sx = cos(theta) * radius
                let sz = sin(theta) * radius
                let x = signedPower(sx, 0.78) * 0.78
                let yy = 0.24 + signedPower(y, 0.78) * 0.68
                let z = signedPower(sz, 0.86) * 0.61
                appendParticle(x, yy, z, marker: 0)
            }

            // Compact lower chassis, partially tucked under the head.
            for i in 0..<560 {
                let y = 1 - (Float(i) / 559) * 2
                let radius = sqrt(max(0, 1 - y * y))
                let theta = golden * Float(i + count)
                let x = cos(theta) * radius * 0.43
                let yy = -0.78 + y * 0.48
                let z = sin(theta) * radius * 0.36
                appendParticle(x, yy, z, marker: 0)
            }

            // Short articulated shoulders/arms connect the silhouette.
            for side in [-1 as Float, 1] {
                for i in 0..<110 {
                    let t = Float(i) / 109
                    let angle = t * .pi * 2
                    let x = side * (0.39 + t * 0.27)
                    let y = -0.53 + cos(angle) * 0.12
                    let z = sin(angle) * 0.15
                    appendParticle(x, y, z, marker: 0)
                }
            }

            // Rounded side pods, like small robot audio/optical modules.
            for side in [-1 as Float, 1] {
                for i in 0..<88 {
                    let y = 1 - (Float(i) / 87) * 2
                    let radius = sqrt(max(0, 1 - y * y))
                    let theta = golden * Float(i + 2100)
                    let x = side * (0.83 + cos(theta) * radius * 0.13)
                    let yy = 0.24 + y * 0.19
                    let z = sin(theta) * radius * 0.17
                    appendParticle(x, yy, z, marker: 2, kind: 2)
                }
            }

            // A short antenna with a luminous terminal bead.
            for i in 0..<34 {
                let t = Float(i) / 33
                appendParticle(sin(t * .pi * 0.35) * 0.035, 0.88 + t * 0.22, 0.015, marker: 2, kind: 1)
            }
            for i in 0..<42 {
                let y = 1 - (Float(i) / 41) * 2
                let radius = sqrt(max(0, 1 - y * y))
                let theta = golden * Float(i + 2300)
                appendParticle(cos(theta) * radius * 0.075, 1.12 + y * 0.075, sin(theta) * radius * 0.075, marker: 2, kind: 5)
            }

            // Face: two clearly separated dark eye clusters with cyan inner pixels.
            for eyeX in [-0.275 as Float, 0.275] {
                for row in -3...3 {
                    for col in -3...3 where row * row + col * col <= 8 {
                        let x = eyeX + Float(col) * 0.018
                        let y = 0.29 + Float(row) * 0.018
                        appendParticle(x, y, 0.565, marker: 1)
                    }
                }
                for row in -1...1 {
                    for col in -1...1 where row * row + col * col <= 2 {
                        appendParticle(eyeX + Float(col) * 0.010, 0.29 + Float(row) * 0.010, 0.582, marker: 2, kind: 5)
                    }
                }
            }

            // A restrained curved mouth/status slit beneath the eyes.
            for i in 0..<38 {
                let t = Float(i) / 37
                let x = (t - 0.5) * 0.24
                let y = 0.055 - sin(t * .pi) * 0.025
                appendParticle(x, y, 0.585, marker: 2, kind: 4)
            }

            // Small illuminated chest reactor, not a decorative emblem.
            for i in 0..<54 {
                let angle = Float(i) / 54 * .pi * 2
                appendParticle(cos(angle) * 0.105, -0.76 + sin(angle) * 0.105, 0.355, marker: 2, kind: 3)
            }
            for i in 0..<14 {
                let t = Float(i) / 13
                appendParticle(0, -0.76 + (t - 0.5) * 0.12, 0.37, marker: 2, kind: 5)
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
