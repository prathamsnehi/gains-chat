import Charts
import SwiftUI
import GainsCore

struct GlanceChart: View {
    @Binding var range: ChartRange
    var lifts: [LiftRecord]
    var unit: WeightUnit
    @State private var selectedID: String?
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    private let orange = Color(red: 252 / 255, green: 76 / 255, blue: 2 / 255)
    private let ranges: [ChartRange] = [.oneWeek, .oneMonth, .threeMonths, .oneYear, .max]

    var body: some View {
        let buckets = GlanceSeries.buckets(lifts: lifts, range: range, unit: unit)
        let selected = buckets.first { $0.id == selectedID }
        VStack(alignment: .leading, spacing: 8) {
            Text("Volume")
                .font(.subheadline)
                .foregroundStyle(.secondary)
            Text(GlanceSeries.short(selected?.volume ?? buckets.reduce(0) { $0 + $1.volume }))
                .font(dynamicTypeSize.isAccessibilitySize ? .largeTitle.weight(.heavy) : .system(size: 56, weight: .heavy))
                .monospacedDigit()
                .lineLimit(1)
                .minimumScaleFactor(0.5)
                .foregroundStyle(.primary)
            Text(unit.label)
                .font(.subheadline)
                .foregroundStyle(.secondary)
            Text(selected.map(GlanceSeries.detail(for:)) ?? GlanceSeries.window(range: range, buckets: buckets))
                .font(.subheadline)
                .foregroundStyle(.secondary)
            plot(buckets, selected: selected)
                .frame(height: 200)
            rangeControls
        }
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("glanceChart")
        .animation(reduceMotion ? nil : .easeOut(duration: 0.2), value: selectedID)
        .onChange(of: range) { _ in selectedID = nil }
        .onChange(of: buckets.map(\.id)) { ids in
            if let selectedID, !ids.contains(selectedID) { self.selectedID = nil }
        }
    }

    private func plot(_ buckets: [GlanceBucket], selected: GlanceBucket?) -> some View {
        Chart(buckets) { bucket in
            BarMark(
                x: .value("When", bucket.id),
                y: .value("Volume", bucket.volume)
            )
            .foregroundStyle(barColor(bucket, selected: selected))
            .annotation(position: .top) {
                if showsLabel(bucket, among: buckets) {
                    Text(GlanceSeries.short(bucket.volume))
                        .font(.caption2.weight(.semibold))
                        .foregroundStyle(.primary)
                }
            }
        }
        .chartYScale(domain: 0...yDomain(buckets))
        .chartXAxis { xAxis(buckets) }
        .chartYAxis { yAxis }
        .chartLegend(.hidden)
        .chartOverlay { proxy in
            GeometryReader { geometry in
                Color.clear
                    .contentShape(Rectangle())
                    .onTapGesture { location in
                        press(at: location, proxy: proxy, geometry: geometry, buckets: buckets)
                    }
            }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Volume chart")
        .accessibilityValue(accessibilityValue(buckets, selected: selected))
        .accessibilityHint("Double tap and swipe up or down to move between points. The value and date are above the chart.")
        .accessibilityAdjustableAction { step($0, buckets: buckets) }
    }

    private var yAxis: some AxisContent {
        AxisMarks(position: .trailing, values: .automatic(desiredCount: 3)) { value in
            AxisGridLine(stroke: StrokeStyle(lineWidth: 0.5))
                .foregroundStyle(.secondary.opacity(0.25))
            AxisValueLabel {
                if let number = value.as(Double.self) {
                    Text(GlanceSeries.short(number))
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                }
            }
        }
    }

    private func xAxis(_ buckets: [GlanceBucket]) -> some AxisContent {
        AxisMarks(values: .automatic(desiredCount: buckets.count <= 8 ? buckets.count : 5)) { value in
            AxisValueLabel {
                if let id = value.as(String.self), let bucket = buckets.first(where: { $0.id == id }) {
                    Text(bucket.axisLabel)
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                }
            }
        }
    }

    private var rangeControls: some View {
        HStack(spacing: 4) {
            ForEach(ranges) { item in
                Button {
                    range = item
                } label: {
                    Text(title(item))
                        .font(.subheadline.weight(.semibold))
                        .frame(maxWidth: .infinity, minHeight: 32)
                        .padding(.horizontal, 4)
                        .background(range == item ? orange : .clear, in: Capsule())
                        .foregroundStyle(range == item ? Color.white : Color.secondary)
                        .frame(minHeight: AppMetrics.minimumTap)
                }
                .buttonStyle(.plain)
                .accessibilityLabel(item.title)
                .accessibilityAddTraits(range == item ? .isSelected : [])
            }
        }
        .padding(4)
        .background(AppPalette.surface, in: Capsule())
    }

    private func title(_ item: ChartRange) -> String {
        switch item {
        case .oneWeek: "W"
        case .oneMonth: "M"
        case .threeMonths: "3M"
        case .oneYear: "Y"
        case .max: "All"
        case .twoWeeks, .sixMonths: item.title
        }
    }

    private func barColor(_ bucket: GlanceBucket, selected: GlanceBucket?) -> Color {
        if bucket.id == selected?.id { return orange }
        if bucket.volume <= 0 { return orange.opacity(0.16) }
        return orange.opacity(0.78)
    }

    private func showsLabel(_ bucket: GlanceBucket, among buckets: [GlanceBucket]) -> Bool {
        guard bucket.volume > 0 else { return false }
        let filled = buckets.filter { $0.volume > 0 }.count
        return filled <= 8 || bucket.id == selectedID
    }

    private func yDomain(_ buckets: [GlanceBucket]) -> Double {
        let peak = buckets.map(\.volume).max() ?? 0
        return max(peak * 1.28, 1)
    }

    private func press(at location: CGPoint, proxy: ChartProxy, geometry: GeometryProxy, buckets: [GlanceBucket]) {
        guard let id = identify(location, proxy: proxy, geometry: geometry, buckets: buckets) else { return }
        selectedID = selectedID == id ? nil : id
    }

    private func identify(_ location: CGPoint, proxy: ChartProxy, geometry: GeometryProxy, buckets: [GlanceBucket]) -> String? {
        guard !buckets.isEmpty else { return nil }
        let plot: CGRect
        if #available(iOS 17, *) {
            guard let frame = proxy.plotFrame else { return nil }
            plot = geometry[frame]
        } else {
            plot = geometry[proxy.plotAreaFrame]
        }
        let plotX = location.x - plot.origin.x
        let plotWidth = plot.width
        if #available(iOS 17, *),
           let id: String = proxy.value(atX: plotX, as: String.self),
           buckets.contains(where: { $0.id == id }) {
            return id
        }
        guard plotWidth > 0 else { return nil }
        let index = min(buckets.count - 1, max(0, Int((plotX / plotWidth) * CGFloat(buckets.count))))
        return buckets[index].id
    }

    private func accessibilityValue(_ buckets: [GlanceBucket], selected: GlanceBucket?) -> String {
        let amount = GlanceSeries.short(selected?.volume ?? buckets.reduce(0) { $0 + $1.volume })
        let when = selected.map(GlanceSeries.detail(for:)) ?? GlanceSeries.window(range: range, buckets: buckets)
        return "\(amount) \(unit.label), \(when)"
    }

    private func step(_ direction: AccessibilityAdjustmentDirection, buckets: [GlanceBucket]) {
        guard !buckets.isEmpty else { return }
        let current = buckets.firstIndex { $0.id == selectedID }
        let next: Int
        switch direction {
        case .increment:
            next = min(buckets.count - 1, (current ?? -1) + 1)
        case .decrement:
            next = max(0, (current ?? buckets.count) - 1)
        @unknown default:
            return
        }
        selectedID = buckets[next].id
    }
}
