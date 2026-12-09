import SwiftUI
import UIKit

struct AsciiPulseView: UIViewRepresentable {
    var style: AsciiPulseStyle
    var reduceMotion: Bool
    var snapshot: UIImage? = nil
    @Environment(\.colorScheme) private var colorScheme

    func makeUIView(context: Context) -> AsciiPulseSurface {
        let view = AsciiPulseSurface(frame: .zero, device: nil)
        view.setContentHuggingPriority(.defaultLow, for: .horizontal)
        view.setContentHuggingPriority(.defaultLow, for: .vertical)
        view.setContentCompressionResistancePriority(.defaultLow, for: .horizontal)
        view.setContentCompressionResistancePriority(.defaultLow, for: .vertical)
        return view
    }

    func updateUIView(_ view: AsciiPulseSurface, context: Context) {
        _ = colorScheme
        let accent = UIColor(AppPalette.accent).resolvedColor(with: view.traitCollection)
        view.configure(style: style, reduceMotion: reduceMotion, accent: accent, snapshot: snapshot)
    }
}
