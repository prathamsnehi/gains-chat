import Charts
import SwiftUI
import GainsCore

struct TrendSparkline: View {
    let points: [ChartPoint]

    var body: some View {
        let domain = ChartGeometry.paddedDomain(for: points.map(\.estimatedOneRepMax))
        let enumerated = Array(points.enumerated())

        Chart {
            ForEach(enumerated, id: \.element.id) { index, point in
                AreaMark(
                    x: .value("Session", index),
                    yStart: .value("Floor", domain.lowerBound),
                    yEnd: .value("Estimated 1RM", point.estimatedOneRepMax)
                )
                .foregroundStyle(
                    LinearGradient(
                        colors: [AppPalette.accent.opacity(0.16), .clear],
                        startPoint: .top,
                        endPoint: .bottom
                    )
                )
            }

            ForEach(enumerated, id: \.element.id) { index, point in
                LineMark(
                    x: .value("Session", index),
                    y: .value("Estimated 1RM", point.estimatedOneRepMax)
                )
                .foregroundStyle(AppPalette.accent)
                .lineStyle(StrokeStyle(lineWidth: 2.5, lineCap: .round, lineJoin: .round))
            }

            if let lastIndex = points.indices.last, let last = points.last {
                PointMark(
                    x: .value("Session", lastIndex),
                    y: .value("Estimated 1RM", last.estimatedOneRepMax)
                )
                .symbol {
                    ZStack {
                        Circle()
                            .fill(AppPalette.surface)
                            .frame(width: 10, height: 10)
                        Circle()
                            .fill(AppPalette.accent)
                            .frame(width: 6, height: 6)
                    }
                }
            }
        }
        .chartXAxis(.hidden)
        .chartYAxis(.hidden)
        .chartXScale(range: .plotDimension(padding: 6))
        .chartYScale(domain: domain)
        .frame(maxWidth: .infinity)
        .frame(height: 54)
    }
}
