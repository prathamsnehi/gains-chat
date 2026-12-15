import SwiftUI
import UIKit

struct AsciiPulseView: UIViewRepresentable {
    var style: AsciiPulseStyle
    var reduceMotion: Bool
    var snapshot: UIImage? = nil
    @Environment(\.colorScheme) private var colorScheme
    @Environment(\.colorSchemeContrast) private var contrast
    @Environment(\.isSectionActive) private var isSectionActive

    func makeUIView(context: Context) -> AsciiPulseSurface {
        let view = AsciiPulseSurface(frame: .zero, device: nil)
        view.setContentHuggingPriority(.defaultLow, for: .horizontal)
        view.setContentHuggingPriority(.defaultLow, for: .vertical)
        view.setContentCompressionResistancePriority(.defaultLow, for: .horizontal)
        view.setContentCompressionResistancePriority(.defaultLow, for: .vertical)
        return view
    }

    func updateUIView(_ view: AsciiPulseSurface, context: Context) {
        let accent = AppPalette.accentRGB(for: colorScheme, contrast: contrast)
        view.configure(
            style: style,
            reduceMotion: reduceMotion,
            accent: accent,
            snapshot: snapshot,
            isSectionActive: isSectionActive
        )
    }
}
