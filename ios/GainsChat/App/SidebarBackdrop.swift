import SwiftUI

struct SidebarBackdrop: View {
    let isVisible: Bool
    var progress: CGFloat = 1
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
                    ZStack {
                        // Soft GPU-composited atmospheric glow replaces the heavy blurred text layer.
                        RadialGradient(
                            colors: [
                                AppPalette.accent.opacity(dark ? 0.18 : 0.11),
                                AppPalette.accent.opacity(dark ? 0.05 : 0.03),
                                .clear,
                            ],
                            center: UnitPoint(x: 0.25, y: 0.82),
                            startRadius: 12,
                            endRadius: 340
                        )
                        TimelineView(.animation(minimumInterval: 1.0 / 30, paused: !isVisible || reduceMotion || scenePhase != .active)) { timeline in
                            let time = reduceMotion ? 0 : timeline.date.timeIntervalSince(start)
                            Canvas { context, size in
                                Self.drawWaves(in: context, size: size, time: time, dark: dark)
                            }
                            .opacity((dark ? 0.34 : 0.24) * Double(0.35 + 0.65 * min(1, max(0, progress))))
                        }
                        .mask {
                            LinearGradient(
                                stops: [
                                    .init(color: .clear, location: 0.0),
                                    .init(color: .clear, location: 0.26),
                                    .init(color: .white.opacity(0.65), location: 0.56),
                                    .init(color: .white, location: 1.0),
                                ],
                                startPoint: .top,
                                endPoint: .bottom
                            )
                        }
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
        let font = Font.system(size: 16, weight: .semibold, design: .monospaced)
        let glyphs = ramp.enumerated().map { index, character -> GraphicsContext.ResolvedText in
            let level = Double(index) / Double(ramp.count - 1)
            let color = AppPalette.accent.opacity(0.35 + 0.65 * level)
            let text: Text
            if #available(iOS 17, *) {
                text = Text(String(character)).font(font).foregroundStyle(color)
            } else {
                text = Text(String(character)).font(font).foregroundColor(color)
            }
            return context.resolve(text)
        }

        let startY = size.height * 0.32
        for x in stride(from: 6.0, through: size.width + 12, by: 14) {
            let u = x / size.width
            let crest = 0.77 - 0.17 * u + 0.075 * sin(4.4 * u - 0.45 * time)
            let echo = 0.85 + 0.095 * cos(3.7 * u + 0.32 * time)
            for y in stride(from: startY, through: size.height + 16, by: 20) {
                let v = y / size.height
                let ripple = 0.016 * sin(7.5 * u + 16 * v - 0.6 * time)
                let main = (v - crest + ripple) / 0.085
                let lower = (v - echo - ripple) / 0.07
                let upper = (v - crest + 0.38) / 0.11
                let density = min(1, exp(-main * main) + 0.65 * exp(-lower * lower) + 0.28 * exp(-upper * upper))
                guard density > 0.06 else { continue }
                let index = min(glyphs.count - 1, Int(density * Double(glyphs.count - 1)))
                var copy = context
                copy.opacity = density * (dark ? 1.0 : 0.88)
                copy.draw(glyphs[index], at: CGPoint(x: x, y: y))
            }
        }
    }
}
