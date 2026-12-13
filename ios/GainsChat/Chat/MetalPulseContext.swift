import Metal

@MainActor
final class MetalPulseContext {
    static let shared = MetalPulseContext()

    let device: MTLDevice?
    let commandQueue: MTLCommandQueue?
    let clearTexture: MTLTexture?

    private let library: MTLLibrary?
    private var asciiPipelines: [MTLPixelFormat: MTLRenderPipelineState] = [:]
    private var voicePipelines: [MTLPixelFormat: MTLRenderPipelineState] = [:]

    private init() {
        let device = MTLCreateSystemDefaultDevice()
        self.device = device
        commandQueue = device?.makeCommandQueue()
        library = device?.makeDefaultLibrary()
        clearTexture = Self.makeClearTexture(device: device)
    }

    func asciiPulsePipeline(pixelFormat: MTLPixelFormat) -> MTLRenderPipelineState? {
        if let cached = asciiPipelines[pixelFormat] { return cached }
        guard let device, let library,
              let pipeline = Self.makeAsciiPulsePipeline(device: device, library: library, pixelFormat: pixelFormat) else {
            return nil
        }
        asciiPipelines[pixelFormat] = pipeline
        return pipeline
    }

    func voiceSpectrumPipeline(pixelFormat: MTLPixelFormat) -> MTLRenderPipelineState? {
        if let cached = voicePipelines[pixelFormat] { return cached }
        guard let device, let library,
              let pipeline = Self.makeVoiceSpectrumPipeline(device: device, library: library, pixelFormat: pixelFormat) else {
            return nil
        }
        voicePipelines[pixelFormat] = pipeline
        return pipeline
    }

    static func makeAsciiPulsePipeline(
        device: MTLDevice,
        library: MTLLibrary? = nil,
        pixelFormat: MTLPixelFormat
    ) -> MTLRenderPipelineState? {
        guard let library = library ?? device.makeDefaultLibrary(),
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

    static func makeVoiceSpectrumPipeline(
        device: MTLDevice,
        library: MTLLibrary? = nil,
        pixelFormat: MTLPixelFormat
    ) -> MTLRenderPipelineState? {
        guard let library = library ?? device.makeDefaultLibrary(),
              let vertex = library.makeFunction(name: "voice_spectrum_vertex"),
              let fragment = library.makeFunction(name: "voice_spectrum_fragment") else { return nil }
        let descriptor = MTLRenderPipelineDescriptor()
        descriptor.vertexFunction = vertex
        descriptor.fragmentFunction = fragment
        descriptor.colorAttachments[0].pixelFormat = pixelFormat
        return try? device.makeRenderPipelineState(descriptor: descriptor)
    }

    static func makeClearTexture(device: MTLDevice?) -> MTLTexture? {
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
}
