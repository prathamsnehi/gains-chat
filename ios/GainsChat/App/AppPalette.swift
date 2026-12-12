import SwiftUI

enum AppPalette {
    static let accent = Color(uiColor: .systemBlue)
    static let canvas = Color(uiColor: UIColor { traits in
        traits.userInterfaceStyle == .dark
            ? UIColor(red: 0.09, green: 0.085, blue: 0.08, alpha: 1)
            : UIColor(red: 0.965, green: 0.953, blue: 0.925, alpha: 1)
    })
    static let surface = Color(uiColor: UIColor { traits in
        traits.userInterfaceStyle == .dark
            ? UIColor(red: 0.16, green: 0.15, blue: 0.14, alpha: 1)
            : UIColor.white
    })
    static let userFill = Color(uiColor: UIColor { traits in
        traits.userInterfaceStyle == .dark
            ? UIColor(white: 1, alpha: 0.12)
            : UIColor(red: 0.90, green: 0.89, blue: 0.86, alpha: 1)
    })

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
