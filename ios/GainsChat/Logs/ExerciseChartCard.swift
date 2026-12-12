import SwiftUI
import GainsCore

struct ExerciseChartCard: View {
    @Binding var range: ChartRange
    var points: [ChartPoint]
    var showsRanges = true
    @State private var selection: String?
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        let summary = SeriesSummary.make(values: points.map {
            SeriesValue(date: $0.performedAt, value: $0.estimatedOneRepMax)
        })
        VStack(alignment: .leading, spacing: AppMetrics.stack) {
            if let summary, let focused = points.first(where: { $0.id == selection }) ?? points.last {
                SeriesReadout(
                    label: "Estimated 1RM",
                    value: focused.estimatedOneRepMax,
                    unitLabel: focused.unit.label,
                    dateText: ChartDateLine.text(earliest: summary.earliest, latest: summary.latestDate, selected: selection == nil ? nil : focused.performedAt),
                    sentence: selection == nil
                        ? (summary.count == 1
                            ? "One top set in this range."
                            : summary.changeSentence(unitLabel: focused.unit.label, comparedWith: "the first set in this range"))
                        : nil,
                    summary: summary,
                    showsComparison: selection == nil
                )
                ProgressChart(points: points, selection: $selection)
            } else {
                ZStack {
                    if !reduceMotion {
                        AsciiPulseView(style: .ambient, reduceMotion: false)
                            .allowsHitTesting(false)
                            .accessibilityHidden(true)
                    }
                    VStack(spacing: 6) {
                        Text("Estimated 1RM")
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                        Text("No top sets in this period")
                            .foregroundStyle(.secondary)
                    }
                }
                .frame(maxWidth: .infinity, minHeight: 140)
            }
            if showsRanges { ChartRangePicker(selection: $range) }
        }
        .onChange(of: range) { _ in selection = nil }
        .onChange(of: points.map(\.id)) { ids in
            if let selection, !ids.contains(selection) { self.selection = nil }
        }
    }

}

enum ChartDateLine {
    static func text(earliest: Date, latest: Date, selected: Date?) -> String {
        let day = Date.FormatStyle().month(.abbreviated).day().year()
        if let selected { return selected.formatted(day) }
        if Calendar.current.isDate(earliest, inSameDayAs: latest) {
            return latest.formatted(day)
        }
        return "\(earliest.formatted(day)) – \(latest.formatted(day))"
    }
}

struct SeriesReadout: View {
    var label: String
    var value: Double
    var unitLabel: String
    var dateText: String
    var sentence: String?
    var summary: SeriesSummary
    var showsComparison = true

    var body: some View {
        VStack(alignment: .leading, spacing: AppMetrics.tight) {
            Text(label)
                .font(.subheadline)
                .foregroundStyle(.secondary)
            HStack(alignment: .firstTextBaseline, spacing: 6) {
                Text(amount)
                    .font(.largeTitle.bold())
                    .monospacedDigit()
                Text(unitLabel)
                    .font(.title2.weight(.semibold))
            }
            Text(dateText)
                .font(.subheadline)
                .foregroundStyle(.secondary)
            if let sentence {
                Text(sentence)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
            if showsComparison, summary.count > 1 {
                HStack(alignment: .firstTextBaseline, spacing: 24) {
                    metric("Average", summary.average, signed: false)
                    metric("Difference", summary.difference, signed: true)
                }
                .accessibilityElement(children: .combine)
            }
        }
    }

    private var amount: String {
        value.formatted(.number.precision(.fractionLength(0...1)))
    }

    private func metric(_ title: String, _ value: Double, signed: Bool) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(title)
                .font(.subheadline)
                .foregroundStyle(.secondary)
            Text(figure(value, signed: signed))
                .font(.headline)
                .monospacedDigit()
        }
        .frame(minHeight: AppMetrics.minimumTap, alignment: .leading)
    }

    private func figure(_ value: Double, signed: Bool) -> String {
        let magnitude = abs(value).formatted(.number.precision(.fractionLength(0...1)))
        guard signed else { return "\(magnitude) \(unitLabel)" }
        if value > 0.05 { return "+\(magnitude) \(unitLabel)" }
        if value < -0.05 { return "−\(magnitude) \(unitLabel)" }
        return "0 \(unitLabel)"
    }
}
