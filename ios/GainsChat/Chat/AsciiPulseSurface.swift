import MetalKit
import UIKit

final class AsciiPulseSurface: MTKView, MTKViewDelegate {
    private var pipeline: MTLRenderPipelineState?
    private var commandQueue: MTLCommandQueue?
    private var origin = CACurrentMediaTime()
    private var pulseStyle: AsciiPulseStyle?
    private var reduceMotion = false
    private var isSectionActive = true
    private var finishedOneShot = false
    private var tint = SIMD3<Float>.zero
    private var contentTexture: MTLTexture?
    private var clearTexture: MTLTexture?
    private var snapshotID: ObjectIdentifier?

    override init(frame: CGRect, device: MTLDevice?) {
        let context = MetalPulseContext.shared
        let resolvedDevice = device ?? context.device
        super.init(frame: frame, device: resolvedDevice)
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

        if let resolvedDevice, resolvedDevice.registryID == context.device?.registryID {
            commandQueue = context.commandQueue
            pipeline = context.asciiPulsePipeline(pixelFormat: colorPixelFormat)
            clearTexture = context.clearTexture
        } else if let resolvedDevice {
            commandQueue = resolvedDevice.makeCommandQueue()
            pipeline = MetalPulseContext.makeAsciiPulsePipeline(device: resolvedDevice, pixelFormat: colorPixelFormat)
            clearTexture = MetalPulseContext.makeClearTexture(device: resolvedDevice)
        }
        contentTexture = clearTexture
        delegate = self
    }

    required init(coder: NSCoder) {
        fatalError("AsciiPulseSurface is created in code")
    }

    override func didMoveToWindow() {
        super.didMoveToWindow()
        updatePlaybackState()
    }

    func configure(
        style: AsciiPulseStyle,
        reduceMotion: Bool,
        accent: SIMD3<Float>,
        snapshot: UIImage?,
        isSectionActive: Bool = true
    ) {
        self.reduceMotion = reduceMotion
        self.isSectionActive = isSectionActive
        tint = accent
        updateSnapshot(snapshot)
        if style != pulseStyle {
            pulseStyle = style
            origin = CACurrentMediaTime()
            finishedOneShot = false
        }
        updatePlaybackState()
    }

    private func updatePlaybackState() {
        let maxFPS = window?.screen.maximumFramesPerSecond ?? 60
        preferredFramesPerSecond = pulseStyle == .ambient ? 30 : maxFPS

        if reduceMotion {
            isPaused = true
            enableSetNeedsDisplay = true
            setNeedsDisplay()
            return
        }
        guard window != nil, isSectionActive, !finishedOneShot, pulseStyle != nil else {
            isPaused = true
            enableSetNeedsDisplay = true
            return
        }
        enableSetNeedsDisplay = false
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

        let styleRaw = pulseStyle?.raw ?? -1
        let elapsed = Float(CACurrentMediaTime() - origin)
        var uniforms = PulseUniforms(
            metrics: SIMD4(
                Float(drawableSize.width),
                Float(drawableSize.height),
                elapsed,
                styleRaw
            ),
            tint: SIMD4(tint.x, tint.y, tint.z, reduceMotion ? 1 : 0),
            // Convert the card's point-space geometry to drawable pixels.
            card: SIMD2(Float(drawableSize.width / max(bounds.width, 1)),
                        Float(AsciiPulseStyle.loggedSetDuration))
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

        switch pulseStyle {
        case .reveal where elapsed > Float(AsciiPulseStyle.revealDuration) + 0.05:
            finishedOneShot = true
            isPaused = true
        case .loggedSet where elapsed > Float(AsciiPulseStyle.loggedSetDuration) + 0.05:
            finishedOneShot = true
            isPaused = true
        default:
            break
        }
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
    var card: SIMD2<Float>
}
