import Charts
import SwiftUI

struct SessionOutlineChart: View {
    var sessions: [SetAnalysis.Session]
    var unitLabel: String

    var body: some View {
        let yDomain = domain
        VStack(alignment: .leading, spacing: 2) {
            Text("1RM · \(sessions.count) sessions")
                .font(.caption)
                .foregroundStyle(.secondary)
            Chart {
                if sessions.count >= 2 {
                    RuleMark(y: .value("Previous", sessions[sessions.count - 2].estimatedMax))
                        .foregroundStyle(Color.secondary.opacity(0.28))
                        .lineStyle(StrokeStyle(lineWidth: 1, dash: [3, 3]))
                }
                ForEach(Array(sessions.enumerated()), id: \.element.id) { index, session in
                    AreaMark(
                        x: .value("Session", index),
                        yStart: .value("Baseline", yDomain.lowerBound),
                        yEnd: .value("Estimated max", session.estimatedMax)
                    )
                    .foregroundStyle(
                        LinearGradient(
                            colors: [AppPalette.accent.opacity(0.15), .clear],
                            startPoint: .top,
                            endPoint: .bottom
                        )
                    )
                    .interpolationMethod(.linear)

                    LineMark(
                        x: .value("Session", index),
                        y: .value("Estimated max", session.estimatedMax)
                    )
                    .foregroundStyle(AppPalette.accent)
                    .interpolationMethod(.linear)
                    .lineStyle(StrokeStyle(lineWidth: 2.25, lineCap: .round, lineJoin: .round))

                    if index == sessions.count - 1 {
                        PointMark(
                            x: .value("Session", index),
                            y: .value("Estimated max", session.estimatedMax)
                        )
                        .foregroundStyle(AppPalette.accent.opacity(0.22))
                        .symbolSize(88)

                        PointMark(
                            x: .value("Session", index),
                            y: .value("Estimated max", session.estimatedMax)
                        )
                        .foregroundStyle(AppPalette.accent)
                        .symbolSize(34)
                    } else {
                        PointMark(
                            x: .value("Session", index),
                            y: .value("Estimated max", session.estimatedMax)
                        )
                        .foregroundStyle(AppPalette.accent.opacity(0.35))
                        .symbolSize(16)
                    }
                }
            }
            .chartXScale(range: .plotDimension(padding: 6))
            .chartXAxis(.hidden)
            .chartYAxis(.hidden)
            .chartLegend(.hidden)
            .chartYScale(domain: yDomain)
            .frame(height: 48)
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Estimated max, last \(sessions.count) sessions")
        .accessibilityValue(summary)
        .accessibilityIdentifier("sessionOutline")
    }

    private var domain: ClosedRange<Double> {
        ChartGeometry.paddedDomain(for: sessions.map(\.estimatedMax))
    }

    private var summary: String {
        guard let first = sessions.first, let last = sessions.last else { return "No sets" }
        let start = ChartGeometry.number(first.estimatedMax)
        let end = ChartGeometry.number(last.estimatedMax)
        return "From \(start) \(unitLabel) to \(end) \(unitLabel)"
    }
}
