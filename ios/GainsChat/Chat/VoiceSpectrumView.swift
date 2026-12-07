import SwiftUI

struct VoiceSpectrumView: UIViewRepresentable {
    var level: CGFloat
    var reduceMotion: Bool
    @Environment(\.colorScheme) private var colorScheme

    func makeUIView(context: Context) -> VoiceSpectrumSurface {
        let view = VoiceSpectrumSurface(frame: .zero, device: nil)
        view.setContentHuggingPriority(.defaultLow, for: .horizontal)
        view.setContentHuggingPriority(.defaultLow, for: .vertical)
        view.setContentCompressionResistancePriority(.defaultLow, for: .vertical)
        return view
    }

    func updateUIView(_ view: VoiceSpectrumSurface, context: Context) {
        _ = colorScheme
        let accent = UIColor(AppPalette.accent).resolvedColor(with: view.traitCollection)
        view.setLevel(Float(level), reduceMotion: reduceMotion, accent: accent)
    }
}
