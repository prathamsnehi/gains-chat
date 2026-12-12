import SwiftUI

struct SessionDetailContent: View {
    var session: WorkoutSession
    @ObservedObject var variation: VariationStore
    @Binding var window: TrendWindow
    @Binding var trendExercise: String
    @Binding var draftExercise: String
    @Binding var draftWeight: String
    @Binding var draftReps: String
    var focused: FocusState<DraftField?>.Binding
    var add: @MainActor () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text(session.isOpen ? "In progress · \(session.durationMinutes) min · \(session.tag)" : "\(session.durationMinutes) min · \(session.tag)")
                .font(.subheadline)
                .foregroundStyle(.secondary)
            TrendReadout(
                comparison: variation.comparison(exercise: trendExercise, window: window),
                points: variation.points(exercise: trendExercise, window: window),
                window: $window,
                exercises: session.exerciseNames,
                exercise: $trendExercise
            )
            ForEach(Array(session.exerciseNames.enumerated()), id: \.element) { index, name in
                SessionExerciseBlock(
                    name: name,
                    position: index + 1,
                    total: session.exerciseNames.count,
                    sets: session.sets(for: name),
                    effort: { set in
                        guard let percent = variation.effortPercent(for: set) else { return nil }
                        return "\(percent)% of last time"
                    }
                )
            }
            if session.isOpen {
                AddSetForm(
                    exercises: session.exerciseNames,
                    exercise: $draftExercise,
                    weight: $draftWeight,
                    reps: $draftReps,
                    focused: focused,
                    add: add
                )
            }
        }
        .padding(16)
    }
}
