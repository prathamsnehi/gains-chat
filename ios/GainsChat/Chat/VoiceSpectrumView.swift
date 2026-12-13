import SwiftUI

struct VoiceSpectrumView: UIViewRepresentable {
    let generating: Bool
    let typingBeat: UInt
    let voiceLevel: CGFloat
    let cornerRadius: CGFloat

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.colorScheme) private var colorScheme
    @Environment(\.colorSchemeContrast) private var contrast
    @Environment(\.isSectionActive) private var isSectionActive

    func makeUIView(context: Context) -> VoiceSpectrumSurface {
        VoiceSpectrumSurface(frame: .zero, device: nil)
    }

    func updateUIView(_ view: VoiceSpectrumSurface, context: Context) {
        view.configure(
            generating: generating,
            typingBeat: typingBeat,
            voiceLevel: Float(voiceLevel),
            reduceMotion: reduceMotion,
            lightAppearance: colorScheme == .light,
            accent: AppPalette.accentRGB(for: colorScheme, contrast: contrast),
            cornerRadius: Float(cornerRadius),
            isSectionActive: isSectionActive
        )
    }
}
