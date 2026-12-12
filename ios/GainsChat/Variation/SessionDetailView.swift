import SwiftUI

struct SessionDetailView: View {
    var sessionID: String
    @ObservedObject var variation: VariationStore
    @State private var window: TrendWindow
    @State private var trendExercise: String
    @State private var draftExercise: String
    @State private var draftWeight: String
    @State private var draftReps: String
    @FocusState private var draftField: DraftField?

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
        ScrollViewReader { proxy in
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
                        focused: $draftField,
                        add: addSet
                    )
                }
            }
            .onChange(of: draftField) { field in
                guard let field else { return }
                withAnimation {
                    proxy.scrollTo(field, anchor: .center)
                }
            }
        }
        .background(AppPalette.canvas)
        .scrollDismissesKeyboard(.interactively)
        .navigationTitle(variation.session(sessionID)?.title ?? "Session")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItemGroup(placement: .keyboard) {
                Button(draftField == .reps ? "Weight" : "Reps") {
                    draftField = draftField == .reps ? .weight : .reps
                }
                .accessibilityIdentifier("addSetNext")
                Button("Add to session", action: addSet)
                    .disabled(!canAdd)
                    .accessibilityIdentifier("addSetConfirm")
            }
        }
    }

    private var canAdd: Bool {
        guard let weight = Double(draftWeight.replacingOccurrences(of: ",", with: ".")),
              let reps = Int(draftReps),
              variation.session(sessionID)?.isOpen == true else { return false }
        return weight > 0 && reps > 0
    }

    private func addSet() {
        guard let weight = Double(draftWeight.replacingOccurrences(of: ",", with: ".")),
              let reps = Int(draftReps) else { return }
        variation.addSet(exercise: draftExercise, weight: weight, reps: reps)
        draftWeight = ""
        draftReps = ""
        draftField = nil
    }
}
