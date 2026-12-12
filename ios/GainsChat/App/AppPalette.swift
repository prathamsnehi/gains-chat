import SwiftUI

enum AppPalette {
    static let accent = Color(uiColor: .systemBlue)
    static let canvas = Color(uiColor: .systemGroupedBackground)
    static let surface = Color(uiColor: .secondarySystemGroupedBackground)

    static func accentRGB(in traits: UITraitCollection) -> SIMD3<Float> {
        let color = UIColor(accent).resolvedColor(with: traits)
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
