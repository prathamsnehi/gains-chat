import SwiftUI

struct FloorReadout: View {
    var metric: FloorMetric
    var point: FloorPlotPoint
    var sentence: String
    var delta: Double
    var unitLabel: String
    var isSample: Bool
    @Binding var range: ChartRange
    @ScaledMetric(relativeTo: .largeTitle) private var numberSize: CGFloat = 52

    var body: some View {
        VStack(alignment: .leading, spacing: AppMetrics.stack) {
            ViewThatFits(in: .horizontal) {
                HStack(alignment: .firstTextBaseline, spacing: 8) {
                    headline
                    dateLabel
                    Spacer(minLength: 8)
                    FloorRangeMenu(range: $range)
                }
                VStack(alignment: .leading, spacing: 2) {
                    HStack(alignment: .firstTextBaseline, spacing: 8) {
                        headline
                        Spacer(minLength: 8)
                        FloorRangeMenu(range: $range)
                    }
                    dateLabel
                }
            }
            Text(sentence)
                .font(.title3)
                .foregroundStyle(deltaColor)
                .fixedSize(horizontal: false, vertical: true)
            if isSample {
                Text("Sample trend from this weight")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }
        }
    }

    private var headline: some View {
        FloorFigure(text: figure, size: numberSize)
            .accessibilityLabel("\(metric.title), \(figure)")
    }

    private var dateLabel: some View {
        Text(point.date.formatted(.dateTime.month(.abbreviated).day()))
            .font(.title2)
            .foregroundStyle(AppPalette.accent)
    }

    private var figure: String {
        metric == .bestSet ? point.headline : "\(point.headline) \(unitLabel)"
    }

    private var deltaColor: Color {
        if delta > 0.05 { return .green }
        if delta < -0.05 { return .orange }
        return .secondary
    }
}
