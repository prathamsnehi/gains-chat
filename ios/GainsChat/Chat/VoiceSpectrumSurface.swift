import MetalKit

final class VoiceSpectrumSurface: MTKView, MTKViewDelegate {
    private var pipeline: MTLRenderPipelineState?
    private var commandQueue: MTLCommandQueue?
    private let origin = CACurrentMediaTime()
    private var keyTimes = SIMD3<Double>(repeating: -.infinity)
    private var previousBeat: UInt?
    private var generationStart = -Double.infinity
    private var generationEnd = -Double.infinity
    private var generating = false
    private var voiceLevel: Float = 0
    private var voiceEnd = -Double.infinity
    private var lastVoiceLevel: Float = 0
    private var accent = SIMD3<Float>.zero
    private var lightAppearance = false
    private var cornerRadius: Float = 0

    override init(frame: CGRect, device: MTLDevice?) {
        let device = device ?? MTLCreateSystemDefaultDevice()
        super.init(frame: frame, device: device)
        isOpaque = false
        backgroundColor = .clear
        layer.isOpaque = false
        colorPixelFormat = .bgra8Unorm
        clearColor = MTLClearColor(red: 0, green: 0, blue: 0, alpha: 0)
        isPaused = true
        enableSetNeedsDisplay = true
        preferredFramesPerSecond = 60
        isUserInteractionEnabled = false
        commandQueue = device?.makeCommandQueue()
        pipeline = Self.makePipeline(device: device, pixelFormat: colorPixelFormat)
        delegate = self
    }

    required init(coder: NSCoder) {
        fatalError("VoiceSpectrumSurface is created in code")
    }

    func configure(generating: Bool, typingBeat: UInt, voiceLevel: Float,
                   reduceMotion: Bool, lightAppearance: Bool, accent: SIMD3<Float>, cornerRadius: Float) {
        let now = CACurrentMediaTime()
        self.accent = accent
        self.lightAppearance = lightAppearance
        self.cornerRadius = cornerRadius

        if reduceMotion {
            keyTimes = SIMD3(repeating: -.infinity)
            generationStart = -.infinity
            generationEnd = -.infinity
            voiceEnd = -.infinity
            self.generating = false
            self.voiceLevel = 0
        } else {
            if generating != self.generating {
                if generating {
                    generationStart = now
                    keyTimes = SIMD3(repeating: -.infinity)
                } else {
                    generationEnd = now
                }
                self.generating = generating
            }
            if let previousBeat, typingBeat != previousBeat, !generating {
                keyTimes = SIMD3(now, keyTimes.x, keyTimes.y)
            }
            if self.voiceLevel > 0, voiceLevel == 0 {
                voiceEnd = now
                lastVoiceLevel = self.voiceLevel
            }
            self.voiceLevel = voiceLevel
        }
        previousBeat = typingBeat
        if isPaused && (self.generating || self.voiceLevel > 0 || now - keyTimes.x < 1) {
            enableSetNeedsDisplay = false
            isPaused = false
        }
        // A running surface draws its transparent last frame before pausing.
    }

    func mtkView(_ view: MTKView, drawableSizeWillChange size: CGSize) {}

    func draw(in view: MTKView) {
        guard let drawable = currentDrawable, let descriptor = currentRenderPassDescriptor,
              let pipeline, let buffer = commandQueue?.makeCommandBuffer(),
              let encoder = buffer.makeRenderCommandEncoder(descriptor: descriptor) else { return }

        let now = CACurrentMediaTime()
        let ages = SIMD3<Float>(SIMD3(repeating: now) - keyTimes)
        let generationAge = Float(now - generationStart)
        let wallStrength = min(generationAge / 0.12, 1) * (generating ? 1 : release(since: generationEnd, at: now))
        let voice = max(voiceLevel, lastVoiceLevel * release(since: voiceEnd, at: now))
        let active = wallStrength > 0 || generating || voice > 0 || ages.x < 1
        if active {
            var uniforms = SpectrumUniforms(
                geometry: SIMD4(Float(drawableSize.width), Float(drawableSize.height),
                                Float(drawableSize.width / max(bounds.width, 1)), cornerRadius),
                motion: SIMD4(Float(now - origin), generationAge.isFinite ? generationAge : 0,
                              wallStrength, voice),
                input: SIMD4(ages.x, ages.y, ages.z, lightAppearance ? 1 : 0),
                tint: SIMD4(accent, 1)
            )
            encoder.setRenderPipelineState(pipeline)
            encoder.setFragmentBytes(&uniforms, length: MemoryLayout<SpectrumUniforms>.stride, index: 0)
            encoder.drawPrimitives(type: .triangle, vertexStart: 0, vertexCount: 3)
        }
        encoder.endEncoding()
        buffer.present(drawable)
        buffer.commit()
        if !active {
            isPaused = true
            enableSetNeedsDisplay = true
        }
    }

    private func release(since end: CFTimeInterval, at now: CFTimeInterval) -> Float {
        Float(max(0, 1 - (now - end) / 0.26))
    }

    private static func makePipeline(device: MTLDevice?, pixelFormat: MTLPixelFormat) -> MTLRenderPipelineState? {
        guard let device, let library = device.makeDefaultLibrary(),
              let vertex = library.makeFunction(name: "voice_spectrum_vertex"),
              let fragment = library.makeFunction(name: "voice_spectrum_fragment") else { return nil }
        let descriptor = MTLRenderPipelineDescriptor()
        descriptor.vertexFunction = vertex
        descriptor.fragmentFunction = fragment
        descriptor.colorAttachments[0].pixelFormat = pixelFormat
        return try? device.makeRenderPipelineState(descriptor: descriptor)
    }
}

private struct SpectrumUniforms {
    var geometry: SIMD4<Float>
    var motion: SIMD4<Float>
    var input: SIMD4<Float>
    var tint: SIMD4<Float>
}
