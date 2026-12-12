import SwiftUI

struct TrendReadout: View {
    var comparison: TrendComparison
    var points: [TrendPoint]
    @Binding var window: TrendWindow
    var exercises: [String]
    @Binding var exercise: String

    var body: some View {
        VStack(alignment: .leading, spacing: AppMetrics.stack) {
            Text(exercise)
                .font(.subheadline)
                .foregroundStyle(.secondary)
            Text(headline)
                .font(.largeTitle)
                .bold()
                .monospacedDigit()
            TrendSentence(comparison: comparison, identifier: "trendSentence.session")
            if points.isEmpty {
                Text("No sets to plot in this range.")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            } else {
                WeeklyTrendChart(points: points, exercise: exercise, sentence: comparison.sentence)
            }
            Picker("Range", selection: $window) {
                ForEach(TrendWindow.allCases) { item in
                    Text(item.title).tag(item)
                }
            }
            .pickerStyle(.segmented)
            if exercises.count > 1 {
                Picker("Exercise", selection: $exercise) {
                    ForEach(exercises, id: \.self) { name in
                        Text(name).tag(name)
                    }
                }
                .accessibilityIdentifier("trendExercise")
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private var headline: String {
        guard let current = comparison.current else { return "No sets" }
        return TrendComparison.pounds(current, comparison.unit)
    }
}
