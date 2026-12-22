import SwiftUI
import MetalKit
import QuartzCore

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
        context.coordinator.expansionBaseScale = Float(max(0.05, min(1, expansionBaseScale)))
        view.isPaused = !isActive
        view.preferredFramesPerSecond = reduceMotion ? 1 : ((isFocusActive || prefersReducedCadence) ? 30 : 60)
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
            var padding: Float = 0
        }

        private var device: MTLDevice?
        private var queue: MTLCommandQueue?
        private var pipeline: MTLRenderPipelineState?
        private var depthState: MTLDepthStencilState?
        private var particles: MTLBuffer?
        private var particleCount = 0
        private var start = CACurrentMediaTime()
        var action: MoriAction?
        var chatPhase: MoriChatPhase = .idle
        var energyBand: MoriEnergyBand = .balanced
        var motionIntensity: Float = 0.35
        var isFocusActive = false
        var reduceMotion = false
        var prefersReducedCadence = false
        var expansion: Float = 0
        var expansionAnchor = SIMD2<Float>(0.5, 0.5)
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
            depthDescriptor.depthCompareFunction = .less
            depthDescriptor.isDepthWriteEnabled = true
            depthState = device.makeDepthStencilState(descriptor: depthDescriptor)

            // Fibonacci sphere for an even, organic 3-D body distribution.
            let count = 1500
            let golden = Float.pi * (3 - sqrt(Float(5)))
            var values: [Particle] = []
            values.reserveCapacity(count + 100)
            for i in 0..<count {
                let y = 1 - (Float(i) / Float(count - 1)) * 2
                let radius = sqrt(max(0, 1 - y * y))
                let theta = golden * Float(i)
                let x = cos(theta) * radius
                let z = sin(theta) * radius
                let organic = 0.82 + 0.12 * sin(Float(i) * 0.37)
                values.append(Particle(
                    position: SIMD4<Float>(x * organic, y * 1.08 * organic, z * 0.78 * organic, 0),
                    seed: SIMD4<Float>(Float(i) * 0.173, 0.0, 0.0, 0.0)
                ))
            }
            // Two unmistakable eyes on the front hemisphere, each made of
            // tightly grouped dark particles rather than a flat drawn shape.
            for eyeX in [-0.27 as Float, 0.27] {
                for row in -2...2 {
                    for col in -2...2 where row * row + col * col <= 5 {
                        let x = eyeX + Float(col) * 0.018
                        let y = 0.18 + Float(row) * 0.018
                        let z = sqrt(max(0.01, 1 - x*x - y*y)) * 0.80
                        values.append(Particle(
                            position: SIMD4<Float>(x, y, z, 1),
                            seed: SIMD4<Float>(Float(values.count) * 0.13, 1, 0, 0)
                        ))
                    }
                }
            }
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
                time: reduceMotion ? 0 : now,
                intensity: reduceMotion ? 0 : motionIntensity * (isFocusActive ? 0.42 : 1),
                action: actionValue,
                chat: chatValue,
                energy: energy,
                aspect: Float(view.drawableSize.width / max(1, view.drawableSize.height)),
                expansion: expansion,
                anchorX: expansionAnchor.x,
                anchorY: expansionAnchor.y,
                baseScale: expansionBaseScale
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
