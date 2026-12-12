import SwiftUI

struct VoiceSpectrumView: UIViewRepresentable {
    let generating: Bool
    let typingBeat: UInt
    let voiceLevel: CGFloat
    let cornerRadius: CGFloat

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.colorScheme) private var colorScheme

    func makeUIView(context: Context) -> VoiceSpectrumSurface {
        VoiceSpectrumSurface(frame: .zero, device: nil)
    }

    func updateUIView(_ view: VoiceSpectrumSurface, context: Context) {
        view.configure(generating: generating, typingBeat: typingBeat, voiceLevel: Float(voiceLevel),
                       reduceMotion: reduceMotion, lightAppearance: colorScheme == .light,
                       accent: AppPalette.accentRGB(in: view.traitCollection), cornerRadius: Float(cornerRadius))
    }
}
