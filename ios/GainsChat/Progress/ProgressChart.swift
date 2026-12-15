import SwiftUI
import Charts
import GainsCore

struct ProgressChart: View {
    var points: [ChartPoint]
    @Binding var selection: String?
    var isExerciseDetail = false
    var average: Double? = nil
    var interactive = true
    @State private var selectedPosition: Double?

    private struct IndexedPoint: Identifiable {
        let index: Int
        let point: ChartPoint
        var id: String { point.id }
        var position: Double { Double(index) }
    }

    var body: some View {
        plotted
            .frame(height: AppMetrics.chartHeight)
            .onChange(of: selection) { newID in
                if newID != nil {
                    Haptics.selection()
                }
            }
            .accessibilityElement(children: .ignore)
            .accessibilityLabel("Progress chart")
            .accessibilityValue(accessibilityValue)
            .accessibilityAdjustableAction(step)
            .accessibilityHint(isExerciseDetail
                ? "Adjust to move between points. Open Log for set history."
                : "Adjust to move between points. History lists every value.")
    }

    private var indexedPoints: [IndexedPoint] {
        points.enumerated().map { IndexedPoint(index: $0.offset, point: $0.element) }
    }

    private var selectedItem: IndexedPoint? {
        guard let selection else { return nil }
        return indexedPoints.first { $0.id == selection }
    }

    private var yDomain: ClosedRange<Double> {
        ChartGeometry.paddedDomain(for: points.map(\.estimatedOneRepMax))
    }

    private var marks: some View {
        let items = indexedPoints
        let domain = yDomain
        let selected = selectedItem

        return Chart {
            if let average, points.count > 1 {
                RuleMark(y: .value("Average", average))
                    .foregroundStyle(Color.secondary.opacity(0.45))
                    .lineStyle(StrokeStyle(lineWidth: 1, dash: [4, 4]))
                    .annotation(position: .top, alignment: .trailing, spacing: 2) {
                        Text("Avg")
                            .font(.caption2.weight(.medium))
                            .foregroundStyle(.secondary)
                    }
            }

            if points.count > 1 {
                ForEach(items) { item in
                    AreaMark(
                        x: .value("Entry", item.position),
                        yStart: .value("Floor", domain.lowerBound),
                        yEnd: .value("Value", item.point.estimatedOneRepMax)
                    )
                    .foregroundStyle(
                        LinearGradient(
                            colors: [AppPalette.accent.opacity(0.20), .clear],
                            startPoint: .top,
                            endPoint: .bottom
                        )
                    )
                }

                ForEach(items) { item in
                    LineMark(
                        x: .value("Entry", item.position),
                        y: .value("Value", item.point.estimatedOneRepMax)
                    )
                    .foregroundStyle(AppPalette.accent)
                    .lineStyle(StrokeStyle(lineWidth: 2.5, lineCap: .round, lineJoin: .round))
                }
            }

            if let selected {
                RuleMark(x: .value("Selected", selected.position))
                    .foregroundStyle(Color.secondary.opacity(0.55))
                    .lineStyle(StrokeStyle(lineWidth: 1, dash: [3, 3]))
            }

            ForEach(items) { item in
                if item.id != selection && (points.count <= 12 || item.point.dayNumber != nil) {
                    PointMark(
                        x: .value("Entry", item.position),
                        y: .value("Value", item.point.estimatedOneRepMax)
                    )
                    .foregroundStyle(AppPalette.accent)
                    .symbolSize(points.count == 1 ? 56 : 18)
                }
            }

            if let selected {
                PointMark(
                    x: .value("Entry", selected.position),
                    y: .value("Value", selected.point.estimatedOneRepMax)
                )
                .symbol {
                    ZStack {
                        Circle()
                            .fill(AppPalette.accent.opacity(0.22))
                            .frame(width: 14, height: 14)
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
        .chartXScale(
            domain: points.count == 1 ? -0.5...0.5 : 0...Double(max(1, points.count - 1)),
            range: .plotDimension(padding: 8)
        )
        .chartYScale(domain: domain)
        .chartXAxis {
            AxisMarks(values: tickPositions) { value in
                AxisValueLabel {
                    if let position = value.as(Double.self), points.indices.contains(Int(position)) {
                        Text(axisLabel(points[Int(position)]))
                            .font(.caption2)
                            .foregroundStyle(.secondary)
                    }
                }
            }
        }
        .chartYAxis {
            AxisMarks(position: .trailing, values: .automatic(desiredCount: 4)) { _ in
                AxisGridLine(stroke: StrokeStyle(lineWidth: 0.5, dash: [3, 3]))
                    .foregroundStyle(Color.primary.opacity(0.07))
                AxisValueLabel()
                    .font(.caption2)
                    .foregroundStyle(Color.secondary)
            }
        }
    }

    // Label real entries, including both endpoints, without packing dates together.
    private var tickPositions: [Double] {
        let count = min(points.count, singleDay ? 6 : 4)
        guard count > 1 else { return points.isEmpty ? [] : [0] }
        let step = Double(points.count - 1) / Double(count - 1)
        return Array(Set((0..<count).map { (Double($0) * step).rounded() })).sorted()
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
        if !interactive {
            marks
        } else if #available(iOS 17, *) {
            marks
                .chartXSelection(value: $selectedPosition)
                .onChange(of: selectedPosition) { _, position in
                    selection = position.flatMap { entryID(at: $0) }
                }
                .onChange(of: selection) { _, id in
                    if id == nil { selectedPosition = nil }
                }
        } else {
            marks.chartOverlay { proxy in
                GeometryReader { geometry in
                    Rectangle().fill(.clear).contentShape(Rectangle())
                        .gesture(
                            DragGesture(minimumDistance: 0)
                                .onChanged { value in
                                    let x = value.location.x - geometry[proxy.plotAreaFrame].minX
                                    if let position: Double = proxy.value(atX: x) {
                                        selection = entryID(at: position)
                                    }
                                }
                                .onEnded { _ in
                                    selection = nil
                                }
                        )
                }
            }
        }
    }

    private var accessibilityValue: String {
        let point = points.first { $0.id == selection } ?? points.last
        guard let point else { return "No values" }
        let amount = ChartGeometry.number(point.estimatedOneRepMax)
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
