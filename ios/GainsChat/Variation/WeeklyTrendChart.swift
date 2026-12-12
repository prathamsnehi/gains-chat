import Charts
import SwiftUI

struct WeeklyTrendChart: View {
    var points: [TrendPoint]
    var exercise: String
    var sentence: String

    var body: some View {
        Chart(points) { point in
            LineMark(
                x: .value("Date", point.date),
                y: .value("Weight", point.weight)
            )
            .foregroundStyle(AppPalette.accent)
            PointMark(
                x: .value("Date", point.date),
                y: .value("Weight", point.weight)
            )
            .foregroundStyle(AppPalette.accent)
        }
        .chartYScale(domain: domain)
        .chartXAxis {
            AxisMarks(values: .automatic(desiredCount: min(points.count, 4)))
        }
        .frame(height: 180)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(exercise) trend")
        .accessibilityValue(sentence)
    }

    private var domain: ClosedRange<Double> {
        let weights = points.map(\.weight)
        let low = weights.min() ?? 0
        let high = weights.max() ?? low
        let pad = max(8, (high - low) * 0.25)
        return (low - pad)...(high + pad)
    }
}
