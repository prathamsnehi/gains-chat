import MetalKit
import UIKit

final class AsciiPulseSurface: MTKView, MTKViewDelegate {
    private var pipeline: MTLRenderPipelineState?
    private var commandQueue: MTLCommandQueue?
    private var origin = CACurrentMediaTime()
    private var style: Float = -1
    private var reduceMotion = false
    private var accent = UIColor.systemBlue
    private var contentTexture: MTLTexture?
    private var clearTexture: MTLTexture?
    private var snapshotID: ObjectIdentifier?

    override init(frame: CGRect, device: MTLDevice?) {
        let device = device ?? MTLCreateSystemDefaultDevice()
        super.init(frame: frame, device: device)
        isOpaque = false
        backgroundColor = .clear
        layer.isOpaque = false
        colorPixelFormat = .bgra8Unorm
        clearColor = MTLClearColor(red: 0, green: 0, blue: 0, alpha: 0)
        framebufferOnly = false
        isPaused = true
        enableSetNeedsDisplay = true
        preferredFramesPerSecond = 60
        isUserInteractionEnabled = false
        commandQueue = device?.makeCommandQueue()
        pipeline = Self.makePipeline(device: device, pixelFormat: colorPixelFormat)
        clearTexture = Self.makeClearTexture(device: device)
        contentTexture = clearTexture
        delegate = self
    }

    required init(coder: NSCoder) {
        fatalError("AsciiPulseSurface is created in code")
    }

    func configure(style: AsciiPulseStyle, reduceMotion: Bool, accent: UIColor, snapshot: UIImage?) {
        self.reduceMotion = reduceMotion
        self.accent = accent
        updateSnapshot(snapshot)
        let next = style.raw
        if next != self.style {
            self.style = next
            origin = CACurrentMediaTime()
        }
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

        let elapsed = Float(CACurrentMediaTime() - origin)
        let tint = resolvedAccent()
        var uniforms = PulseUniforms(
            metrics: SIMD4(
                Float(drawableSize.width),
                Float(drawableSize.height),
                elapsed,
                style
            ),
            tint: SIMD4(tint.x, tint.y, tint.z, reduceMotion ? 1 : 0),
            // Convert the card's point-space geometry to drawable pixels.
            card: SIMD4(Float(drawableSize.width / max(bounds.width, 1)),
                        Float(AppMetrics.cardRadius), Float(AsciiPulseStyle.loggedSetDuration), 0)
        )
        guard let texture = contentTexture ?? clearTexture else {
            encoder.endEncoding()
            return
        }
        encoder.setRenderPipelineState(pipeline)
        encoder.setFragmentBytes(&uniforms, length: MemoryLayout<PulseUniforms>.stride, index: 0)
        encoder.setFragmentTexture(texture, index: 0)
        encoder.drawPrimitives(type: .triangle, vertexStart: 0, vertexCount: 3)
        encoder.endEncoding()
        buffer.present(drawable)
        buffer.commit()

        if style < 0.5, elapsed > Float(AsciiPulseStyle.revealDuration) + 0.05 {
            isPaused = true
        }
    }

    private static func makePipeline(device: MTLDevice?, pixelFormat: MTLPixelFormat) -> MTLRenderPipelineState? {
        guard let device, let library = device.makeDefaultLibrary(),
              let vertex = library.makeFunction(name: "ascii_pulse_vertex"),
              let fragment = library.makeFunction(name: "ascii_pulse_fragment") else { return nil }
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

    private static func makeClearTexture(device: MTLDevice?) -> MTLTexture? {
        guard let device else { return nil }
        let descriptor = MTLTextureDescriptor.texture2DDescriptor(
            pixelFormat: .rgba8Unorm,
            width: 1,
            height: 1,
            mipmapped: false
        )
        descriptor.usage = [.shaderRead]
        guard let texture = device.makeTexture(descriptor: descriptor) else { return nil }
        var pixel: [UInt8] = [0, 0, 0, 0]
        texture.replace(
            region: MTLRegionMake2D(0, 0, 1, 1),
            mipmapLevel: 0,
            withBytes: &pixel,
            bytesPerRow: 4
        )
        return texture
    }

    private func updateSnapshot(_ image: UIImage?) {
        let next = image.map(ObjectIdentifier.init)
        guard next != snapshotID else { return }
        snapshotID = next
        guard let image, let cgImage = image.cgImage, let device else {
            contentTexture = clearTexture
            return
        }
        contentTexture = Self.makeContentTexture(from: cgImage, device: device) ?? clearTexture
    }

    static func makeContentTexture(from image: CGImage, device: MTLDevice) -> MTLTexture? {
        // ImageRenderer can produce a grayscale card. Normalize its color space
        // and pixel layout before uploading so every snapshot is shader-readable.
        let width = image.width
        let height = image.height
        guard let colorSpace = CGColorSpace(name: CGColorSpace.sRGB),
              let bitmap = CGContext(data: nil, width: width, height: height, bitsPerComponent: 8,
                                     bytesPerRow: width * 4, space: colorSpace,
                                     bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue |
                                                 CGBitmapInfo.byteOrder32Big.rawValue),
              let pixels = bitmap.data else { return nil }
        bitmap.draw(image, in: CGRect(x: 0, y: 0, width: width, height: height))

        let descriptor = MTLTextureDescriptor.texture2DDescriptor(
            pixelFormat: .rgba8Unorm, width: width, height: height, mipmapped: false
        )
        descriptor.storageMode = .shared
        descriptor.usage = .shaderRead
        guard let texture = device.makeTexture(descriptor: descriptor) else { return nil }
        texture.replace(region: MTLRegionMake2D(0, 0, width, height), mipmapLevel: 0,
                        withBytes: pixels, bytesPerRow: bitmap.bytesPerRow)
        return texture
    }
}

private struct PulseUniforms {
    var metrics: SIMD4<Float>
    var tint: SIMD4<Float>
    var card: SIMD4<Float>
}

private extension AsciiPulseSurface {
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
