import SwiftUI
import GainsCore

struct ExerciseChartCard: View {
    @Binding var range: ChartRange
    var points: [ChartPoint]
    var showsRanges = true
    var populatedRanges: Set<ChartRange>? = nil
    var hasAnyData = false
    @State private var selection: String?
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        let summary = SeriesSummary.make(values: points.map {
            SeriesValue(date: $0.performedAt, value: $0.estimatedOneRepMax)
        })
        let selectedPoint = points.first { $0.id == selection }
        let peak = points.map(\.estimatedOneRepMax).max()

        VStack(alignment: .leading, spacing: AppMetrics.stack) {
            Group {
                if let latest = points.last, let summary {
                    SeriesReadout(
                        label: "Estimated 1RM",
                        valueText: formatted(summary.latest, unit: latest.unit.label),
                        sentence: summary.count == 1 ? "One top set in this range." : nil,
                        summary: summary,
                        unitLabel: latest.unit.label,
                        selectedPoint: selectedPoint,
                        peak: peak
                    )
                    ProgressChart(
                        points: points,
                        selection: $selection,
                        isExerciseDetail: showsRanges,
                        average: summary.average
                    )
                } else {
                    ZStack {
                        if !reduceMotion {
                            AsciiPulseView(style: .ambient, reduceMotion: false)
                                .allowsHitTesting(false)
                                .accessibilityHidden(true)
                        }
                        VStack(spacing: 8) {
                            Text("Estimated 1RM")
                                .font(.subheadline)
                                .foregroundStyle(.secondary)
                            Text(showsRanges ? "No estimates in this period" : "No top sets in this period")
                                .font(.subheadline)
                                .foregroundStyle(.secondary)
                            if showsRanges && hasAnyData && range != .max {
                                Button("Show all time") {
                                    Haptics.selection()
                                    range = .max
                                }
                                .font(.subheadline.weight(.semibold))
                                .buttonStyle(.bordered)
                                .controlSize(.small)
                                .padding(.top, 4)
                            }
                        }
                    }
                    .frame(maxWidth: .infinity, minHeight: AppMetrics.chartHeight + 96)
                }
            }
            .animation(reduceMotion ? nil : .easeInOut(duration: 0.24), value: range)

            if showsRanges {
                ChartRangePicker(selection: $range, populatedRanges: populatedRanges)
            }
        }
        .onChange(of: range) { _ in selection = nil }
        .onChange(of: points.map(\.id)) { ids in
            if let selection, !ids.contains(selection) { self.selection = nil }
        }
    }

    private func formatted(_ value: Double, unit: String) -> String {
        ChartGeometry.number(value) + " " + unit
    }
}

struct SeriesReadout: View {
    var label: String
    var valueText: String
    var sentence: String?
    var summary: SeriesSummary
    var unitLabel: String
    var selectedPoint: ChartPoint? = nil
    var peak: Double? = nil
    var neutralSentiment = false
    @Environment(\.dynamicTypeSize) private var typeSize
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        VStack(alignment: .leading, spacing: AppMetrics.tight) {
            HStack(alignment: .firstTextBaseline, spacing: 8) {
                if let selectedPoint {
                    Text(selectedPoint.dateLabel)
                        .font(.subheadline.weight(.medium))
                        .foregroundStyle(AppPalette.accent)
                } else {
                    Text(label)
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }
                Spacer(minLength: 8)
                if summary.count > 1 {
                    Text(span)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .opacity(selectedPoint == nil ? 1 : 0)
                }
            }

            HStack(alignment: .firstTextBaseline, spacing: 5) {
                numericText(displayedNumber, value: displayedValue)
                    .font(.largeTitle.bold())
                    .monospacedDigit()
                Text(displayedUnit)
                    .font(.title3.weight(.semibold))
                    .foregroundStyle(.secondary)
            }
            .accessibilityElement(children: .combine)
            .animation(reduceMotion ? nil : .easeOut(duration: 0.14), value: selectedPoint?.id)

            if summary.count == 1, let sentence {
                Text(sentence)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }

            if summary.count > 1 {
                let layout = typeSize.isAccessibilitySize
                    ? AnyLayout(VStackLayout(alignment: .leading, spacing: 8))
                    : AnyLayout(HStackLayout(alignment: .top, spacing: 12))
                layout {
                    metric(
                        "Change",
                        value: ChartGeometry.signedDelta(summary.difference, unit: unitLabel),
                        tint: changeTint
                    )
                    metric(
                        "Average",
                        value: "\(ChartGeometry.number(summary.average)) \(unitLabel)"
                    )
                    if let peak {
                        metric(
                            "Peak",
                            value: "\(ChartGeometry.number(peak)) \(unitLabel)"
                        )
                    }
                }
                .padding(.top, 2)
                .opacity(selectedPoint == nil ? 1 : 0.45)
                .animation(reduceMotion ? nil : .easeOut(duration: 0.14), value: selectedPoint != nil)
            }
        }
    }

    private var displayedValue: Double {
        selectedPoint?.estimatedOneRepMax ?? summary.latest
    }

    private var displayedUnit: String {
        selectedPoint?.unit.label ?? unitLabel
    }

    private var displayedNumber: String {
        if let selectedPoint {
            return ChartGeometry.number(selectedPoint.estimatedOneRepMax)
        }
        let suffix = " \(unitLabel)"
        if valueText.hasSuffix(suffix) {
            return String(valueText.dropLast(suffix.count))
        }
        return ChartGeometry.number(summary.latest)
    }

    private var changeTint: Color {
        guard !neutralSentiment else { return .primary }
        let rounded = (summary.difference * 10).rounded() / 10
        if rounded > 0 { return AppPalette.positive }
        if rounded < 0 { return AppPalette.negative }
        return .secondary
    }

    @ViewBuilder
    private func numericText(_ text: String, value: Double) -> some View {
        if #available(iOS 17, *) {
            Text(text)
                .contentTransition(.numericText(value: value))
        } else {
            Text(text)
                .contentTransition(.numericText())
        }
    }

    private var span: String {
        let calendar = Calendar.current
        if calendar.isDate(summary.earliest, inSameDayAs: summary.latestDate) {
            return summary.earliest.formatted(date: .abbreviated, time: .omitted)
        }
        let includeYear = !calendar.isDate(summary.earliest, equalTo: summary.latestDate, toGranularity: .year)
        let start = WorkoutDay.label(summary.earliest, number: nil, year: includeYear)
        let end = WorkoutDay.label(summary.latestDate, number: nil, year: includeYear)
        return "\(start) – \(end)"
    }

    private func metric(_ title: String, value: String, tint: Color = .primary) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(title)
                .font(.caption)
                .foregroundStyle(.secondary)
            Text(value)
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(tint)
                .monospacedDigit()
                .lineLimit(1)
                .minimumScaleFactor(0.85)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .accessibilityElement(children: .combine)
    }
}
