import Charts
import SwiftUI

struct FloorChart: View {
    var points: [FloorPlotPoint]
    @Binding var selection: String?
    var unitLabel: String
    @State private var selectedDate: Date?

    var body: some View {
        plotted
            .frame(height: AppMetrics.floorChartHeight)
            .accessibilityElement(children: .ignore)
            .accessibilityLabel("Progress chart")
            .accessibilityValue(accessibilityValue)
            .accessibilityAdjustableAction(step)
            .accessibilityHint("Adjust to move between points. The large number matches the selected point.")
    }

    private var marks: some View {
        Chart(points) { point in
            LineMark(
                x: .value("Date", point.date),
                y: .value("Value", point.value)
            )
            .foregroundStyle(AppPalette.accent)
            .lineStyle(StrokeStyle(lineWidth: 4, lineCap: .round))
            if point.id == selection {
                RuleMark(x: .value("Selected", point.date))
                    .foregroundStyle(.secondary)
            }
            if showsLabel(point) {
                PointMark(
                    x: .value("Date", point.date),
                    y: .value("Value", point.value)
                )
                .foregroundStyle(AppPalette.accent)
                .symbolSize(point.id == selection ? 160 : 100)
                .annotation(position: .top, spacing: 4) {
                    Text(point.mark)
                        .font(.title3.bold())
                        .monospacedDigit()
                        .foregroundStyle(AppPalette.accent)
                }
            } else {
                PointMark(
                    x: .value("Date", point.date),
                    y: .value("Value", point.value)
                )
                .foregroundStyle(AppPalette.accent)
                .symbolSize(70)
            }
        }
        .chartYScale(domain: domain)
        .chartYAxisLabel(unitLabel)
        .chartYAxis {
            AxisMarks(position: .leading, values: .automatic(desiredCount: 3))
        }
    }

    @ViewBuilder
    private var plotted: some View {
        if #available(iOS 17, *) {
            marks
                .chartXSelection(value: $selectedDate)
                .onChange(of: selectedDate) { _, date in
                    selection = date.flatMap { nearest(to: $0)?.id }
                }
        } else {
            marks
        }
    }

    private var domain: ClosedRange<Double> {
        let values = points.map(\.value)
        let low = values.min() ?? 0
        let high = values.max() ?? 0
        let span = max(high - low, max(high, 1) * 0.12, 8)
        let lower = low - span * 0.35
        let upper = high + span * 0.95
        return lower < upper ? lower...upper : low...(low + 1)
    }

    private func showsLabel(_ point: FloorPlotPoint) -> Bool {
        if points.count <= 8 { return true }
        if point.id == selection { return true }
        return selection == nil && point.id == points.last?.id
    }

    private var accessibilityValue: String {
        let point = points.first { $0.id == selection } ?? points.last
        guard let point else { return "No values" }
        let when = point.date.formatted(.dateTime.month(.abbreviated).day().year())
        return "\(when), \(point.headline) \(unitLabel)"
    }

    private func nearest(to date: Date) -> FloorPlotPoint? {
        points.min { abs($0.date.timeIntervalSince(date)) < abs($1.date.timeIntervalSince(date)) }
    }

    private func step(_ direction: AccessibilityAdjustmentDirection) {
        guard !points.isEmpty else { return }
        let current = points.firstIndex { $0.id == selection }
        let next: Int
        switch direction {
        case .increment:
            next = min(points.count - 1, (current ?? -1) + 1)
        case .decrement:
            next = max(0, (current ?? points.count) - 1)
        @unknown default:
            return
        }
        selection = points[next].id
    }
}
