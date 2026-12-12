import SwiftUI
import GainsCore

struct ExerciseLogView: View {
    var exerciseID: String
    @ObservedObject var training: TrainingStore
    var ask: (String) -> Bool
    @State private var range = ChartRange.oneMonth
    @State private var editing = false
    @State private var selected: LiftRecord?
    @State private var visited = false
    @State private var failure: String?
    @State private var question = ""
    @State private var weight = ""
    @State private var reps = ""
    @State private var filledID: String?

    private var name: String {
        training.exercises.first { $0.id == exerciseID }?.name ?? "Exercise"
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 24) {
                if let session = GlanceSeries.session(from: training.history(exerciseID), unit: training.unit) {
                    QuietSummaryView(session: session)
                }
                GlanceChart(range: $range, lifts: training.history(exerciseID), unit: training.unit)
                ShortSetLog(weight: $weight, reps: $reps, unitLabel: training.unit.label, log: log)
                Text("Sets")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                SetHistoryTable(
                    sets: training.history(exerciseID),
                    training: training,
                    edit: { selected = $0 },
                    remove: editing ? { set in
                        do { try training.delete(set) } catch { failure = "Couldn’t delete this set." }
                    } : nil
                )
            }
            .padding()
        }
        .background(AppPalette.canvas)
        .navigationTitle(name)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar { Button(editing ? "Done" : "Edit") { editing.toggle() } }
        .safeAreaInset(edge: .bottom) { questionField }
        .onAppear {
            if !visited { visited = true; training.viewed(exerciseID) }
            fillLast()
        }
        .onChange(of: training.history(exerciseID).first?.id) { _ in fillLast() }
        .sheet(item: $selected) { set in
            LiftEditorSheet(lift: set, factorsBodyweight: set.bodyweightSnapshot != nil, displayUnit: training.unit, formula: training.formula, onSave: training.update)
        }
        .alert("Save failed", isPresented: Binding(get: { failure != nil }, set: { if !$0 { failure = nil } })) {
            Button("OK") { failure = nil }
        } message: { Text(failure ?? "") }
    }

    private func fillLast() {
        guard let last = training.history(exerciseID).first, filledID != last.id else { return }
        let converted = last.converted(to: training.unit)
        weight = converted.weight.formatted(.number.precision(.fractionLength(0...1)))
        reps = converted.reps.formatted(.number.precision(.fractionLength(0...1)))
        filledID = last.id
    }

    private func log(weight: Double, reps: Double) {
        guard let exercise = training.exercises.first(where: { $0.id == exerciseID }) else { return }
        let snapshot = exercise.factorsBodyweight ? training.bodyweight.map {
            OneRepMax.convert($0.weight, from: $0.unit, to: training.unit)
        } : nil
        let command = LogCommand(
            exerciseID: exercise.id,
            name: exercise.name,
            aliases: exercise.aliases,
            weight: weight,
            reps: reps,
            unit: training.unit,
            bodyweightSnapshot: snapshot
        )
        do {
            _ = try training.apply(command)
        } catch {
            failure = "Couldn’t log this set."
        }
    }

    private var questionField: some View {
        HStack(spacing: 8) {
            TextField("Ask about \(name)", text: $question, axis: .vertical)
                .lineLimit(1...3)
                .accessibilityIdentifier("askAboutLift")
            Button {
                let trimmed = question.trimmingCharacters(in: .whitespacesAndNewlines)
                guard !trimmed.isEmpty else { return }
                if ask("\(name): \(trimmed)") { question = "" }
            } label: {
                Image(systemName: "arrow.up.circle.fill")
                    .font(.title2)
                    .frame(width: 44, height: 44)
            }
            .disabled(question.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
            .accessibilityLabel("Ask about \(name)")
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 6)
        .background(AppPalette.surface)
    }
}
