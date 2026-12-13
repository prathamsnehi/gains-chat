import Charts
import SwiftUI

struct SessionOutlineChart: View {
    var sessions: [SetAnalysis.Session]
    var unitLabel: String

    var body: some View {
        VStack(alignment: .leading, spacing: 2) {
            Text("1RM · \(sessions.count) sessions")
                .font(.caption)
                .foregroundStyle(.secondary)
            Chart(Array(sessions.enumerated()), id: \.element.id) { index, session in
                LineMark(
                    x: .value("Session", index),
                    y: .value("Estimated max", session.estimatedMax)
                )
                .foregroundStyle(AppPalette.accent)
                .interpolationMethod(.linear)
                .lineStyle(StrokeStyle(lineWidth: 2))
                PointMark(
                    x: .value("Session", index),
                    y: .value("Estimated max", session.estimatedMax)
                )
                .foregroundStyle(AppPalette.accent)
                .symbolSize(index == sessions.count - 1 ? 44 : 14)
            }
            .chartXScale(range: .plotDimension(padding: 5))
            .chartXAxis(.hidden)
            .chartYAxis(.hidden)
            .chartLegend(.hidden)
            .chartYScale(domain: domain)
            .frame(height: 48)
        }
        .frame(minWidth: 108, maxWidth: .infinity, alignment: .leading)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Estimated max, last \(sessions.count) sessions")
        .accessibilityValue(summary)
        .accessibilityIdentifier("sessionOutline")
    }

    private var domain: ClosedRange<Double> {
        let values = sessions.map(\.estimatedMax)
        guard let low = values.min(), let high = values.max() else { return 0...1 }
        let pad = max(4, (high - low) * 0.25)
        return (low - pad)...(high + pad)
    }

    private var summary: String {
        guard let first = sessions.first, let last = sessions.last else { return "No sets" }
        let start = first.estimatedMax.formatted(.number.precision(.fractionLength(0...1)))
        let end = last.estimatedMax.formatted(.number.precision(.fractionLength(0...1)))
        return "From \(start) \(unitLabel) to \(end) \(unitLabel)"
    }
}
