import SwiftUI
import GainsCore

struct ExerciseDetailSheet: View {
    @Environment(\.dismiss) private var dismiss
    @State private var name: String
    @State private var factorsBodyweight: Bool
    @State private var aliases: [String]
    @State private var newAlias = ""
    @State private var failure: String?
    let setCount: Int
    var onSave: (String, [String], Bool) throws -> Void

    init(
        exercise: KnownExercise,
        setCount: Int,
        onSave: @escaping (String, [String], Bool) throws -> Void
    ) {
        self.setCount = setCount
        self.onSave = onSave
        _name = State(initialValue: exercise.name)
        _factorsBodyweight = State(initialValue: exercise.factorsBodyweight)
        _aliases = State(initialValue: exercise.aliases)
    }

    var body: some View {
        NavigationStack {
            Form {
                Section("Exercise") {
                    TextField("Exercise name", text: $name)
                        .textInputAutocapitalization(.words)
                    Toggle("Factors bodyweight", isOn: $factorsBodyweight)
                    LabeledContent("Logged sets") {
                        Text(setCount.formatted())
                            .monospacedDigit()
                    }
                }

                Section {
                    ForEach(aliases, id: \.self) { alias in
                        HStack {
                            Text(alias)
                            Spacer()
                            Button(role: .destructive) {
                                aliases.removeAll { $0 == alias }
                            } label: {
                                Image(systemName: "minus.circle.fill")
                                    .foregroundStyle(AppPalette.negative)
                            }
                            .buttonStyle(.plain)
                            .accessibilityLabel("Remove alias \(alias)")
                        }
                    }
                    .onDelete { offsets in
                        aliases.remove(atOffsets: offsets)
                    }

                    HStack(spacing: 8) {
                        TextField("Add alias (e.g. bp)", text: $newAlias)
                            .textInputAutocapitalization(.never)
                            .autocorrectionDisabled()
                            .onSubmit(addAlias)
                        Button("Add", action: addAlias)
                            .disabled(cleanedAlias.isEmpty)
                    }
                } header: {
                    Text("Aliases")
                } footer: {
                    Text("Shorthand names you can type in Chat to match this exercise.")
                }
            }
            .navigationTitle("Edit Exercise")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel", role: .cancel) { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save", action: save)
                        .disabled(name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                }
            }
            .alert("Save Failed", isPresented: Binding(get: { failure != nil }, set: { if !$0 { failure = nil } })) {
                Button("OK") { failure = nil }
            } message: {
                Text(failure ?? "")
            }
        }
    }

    private var cleanedAlias: String {
        newAlias.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
    }

    private func addAlias() {
        let value = cleanedAlias
        guard !value.isEmpty else { return }
        if !aliases.contains(value) {
            aliases.append(value)
        }
        newAlias = ""
    }

    private func save() {
        var finalAliases = aliases
        let pending = cleanedAlias
        if !pending.isEmpty, !finalAliases.contains(pending) {
            finalAliases.append(pending)
        }
        do {
            try onSave(name, finalAliases, factorsBodyweight)
            Haptics.notification(.success)
            dismiss()
        } catch {
            failure = "This exercise could not be updated."
        }
    }
}

struct AddExerciseSheet: View {
    @Environment(\.dismiss) private var dismiss
    @State private var name = ""
    @State private var factorsBodyweight = false
    @State private var failure: String?
    var onAdd: (String, Bool) throws -> Void

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    TextField("Exercise name", text: $name)
                        .textInputAutocapitalization(.words)
                    Toggle("Factors bodyweight", isOn: $factorsBodyweight)
                } footer: {
                    Text("Turn on for bodyweight movements like pull-ups or dips.")
                }
            }
            .navigationTitle("New Exercise")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel", role: .cancel) { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Add", action: add)
                        .disabled(name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                }
            }
            .alert("Save Failed", isPresented: Binding(get: { failure != nil }, set: { if !$0 { failure = nil } })) {
                Button("OK") { failure = nil }
            } message: {
                Text(failure ?? "")
            }
        }
    }

    private func add() {
        do {
            try onAdd(name, factorsBodyweight)
            Haptics.notification(.success)
            dismiss()
        } catch {
            failure = "This exercise could not be added."
        }
    }
}
