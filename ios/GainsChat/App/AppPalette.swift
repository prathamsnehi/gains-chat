import SwiftUI
import UIKit

enum AppPalette {
    static let accent = Color(uiColor: .systemBlue)
    static let canvas = Color(uiColor: .systemGroupedBackground)
    static let surface = Color(uiColor: .secondarySystemGroupedBackground)

    static let positive = accent
    static let negative = Color(uiColor: .systemRed)

    static let hairline = Color(uiColor: UIColor { traits in
        let high = traits.accessibilityContrast == .high
        if traits.userInterfaceStyle == .dark {
            return UIColor.white.withAlphaComponent(high ? 0.22 : 0.10)
        }
        return UIColor.black.withAlphaComponent(high ? 0.16 : 0.06)
    })

    static let accentTint = Color(uiColor: UIColor { traits in
        let alpha: CGFloat = traits.userInterfaceStyle == .dark ? 0.18 : 0.11
        return UIColor.systemBlue.resolvedColor(with: traits).withAlphaComponent(alpha)
    })

    static let accentBorder = Color(uiColor: UIColor { traits in
        let alpha: CGFloat = traits.userInterfaceStyle == .dark ? 0.36 : 0.24
        return UIColor.systemBlue.resolvedColor(with: traits).withAlphaComponent(alpha)
    })

    static let controlFill = Color(uiColor: UIColor { traits in
        if traits.userInterfaceStyle == .dark {
            return UIColor.white.withAlphaComponent(0.11)
        }
        return UIColor.black.withAlphaComponent(0.06)
    })

    static let scrim = Color(uiColor: UIColor { traits in
        UIColor.black.withAlphaComponent(traits.userInterfaceStyle == .dark ? 0.48 : 0.24)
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

    static func accentRGB(for colorScheme: ColorScheme, contrast: ColorSchemeContrast = .standard) -> SIMD3<Float> {
        let style = UITraitCollection(userInterfaceStyle: colorScheme == .dark ? .dark : .light)
        let accessibility = UITraitCollection(accessibilityContrast: contrast == .increased ? .high : .normal)
        return accentRGB(in: UITraitCollection(traitsFrom: [style, accessibility]))
    }
}
