import SwiftUI
import GainsCore

struct SettingsView: View {
    @ObservedObject private var training: TrainingStore
    private let chat: ChatStore
    var openSidebar: () -> Void
    @State private var confirmingDelete = false
    @State private var isDeleting = false
    @State private var statusMessage: String?

    init(training: TrainingStore, chat: ChatStore, openSidebar: @escaping () -> Void) {
        self.openSidebar = openSidebar
        _training = ObservedObject(wrappedValue: training)
        self.chat = chat
    }

    var body: some View {
        NavigationStack {
            Form {
                Section("Preferences") {
                    VStack(alignment: .leading, spacing: 8) {
                        Text("Weight")
                        Picker("Weight", selection: $training.unit) {
                            Text("Pounds").tag(WeightUnit.lb)
                            Text("Kilograms").tag(WeightUnit.kg)
                        }
                        .pickerStyle(.segmented)
                        .labelsHidden()
                    }
                    .padding(.vertical, 4)
                    Picker("Estimated 1RM formula", selection: $training.formula) {
                        ForEach(MaxFormula.allCases, id: \.self) { Text($0.rawValue).tag($0) }
                    }
                }
                Section("Sync") {
                    SyncStatusButton(training: training)
                }
                Section {
                    NavigationLink {
                        BodyweightLogView(training: training)
                    } label: {
                        LabeledContent("Bodyweight", value: bodyweightText)
                    }
                    NavigationLink {
                        ExerciseSettingsView(training: training)
                    } label: {
                        LabeledContent("Exercises", value: training.exercises.count.formatted())
                    }
                } footer: {
                    Text("Factored lifts use the latest reading.")
                }
                Section("Data") {
                    Button("Delete All Data", role: .destructive, action: { confirmingDelete = true })
                        .disabled(isDeleting)
                        .confirmationDialog(
                            "Delete all data?",
                            isPresented: $confirmingDelete,
                            titleVisibility: .visible
                        ) {
                            Button("Delete Everything", role: .destructive, action: deleteEverything)
                            Button("Cancel", role: .cancel) {}
                        } message: {
                            Text("This removes exercises, sets, bodyweight, and chat from this iPhone and from iCloud.")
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
            .navigationTitle("Settings")
            .toolbar { SidebarButton(action: openSidebar) }
        }
    }

    private var bodyweightText: String {
        guard let reading = training.bodyweight else { return "Not set" }
        let value = OneRepMax.convert(reading.weight, from: reading.unit, to: training.unit)
        return value.formatted(.number.precision(.fractionLength(0...1))) + " " + training.unit.label
    }

    private func deleteEverything() {
        isDeleting = true
        Task { await erase() }
    }

    private func erase() async {
        do {
            try await chat.erase()
            statusMessage = nil
        } catch {
            statusMessage = "Data could not be deleted."
        }
        isDeleting = false
    }
}
