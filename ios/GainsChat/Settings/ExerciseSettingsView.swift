import SwiftUI
import GainsCore

struct ExerciseSettingsView: View {
    @ObservedObject var training: TrainingStore
    @State private var query = ""
    @State private var statusMessage: String?
    @State private var selectedExercise: KnownExercise?
    @State private var pendingDelete: KnownExercise?
    @State private var addingExercise = false

    var body: some View {
        let search = query.trimmingCharacters(in: .whitespacesAndNewlines)
        let matches = search.isEmpty ? training.exercises : training.exercises.filter { exercise in
            ([exercise.name] + exercise.aliases).contains { $0.localizedCaseInsensitiveContains(search) }
        }

        Form {
            if training.exercises.isEmpty {
                Section {
                    EmptyStateView(
                        title: "No Exercises",
                        systemImage: "dumbbell",
                        message: "Exercises appear when you log a set in Chat, or you can add one here."
                    ) {
                        Button("Add Exercise") { addingExercise = true }
                            .buttonStyle(.borderedProminent)
                    }
                    .frame(maxWidth: .infinity)
                    .listRowBackground(Color.clear)
                    .listRowSeparator(.hidden)
                }
            } else if matches.isEmpty {
                Section {
                    EmptyStateView(
                        title: "No Matching Exercises",
                        systemImage: "magnifyingglass",
                        message: "No exercises matching “\(search)”."
                    ) {
                        Button("Clear search") { query = "" }
                            .buttonStyle(.bordered)
                    }
                    .frame(maxWidth: .infinity)
                    .listRowBackground(Color.clear)
                    .listRowSeparator(.hidden)
                }
            } else {
                Section {
                    ForEach(matches) { exercise in
                        Button {
                            selectedExercise = exercise
                        } label: {
                            SettingsExerciseRow(
                                exercise: exercise,
                                setCount: training.history(exercise.id).count
                            )
                        }
                        .buttonStyle(.plain)
                    }
                    .onDelete { offsets in
                        if let index = offsets.first, matches.indices.contains(index) {
                            pendingDelete = matches[index]
                        }
                    }
                } footer: {
                    Text("Tap an exercise to rename it, edit aliases, or change bodyweight factoring. Deleting an exercise removes its logged sets.")
                }
            }
        }
        .scrollContentBackground(.hidden)
        .background(AppPalette.canvas)
        .navigationTitle("Exercises")
        .navigationBarTitleDisplayMode(.inline)
        .searchable(text: $query, placement: .navigationBarDrawer(displayMode: .always), prompt: "Search exercises")
        .toolbar {
            ToolbarItemGroup(placement: .primaryAction) {
                Button {
                    addingExercise = true
                } label: {
                    Image(systemName: "plus")
                }
                .accessibilityLabel("Add exercise")
                if !training.exercises.isEmpty {
                    EditButton()
                }
            }
        }
        .sheet(item: $selectedExercise) { exercise in
            ExerciseDetailSheet(
                exercise: exercise,
                setCount: training.history(exercise.id).count
            ) { name, aliases, factorsBodyweight in
                try training.updateExercise(
                    id: exercise.id,
                    name: name,
                    aliases: aliases,
                    factorsBodyweight: factorsBodyweight
                )
            }
        }
        .sheet(isPresented: $addingExercise) {
            AddExerciseSheet { name, factorsBodyweight in
                try training.addExercise(name: name, factorsBodyweight: factorsBodyweight)
            }
        }
        .confirmationDialog(
            deleteDialogTitle,
            isPresented: Binding(get: { pendingDelete != nil }, set: { if !$0 { pendingDelete = nil } }),
            titleVisibility: .visible
        ) {
            if let exercise = pendingDelete {
                Button("Delete \(exercise.name)", role: .destructive) {
                    confirmDelete(exercise)
                }
            }
            Button("Cancel", role: .cancel) { pendingDelete = nil }
        } message: {
            Text("This removes the exercise and any logged sets from this iPhone and iCloud.")
        }
        .alert(
            "Update Failed",
            isPresented: Binding(get: { statusMessage != nil }, set: { if !$0 { statusMessage = nil } })
        ) {
            Button("OK") { statusMessage = nil }
        } message: {
            Text(statusMessage ?? "")
        }
    }

    private var deleteDialogTitle: String {
        guard let exercise = pendingDelete else { return "Delete exercise?" }
        let count = training.history(exercise.id).count
        if count == 0 {
            return "Delete \(exercise.name)?"
        }
        let setsLabel = count == 1 ? "1 logged set" : "\(count) logged sets"
        return "Delete \(exercise.name) and its \(setsLabel)?"
    }

    private func confirmDelete(_ exercise: KnownExercise) {
        pendingDelete = nil
        do {
            try training.deleteExercise(id: exercise.id)
            Haptics.notification(.warning)
            statusMessage = nil
        } catch {
            statusMessage = "That exercise could not be removed."
        }
    }
}
