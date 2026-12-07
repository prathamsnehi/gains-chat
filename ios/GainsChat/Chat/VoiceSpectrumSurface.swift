import MetalKit
import UIKit

final class VoiceSpectrumSurface: MTKView, MTKViewDelegate {
    private var pipeline: MTLRenderPipelineState?
    private var commandQueue: MTLCommandQueue?
    private var started = CACurrentMediaTime()
    private var level: Float = 0
    private var reduceMotion = false
    private var accent = UIColor.systemBlue

    override init(frame: CGRect, device: MTLDevice?) {
        let device = device ?? MTLCreateSystemDefaultDevice()
        super.init(frame: frame, device: device)
        isOpaque = false
        backgroundColor = .clear
        layer.isOpaque = false
        colorPixelFormat = .bgra8Unorm
        clearColor = MTLClearColor(red: 0, green: 0, blue: 0, alpha: 0)
        framebufferOnly = false
        isPaused = false
        enableSetNeedsDisplay = false
        preferredFramesPerSecond = 60
        isUserInteractionEnabled = false
        commandQueue = device?.makeCommandQueue()
        pipeline = Self.makePipeline(device: device, pixelFormat: colorPixelFormat)
        delegate = self
    }

    required init(coder: NSCoder) {
        fatalError("VoiceSpectrumSurface is created in code")
    }

    func setLevel(_ level: Float, reduceMotion: Bool, accent: UIColor) {
        self.level = min(1, max(0, level))
        self.reduceMotion = reduceMotion
        self.accent = accent
        if reduceMotion {
            isPaused = true
            enableSetNeedsDisplay = true
            setNeedsDisplay()
            return
        }
        enableSetNeedsDisplay = false
        preferredFramesPerSecond = 60
        isPaused = false
    }

    func mtkView(_ view: MTKView, drawableSizeWillChange size: CGSize) {}

    func draw(in view: MTKView) {
        guard let drawable = currentDrawable,
              let descriptor = currentRenderPassDescriptor,
              let pipeline,
              let commandQueue,
              let buffer = commandQueue.makeCommandBuffer(),
              let encoder = buffer.makeRenderCommandEncoder(descriptor: descriptor) else { return }

        let tint = resolvedAccent()
        var uniforms = SpectrumUniforms(
            metrics: SIMD4(
                Float(drawableSize.width),
                Float(drawableSize.height),
                Float(CACurrentMediaTime() - started),
                level
            ),
            tint: SIMD4(tint.x, tint.y, tint.z, reduceMotion ? 1 : 0)
        )
        encoder.setRenderPipelineState(pipeline)
        encoder.setFragmentBytes(&uniforms, length: MemoryLayout<SpectrumUniforms>.stride, index: 0)
        encoder.drawPrimitives(type: .triangle, vertexStart: 0, vertexCount: 3)
        encoder.endEncoding()
        buffer.present(drawable)
        buffer.commit()
    }

    private static func makePipeline(device: MTLDevice?, pixelFormat: MTLPixelFormat) -> MTLRenderPipelineState? {
        guard let device, let library = device.makeDefaultLibrary(),
              let vertex = library.makeFunction(name: "voice_spectrum_vertex"),
              let fragment = library.makeFunction(name: "voice_spectrum_fragment") else { return nil }
        let descriptor = MTLRenderPipelineDescriptor()
        descriptor.vertexFunction = vertex
        descriptor.fragmentFunction = fragment
        descriptor.colorAttachments[0].pixelFormat = pixelFormat
        let attachment = descriptor.colorAttachments[0]
        attachment?.isBlendingEnabled = true
        attachment?.rgbBlendOperation = .add
        attachment?.alphaBlendOperation = .add
        attachment?.sourceRGBBlendFactor = .sourceAlpha
        attachment?.sourceAlphaBlendFactor = .one
        attachment?.destinationRGBBlendFactor = .oneMinusSourceAlpha
        attachment?.destinationAlphaBlendFactor = .oneMinusSourceAlpha
        return try? device.makeRenderPipelineState(descriptor: descriptor)
    }
}

private struct SpectrumUniforms {
    var metrics: SIMD4<Float>
    var tint: SIMD4<Float>
}

private extension VoiceSpectrumSurface {
    func resolvedAccent() -> SIMD3<Float> {
        let color = accent.resolvedColor(with: traitCollection)
        var red: CGFloat = 0
        var green: CGFloat = 0
        var blue: CGFloat = 0
        var alpha: CGFloat = 0
        guard color.getRed(&red, green: &green, blue: &blue, alpha: &alpha) else {
            return SIMD3(0, 0.478, 1)
        }
        return SIMD3(Float(red), Float(green), Float(blue))
    }
}
