import SwiftUI
import Charts
import GainsCore

struct ProgressChart: View {
    var points: [ChartPoint]
    @Binding var selection: String?
    var isExerciseDetail = false
    @State private var selectedPosition: Double?

    var body: some View {
        plotted
            .frame(height: AppMetrics.chartHeight)
            .accessibilityElement(children: .ignore)
            .accessibilityLabel("Progress chart")
            .accessibilityValue(accessibilityValue)
            .accessibilityAdjustableAction(step)
            .accessibilityHint(isExerciseDetail
                ? "Adjust to move between points. Open Log for set history."
                : "Adjust to move between points. History lists every value.")
    }

    private var marks: some View {
        Chart(Array(points.enumerated()), id: \.element.id) { index, point in
            let position = Double(index)
            if points.count == 1 || point.dayNumber != nil || point.id == selection {
                PointMark(
                    x: .value("Entry", position),
                    y: .value("Value", point.estimatedOneRepMax)
                )
                .foregroundStyle(AppPalette.accent)
                .symbolSize(CGFloat(point.id == selection ? 140 : (points.count == 1 ? 70 : 32)))
            }
            if point.id == selection {
                RuleMark(x: .value("Selected", position))
                    .foregroundStyle(.secondary)
            }
            AreaMark(
                x: .value("Entry", position),
                y: .value("Value", point.estimatedOneRepMax)
            )
            .foregroundStyle(AppPalette.accent.opacity(0.22))
            LineMark(
                x: .value("Entry", position),
                y: .value("Value", point.estimatedOneRepMax)
            )
            .foregroundStyle(AppPalette.accent)
            .lineStyle(StrokeStyle(lineWidth: 3, lineCap: .round))
        }
        .chartXScale(domain: points.count == 1 ? -0.5...0.5 : 0...Double(max(1, points.count - 1)))
        .chartXAxis {
            AxisMarks(values: tickPositions) { value in
                AxisGridLine()
                AxisValueLabel {
                    if let position = value.as(Double.self), points.indices.contains(Int(position)) {
                        Text(axisLabel(points[Int(position)]))
                    }
                }
            }
        }
        .chartYAxisLabel(points.last?.unit.label ?? "")
    }

    // Label real entries, including both endpoints, without packing dates together.
    private var tickPositions: [Double] {
        let count = min(points.count, singleDay ? 6 : 4)
        guard count > 1 else { return points.isEmpty ? [] : [0] }
        let step = Double(points.count - 1) / Double(count - 1)
        return (0..<count).map { (Double($0) * step).rounded() }
    }

    private var singleDay: Bool {
        guard let first = points.first, let last = points.last else { return false }
        return Calendar.current.isDate(first.performedAt, inSameDayAs: last.performedAt)
    }

    private func axisLabel(_ point: ChartPoint) -> String {
        if singleDay, points.count > 1, let number = point.dayNumber { return "#\(number)" }
        let day = point.performedAt.formatted(.dateTime.month(.abbreviated).day())
        return point.dayNumber.map { "\(day) #\($0)" } ?? day
    }

    @ViewBuilder
    private var plotted: some View {
        if #available(iOS 17, *) {
            marks
                .chartXSelection(value: $selectedPosition)
                .onChange(of: selectedPosition) { _, position in
                    selection = position.flatMap { entryID(at: $0) }
                }
        } else if isExerciseDetail {
            marks.chartOverlay { proxy in
                GeometryReader { geometry in
                    Rectangle().fill(.clear).contentShape(Rectangle())
                        .gesture(DragGesture(minimumDistance: 0).onChanged { value in
                            let x = value.location.x - geometry[proxy.plotAreaFrame].minX
                            if let position: Double = proxy.value(atX: x) {
                                selection = entryID(at: position)
                            }
                        })
                }
            }
        } else {
            marks
        }
    }

    private var accessibilityValue: String {
        let point = points.first { $0.id == selection } ?? points.last
        guard let point else { return "No values" }
        let amount = point.estimatedOneRepMax.formatted(.number.precision(.fractionLength(0...1)))
        return "\(point.dateLabel), \(amount) \(point.unit.label)"
    }

    private func entryID(at position: Double) -> String? {
        guard !points.isEmpty, position.isFinite else { return nil }
        let index = min(max(position.rounded(), 0), Double(points.count - 1))
        return points[Int(index)].id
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
