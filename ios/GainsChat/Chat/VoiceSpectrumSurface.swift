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
    private var isSectionActive = true

    override init(frame: CGRect, device: MTLDevice?) {
        let context = MetalPulseContext.shared
        let resolvedDevice = device ?? context.device
        super.init(frame: frame, device: resolvedDevice)
        isOpaque = false
        backgroundColor = .clear
        layer.isOpaque = false
        colorPixelFormat = .bgra8Unorm
        clearColor = MTLClearColor(red: 0, green: 0, blue: 0, alpha: 0)
        isPaused = true
        enableSetNeedsDisplay = true
        preferredFramesPerSecond = 60
        isUserInteractionEnabled = false

        if let resolvedDevice, resolvedDevice.registryID == context.device?.registryID {
            commandQueue = context.commandQueue
            pipeline = context.voiceSpectrumPipeline(pixelFormat: colorPixelFormat)
        } else if let resolvedDevice {
            commandQueue = resolvedDevice.makeCommandQueue()
            pipeline = MetalPulseContext.makeVoiceSpectrumPipeline(device: resolvedDevice, pixelFormat: colorPixelFormat)
        }
        delegate = self
    }

    required init(coder: NSCoder) {
        fatalError("VoiceSpectrumSurface is created in code")
    }

    override func didMoveToWindow() {
        super.didMoveToWindow()
        preferredFramesPerSecond = window?.screen.maximumFramesPerSecond ?? 60
        syncPlayback(at: CACurrentMediaTime())
    }

    func configure(
        generating: Bool,
        typingBeat: UInt,
        voiceLevel: Float,
        reduceMotion: Bool,
        lightAppearance: Bool,
        accent: SIMD3<Float>,
        cornerRadius: Float,
        isSectionActive: Bool = true
    ) {
        let now = CACurrentMediaTime()
        self.accent = accent
        self.lightAppearance = lightAppearance
        self.cornerRadius = cornerRadius
        self.isSectionActive = isSectionActive
        preferredFramesPerSecond = window?.screen.maximumFramesPerSecond ?? 60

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
        syncPlayback(at: now)
        // A running surface draws its transparent last frame before pausing.
    }

    private func syncPlayback(at now: CFTimeInterval) {
        guard window != nil, isSectionActive else {
            isPaused = true
            enableSetNeedsDisplay = true
            return
        }
        if isPaused && (generating || voiceLevel > 0 || now - keyTimes.x < 1) {
            enableSetNeedsDisplay = false
            isPaused = false
        }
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
}

private struct SpectrumUniforms {
    var geometry: SIMD4<Float>
    var motion: SIMD4<Float>
    var input: SIMD4<Float>
    var tint: SIMD4<Float>
}
