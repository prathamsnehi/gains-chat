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
                Section {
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
                } header: {
                    Text("Preferences")
                } footer: {
                    Text(formulaFooter)
                }

                Section("Sync") {
                    SyncStatusButton(training: training)
                }

                Section {
                    NavigationLink {
                        BodyweightLogView(training: training)
                    } label: {
                        LabeledContent("Bodyweight") {
                            Text(training.formattedBodyweight)
                                .monospacedDigit()
                        }
                    }
                    NavigationLink {
                        ExerciseSettingsView(training: training)
                    } label: {
                        LabeledContent("Exercises") {
                            Text(training.exercises.count.formatted())
                                .monospacedDigit()
                        }
                    }
                } header: {
                    Text("Training")
                } footer: {
                    Text("Factored lifts use the latest reading.")
                }

                Section("Data") {
                    ExerciseDataButtons(training: training)
                        .disabled(isDeleting)

                    Button(role: .destructive) {
                        confirmingDelete = true
                    } label: {
                        if isDeleting {
                            HStack(spacing: 8) {
                                ProgressView()
                                Text("Deleting…")
                            }
                        } else {
                            Text("Delete All Data")
                        }
                    }
                    .disabled(isDeleting || !hasStoredData)
                    .confirmationDialog(
                        "Delete all data?",
                        isPresented: $confirmingDelete,
                        titleVisibility: .visible
                    ) {
                        Button("Delete Everything", role: .destructive, action: deleteEverything)
                        Button("Cancel", role: .cancel) {}
                    } message: {
                        Text(deleteConfirmationMessage)
                    }
                }
            }
            .scrollContentBackground(.hidden)
            .background(AppPalette.canvas)
            .navigationTitle("Settings")
            .toolbar { SidebarButton(action: openSidebar) }
            .alert(
                "Delete Failed",
                isPresented: Binding(get: { statusMessage != nil }, set: { if !$0 { statusMessage = nil } })
            ) {
                Button("OK") { statusMessage = nil }
            } message: {
                Text(statusMessage ?? "")
            }
        }
    }

    private var hasStoredData: Bool {
        !training.exercises.isEmpty
            || !training.lifts.isEmpty
            || training.bodyweight != nil
            || !training.bodyweightSamples.isEmpty
    }

    private var formulaFooter: String {
        let sampleLoad: Double = training.unit == .lb ? 225 : 100
        let sampleReps: Double = 5
        let estimate = training.formula.estimate(load: sampleLoad, reps: sampleReps) ?? sampleLoad
        let loadText = "\(ChartGeometry.number(sampleLoad)) \(training.unit.label) × 5"
        let estimateText = "\(ChartGeometry.number(estimate)) \(training.unit.label)"
        switch training.formula {
        case .epley:
            return "Epley scales linearly with reps (\(loadText) → \(estimateText))."
        case .brzycki:
            return "Brzycki curves steeper at higher reps and applies under 37 reps (\(loadText) → \(estimateText))."
        }
    }

    private var deleteConfirmationMessage: String {
        var parts: [String] = []
        let exerciseCount = training.exercises.count
        if exerciseCount > 0 {
            parts.append(exerciseCount == 1 ? "1 exercise" : "\(exerciseCount) exercises")
        }
        let liftCount = training.lifts.count
        if liftCount > 0 {
            parts.append(liftCount == 1 ? "1 logged set" : "\(liftCount) logged sets")
        }
        let readingCount = training.bodyweightSamples.count > 0
            ? training.bodyweightSamples.count
            : (training.bodyweight != nil ? 1 : 0)
        if readingCount > 0 {
            parts.append(readingCount == 1 ? "1 bodyweight reading" : "\(readingCount) bodyweight readings")
        }
        let summary = parts.isEmpty
            ? "exercises, sets, and bodyweight"
            : ListFormatter.localizedString(byJoining: parts)
        return "This permanently removes \(summary) and chat history from this iPhone and from iCloud."
    }

    private func deleteEverything() {
        Haptics.notification(.warning)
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
