import Charts
import SwiftUI
import GainsCore

struct TrendSparkline: View {
    let points: [ChartPoint]

    var body: some View {
        Chart(Array(points.enumerated()), id: \.element.id) { index, point in
            LineMark(
                x: .value("Session", index),
                y: .value("Estimated 1RM", point.estimatedOneRepMax)
            )
            .lineStyle(StrokeStyle(lineWidth: 2.5, lineCap: .round, lineJoin: .round))
            if point.id == points.last?.id {
                PointMark(
                    x: .value("Session", index),
                    y: .value("Estimated 1RM", point.estimatedOneRepMax)
                )
                .symbolSize(48)
            }
        }
        .foregroundStyle(AppPalette.accent)
        .chartXAxis(.hidden)
        .chartYAxis(.hidden)
        .chartXScale(range: .plotDimension(padding: 5))
        .chartYScale(domain: domain)
        .frame(maxWidth: .infinity)
        .frame(height: 54)
    }

    private var domain: ClosedRange<Double> {
        let values = points.map(\.estimatedOneRepMax)
        guard let low = values.min(), let high = values.max() else { return 0...1 }
        let padding = max(high * 0.02, (high - low) * 0.2)
        return (low - padding)...(high + padding)
    }
}
