import SwiftUI
import GainsCore

struct ExerciseProgressView: View {
    let exerciseID: String
    @ObservedObject var training: TrainingStore
    @Binding var range: ChartRange
    @State private var visited = false
    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        let now = Date.now
        let history = training.history(exerciseID)
        let allPoints = training.points(exerciseID, range: .max)
        let points = training.points(exerciseID, range: range)
        let populatedRanges = ChartRange.populated(for: allPoints.map(\.performedAt), now: now)
        let recentSets = Array(history.filter { range.contains($0.performedAt, now: now) }.prefix(5))
        let numbers = WorkoutDay.numbers(oldestFirst: history.reversed(), date: \.performedAt)
        let cardShape = RoundedRectangle(cornerRadius: AppMetrics.cardRadius, style: .continuous)

        ScrollView {
            VStack(alignment: .leading, spacing: AppMetrics.inset) {
                ExerciseChartCard(
                    range: $range,
                    points: points,
                    populatedRanges: populatedRanges,
                    hasAnyData: !history.isEmpty
                )
                .padding(AppMetrics.inset)
                .background(AppPalette.surface, in: cardShape)
                .overlay(cardShape.strokeBorder(AppPalette.hairline, lineWidth: 0.5))

                if !recentSets.isEmpty {
                    recentSetsCard(recentSets, numbers: numbers, shape: cardShape)
                }
            }
            .padding(AppMetrics.inset)
        }
        .background(AppPalette.canvas)
        .navigationTitle(training.exercises.first { $0.id == exerciseID }?.name ?? "Progress")
        .navigationBarTitleDisplayMode(.inline)
        .onAppear {
            if !visited {
                visited = true
                training.viewed(exerciseID)
            }
        }
    }

    private func recentSetsCard(
        _ sets: [LiftRecord],
        numbers: [String: Int],
        shape: RoundedRectangle
    ) -> some View {
        VStack(alignment: .leading, spacing: AppMetrics.tight) {
            HStack(alignment: .firstTextBaseline) {
                Text("Recent Top Sets")
                    .font(.headline)
                    .accessibilityAddTraits(.isHeader)
                Spacer(minLength: 8)
                if !typeSize.isAccessibilitySize {
                    Text("Est. 1RM")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }
            .padding(.bottom, 2)

            VStack(spacing: 0) {
                ForEach(sets) { set in
                    if set.id != sets.first?.id {
                        Divider()
                    }
                    recentSetRow(set, number: numbers[set.id])
                }
            }
        }
        .padding(AppMetrics.inset)
        .background(AppPalette.surface, in: shape)
        .overlay(shape.strokeBorder(AppPalette.hairline, lineWidth: 0.5))
    }

    @ViewBuilder
    private func recentSetRow(_ set: LiftRecord, number: Int?) -> some View {
        let dateLabel = WorkoutDay.label(set.performedAt, number: number)
        let load = "\(set.weightText(in: training.unit)) × \(set.reps.formatted())"
        let estimate = set.estimate(unit: training.unit, formula: training.formula)
        let estimateLabel = estimate.map {
            "\(ChartGeometry.number($0)) \(training.unit.label)"
        } ?? "—"

        Group {
            if typeSize.isAccessibilitySize {
                VStack(alignment: .leading, spacing: 4) {
                    LabeledContent("Date", value: dateLabel)
                    LabeledContent("Load", value: load)
                    LabeledContent("Est. 1RM", value: estimateLabel)
                }
                .font(.subheadline)
                .monospacedDigit()
            } else {
                HStack(alignment: .firstTextBaseline, spacing: 12) {
                    VStack(alignment: .leading, spacing: 2) {
                        Text(dateLabel)
                            .font(.caption)
                            .foregroundStyle(.secondary)
                        Text(load)
                            .font(.subheadline.weight(.medium))
                            .monospacedDigit()
                    }
                    Spacer(minLength: 8)
                    Text(estimateLabel)
                        .font(.subheadline.weight(.semibold))
                        .monospacedDigit()
                }
            }
        }
        .padding(.vertical, 8)
        .frame(maxWidth: .infinity, alignment: .leading)
        .accessibilityElement(children: .combine)
    }
}
