import SwiftUI

struct SessionDetailView: View {
    var sessionID: String
    @ObservedObject var variation: VariationStore
    @State private var window: TrendWindow
    @State private var trendExercise: String
    @State private var draftExercise: String
    @State private var draftWeight: String
    @State private var draftReps: String

    init(sessionID: String, variation: VariationStore, startingExercise: String) {
        self.sessionID = sessionID
        _variation = ObservedObject(wrappedValue: variation)
        _window = State(initialValue: .week)
        _trendExercise = State(initialValue: startingExercise)
        _draftExercise = State(initialValue: startingExercise)
        _draftWeight = State(initialValue: "")
        _draftReps = State(initialValue: "")
    }

    var body: some View {
        ScrollView {
            if let session = variation.session(sessionID) {
                SessionDetailContent(
                    session: session,
                    variation: variation,
                    window: $window,
                    trendExercise: $trendExercise,
                    draftExercise: $draftExercise,
                    draftWeight: $draftWeight,
                    draftReps: $draftReps,
                    add: addSet
                )
            }
        }
        .background(AppPalette.canvas)
        .navigationTitle(variation.session(sessionID)?.title ?? "Session")
        .navigationBarTitleDisplayMode(.inline)
    }

    private func addSet() {
        guard let weight = Double(draftWeight.replacingOccurrences(of: ",", with: ".")),
              let reps = Int(draftReps) else { return }
        variation.addSet(exercise: draftExercise, weight: weight, reps: reps)
        draftWeight = ""
        draftReps = ""
    }
}
