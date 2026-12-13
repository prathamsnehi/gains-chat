import SwiftUI
import GainsCore

struct ExerciseSettingsView: View {
    @ObservedObject var training: TrainingStore
    @State private var query = ""
    @State private var statusMessage: String?

    var body: some View {
        let search = query.trimmingCharacters(in: .whitespacesAndNewlines)
        let matches = search.isEmpty ? training.exercises : training.exercises.filter {
            $0.name.localizedCaseInsensitiveContains(search)
        }
        Form {
            if training.exercises.isEmpty {
                Text("Exercises appear when you log a set or add one from Chat.")
                    .foregroundStyle(.secondary)
            } else if matches.isEmpty {
                Section {
                    Text("No exercises matching “\(search)”")
                        .foregroundStyle(.secondary)
                    Button("Clear search") { query = "" }
                }
            } else {
                Section {
                    ForEach(matches) { exercise in
                        SettingsExerciseRow(
                            exercise: exercise,
                            factorsBodyweight: factorsBinding(exercise)
                        )
                    }
                    .onDelete { offsets in
                        deleteExercises(offsets.map { matches[$0] })
                    }
                } footer: {
                    Text("Add exercises from Chat. Deleting an exercise also removes its logged sets.")
                }
            }
            if let statusMessage {
                Section {
                    Text(statusMessage)
                        .foregroundStyle(.red)
                }
            }
        }
        .scrollContentBackground(.hidden)
        .background(AppPalette.canvas)
        .navigationTitle("Exercises")
        .navigationBarTitleDisplayMode(.inline)
        .searchable(text: $query, placement: .navigationBarDrawer(displayMode: .always), prompt: "Search exercises")
        .toolbar {
            if !training.exercises.isEmpty { EditButton() }
        }
    }

    private func factorsBinding(_ exercise: KnownExercise) -> Binding<Bool> {
        Binding(
            get: { exercise.factorsBodyweight },
            set: { updateFactors($0, exerciseID: exercise.id) }
        )
    }

    private func updateFactors(_ factors: Bool, exerciseID: String) {
        do {
            try training.setFactorsBodyweight(factors, exerciseID: exerciseID)
            statusMessage = nil
        } catch {
            statusMessage = "That exercise could not be updated."
        }
    }

    private func deleteExercises(_ exercises: [KnownExercise]) {
        statusMessage = nil
        for exercise in exercises {
            do {
                try training.deleteExercise(id: exercise.id)
            } catch {
                statusMessage = "That exercise could not be removed."
            }
        }
    }
}
