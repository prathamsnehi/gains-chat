import SwiftUI

struct ExerciseProgressView: View {
    let exerciseID: String
    @ObservedObject var training: TrainingStore
    @Binding var range: ChartRange

    var body: some View {
        ScrollView {
            ExerciseChartCard(range: $range, points: training.points(exerciseID, range: range))
                .padding(AppMetrics.inset)
        }
        .background(AppPalette.canvas)
        .navigationTitle(training.exercises.first { $0.id == exerciseID }?.name ?? "Progress")
        .navigationBarTitleDisplayMode(.inline)
    }
}
