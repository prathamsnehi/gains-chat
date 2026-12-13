import SwiftUI

struct SidebarBackdrop: View {
    let isVisible: Bool
    @Environment(\.colorScheme) private var colorScheme
    @Environment(\.scenePhase) private var scenePhase
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.accessibilityReduceTransparency) private var reduceTransparency
    @State private var start = Date.now

    var body: some View {
        AppPalette.surface
            .overlay {
                if !reduceTransparency {
                    let dark = colorScheme == .dark
                    LinearGradient(
                        colors: [.clear, AppPalette.accent.opacity(0.045), dark ? .black.opacity(0.6) : .clear],
                        startPoint: .topLeading, endPoint: .bottomTrailing
                    )
                    TimelineView(.animation(minimumInterval: 1.0 / 24, paused: !isVisible || reduceMotion || scenePhase != .active)) { timeline in
                        let time = reduceMotion ? 0 : timeline.date.timeIntervalSince(start)
                        Canvas { context, size in
                            Self.drawWaves(in: context, size: size, time: time, dark: dark)
                        }
                        .opacity(0.3)
                    }
                }
            }
            .clipped()
            .allowsHitTesting(false)
            .accessibilityHidden(true)
    }

    private static func drawWaves(in context: GraphicsContext, size: CGSize, time: Double, dark: Bool) {
        guard size.width > 0, size.height > 0 else { return }
        let ramp = Array(".:-=+*#%@")
        let glyphs = ramp.enumerated().map { index, character in
            let brightness = Double(index) / Double(ramp.count - 1)
            let color = Color(hue: 0.66 - 0.09 * brightness, saturation: 0.95 - 0.37 * brightness,
                              brightness: dark ? 1 : 0.78)
            return context.resolve(Text(String(character)).font(.system(size: 18, weight: .bold, design: .monospaced))
                .foregroundColor(color))
        }

        // Overscan so the blurred crests flow through both edges of the drawer.
        var cells: [(center: CGPoint, density: Double)] = []
        for x in stride(from: -30.0, through: size.width + 30, by: 12) {
            let u = x / size.width
            let crest = 0.77 - 0.19 * u + 0.085 * sin(4.6 * u - 0.48 * time)
            let echo = 0.83 + 0.105 * cos(3.9 * u + 0.35 * time)
            for y in stride(from: -30.0, through: size.height + 30, by: 19) {
                let v = y / size.height
                let ripple = 0.018 * sin(8 * u + 17 * v - 0.65 * time)
                let main = (v - crest + ripple) / 0.082
                let lower = (v - echo - ripple) / 0.065
                let upper = (v - crest + 0.52) / 0.11
                let density = exp(-main * main) + 0.68 * exp(-lower * lower) + 0.32 * exp(-upper * upper)
                guard density > 0.035 else { continue }
                cells.append((CGPoint(x: x, y: y), min(1, density)))
            }
        }

        // A broad blur carries the color. A faint second pass keeps the character shapes visible.
        func drawField(radius: CGFloat, opacity: Double) {
            var layer = context
            layer.addFilter(.blur(radius: radius))
            layer.opacity = opacity
            layer.drawLayer { field in
                for cell in cells {
                    let level = cell.density * Double(glyphs.count - 1)
                    let index = Int(level)
                    let blend = level - Double(index)
                    field.opacity = cell.density * (1 - blend)
                    field.draw(glyphs[index], at: cell.center)
                    if blend > 0 {
                        field.opacity = cell.density * blend
                        field.draw(glyphs[index + 1], at: cell.center)
                    }
                }
            }
        }
        drawField(radius: 16, opacity: dark ? 1 : 0.68)
        drawField(radius: 1.5, opacity: dark ? 0.42 : 0.27)
    }
}
