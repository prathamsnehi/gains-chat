import SwiftUI

/// Static five-session previews need no axes, chart layout or selection machinery.
struct TrendSparkline: View {
    let values: [Double]
    var showsPrevious = false

    var body: some View {
        Canvas { context, size in
            guard values.count >= 2, size.width > 12 else { return }
            let domain = ChartGeometry.paddedDomain(for: values)
            let span = domain.upperBound - domain.lowerBound
            let step = (size.width - 12) / CGFloat(values.count - 1)
            let points = values.enumerated().map { index, value in
                CGPoint(x: 6 + step * CGFloat(index),
                        y: size.height * CGFloat((domain.upperBound - value) / span))
            }
            guard let first = points.first, let last = points.last else { return }

            if showsPrevious {
                let y = points[points.count - 2].y
                var rule = Path()
                rule.move(to: CGPoint(x: 0, y: y))
                rule.addLine(to: CGPoint(x: size.width, y: y))
                context.stroke(rule, with: .color(.secondary.opacity(0.28)),
                               style: StrokeStyle(lineWidth: 1, dash: [3, 3]))
            }

            var line = Path()
            line.addLines(points)
            var area = line
            area.addLine(to: CGPoint(x: last.x, y: size.height))
            area.addLine(to: CGPoint(x: first.x, y: size.height))
            area.closeSubpath()
            let accent = AppPalette.accent
            context.fill(area, with: .linearGradient(
                Gradient(colors: [accent.opacity(0.16), .clear]),
                startPoint: .zero, endPoint: CGPoint(x: 0, y: size.height)
            ))
            context.stroke(line, with: .color(accent),
                           style: StrokeStyle(lineWidth: showsPrevious ? 2.25 : 2.5,
                                              lineCap: .round, lineJoin: .round))
            func dot(_ point: CGPoint, radius: CGFloat, color: Color) {
                let circle = CGRect(x: point.x - radius, y: point.y - radius,
                                    width: radius * 2, height: radius * 2)
                context.fill(Path(ellipseIn: circle), with: .color(color))
            }
            if showsPrevious {
                for point in points.dropLast() {
                    dot(point, radius: 2, color: accent.opacity(0.35))
                }
            }
            dot(last, radius: 5, color: showsPrevious ? accent.opacity(0.22) : AppPalette.surface)
            dot(last, radius: 3, color: accent)
        }
        .frame(maxWidth: .infinity)
        .frame(height: showsPrevious ? 48 : 54)
        .accessibilityHidden(true)
    }
}
