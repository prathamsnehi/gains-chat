import SwiftUI
import GainsCore

struct ExerciseLogView: View {
    var exerciseID: String
    @ObservedObject var training: TrainingStore
    var ask: (String) -> Bool
    var openProgress: () -> Void
    @FocusState private var questionFocused: Bool
    @State private var editing = false
    @State private var selected: LiftRecord?
    @State private var pendingDelete: LiftRecord?
    @State private var visited = false
    @State private var failure: String?
    @State private var question = ""
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    private var exercise: KnownExercise? {
        training.exercises.first { $0.id == exerciseID }
    }

    private var name: String {
        exercise?.name ?? "Exercise"
    }

    var body: some View {
        let sets = training.history(exerciseID)
        let best = training.bestEstimate(for: exerciseID)
        let latestEstimate = sets.first?.estimate(unit: training.unit, formula: training.formula)

        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                if !sets.isEmpty {
                    summaryStrip(latest: latestEstimate, best: best?.value, count: sets.count)
                }
                ViewThatFits(in: .horizontal) {
                    HStack {
                        historyTitle
                        Spacer()
                        progressButton
                    }
                    VStack(alignment: .leading, spacing: 8) {
                        historyTitle
                        progressButton
                    }
                }
                VStack(alignment: .leading, spacing: 8) {
                    if !sets.isEmpty {
                        HStack {
                            Text("SET")
                            Spacer()
                            Text("EST. 1RM")
                        }
                        .font(.caption.weight(.medium))
                        .foregroundStyle(.secondary)
                        .padding(.horizontal, 14)
                    }
                    SetHistoryTable(
                        sets: sets,
                        training: training,
                        bestSetID: best?.id,
                        edit: { selected = $0 },
                        remove: editing ? { set in pendingDelete = set } : nil,
                        onContextDelete: { set in pendingDelete = set }
                    )
                }
            }
            .padding(AppMetrics.inset)
        }
        .scrollDismissesKeyboard(.interactively)
        .background(AppPalette.canvas)
        .navigationTitle(name)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            if !sets.isEmpty {
                Button(editing ? "Done" : "Edit") {
                    Haptics.selection()
                    editing.toggle()
                }
            }
        }
        .safeAreaInset(edge: .bottom) { questionField }
        .onAppear {
            if !visited {
                visited = true
                training.viewed(exerciseID)
            }
        }
        .onChange(of: sets.isEmpty) { isEmpty in
            if isEmpty { editing = false }
        }
        .sheet(item: $selected) { set in
            LiftEditorSheet(
                lift: set,
                factorsBodyweight: exercise?.factorsBodyweight ?? (set.bodyweightSnapshot != nil),
                displayUnit: training.unit,
                formula: training.formula,
                currentBodyweight: training.bodyweight
            ) {
                try training.edit($0)
            }
        }
        .alert("Save failed", isPresented: Binding(get: { failure != nil }, set: { if !$0 { failure = nil } })) {
            Button("OK") { failure = nil }
        } message: { Text(failure ?? "") }
        .confirmationDialog(
            "Delete this set?",
            isPresented: Binding(get: { pendingDelete != nil }, set: { if !$0 { pendingDelete = nil } }),
            titleVisibility: .visible
        ) {
            if let set = pendingDelete {
                Button("Delete Set", role: .destructive) {
                    deleteSet(set)
                    pendingDelete = nil
                }
            }
            Button("Cancel", role: .cancel) { pendingDelete = nil }
        } message: {
            if let set = pendingDelete {
                Text("Removes \(set.weightText(in: training.unit)) × \(set.reps.formatted()) from \(WorkoutDay.label(set.performedAt, number: nil, year: true)). This cannot be undone.")
            }
        }
    }

    private func summaryStrip(latest: Double?, best: Double?, count: Int) -> some View {
        let layout = dynamicTypeSize.isAccessibilitySize
            ? AnyLayout(VStackLayout(alignment: .leading, spacing: 10))
            : AnyLayout(HStackLayout(spacing: 12))
        return layout {
            summaryMetric(title: "Est. 1RM", value: formatEstimate(latest))
            if !dynamicTypeSize.isAccessibilitySize {
                Divider().frame(height: 28)
            }
            summaryMetric(title: "Best", value: formatEstimate(best))
            if !dynamicTypeSize.isAccessibilitySize {
                Divider().frame(height: 28)
            }
            summaryMetric(title: "Sets", value: count.formatted())
        }
        .padding(.horizontal, AppMetrics.inset)
        .padding(.vertical, 14)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(
            AppPalette.surface,
            in: RoundedRectangle(cornerRadius: AppMetrics.cardRadius, style: .continuous)
        )
        .overlay(
            RoundedRectangle(cornerRadius: AppMetrics.cardRadius, style: .continuous)
                .strokeBorder(AppPalette.hairline, lineWidth: 0.5)
        )
    }

    private func summaryMetric(title: String, value: String) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(title)
                .font(.caption)
                .foregroundStyle(.secondary)
            Text(value)
                .font(.headline)
                .foregroundStyle(.primary)
                .monospacedDigit()
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .accessibilityElement(children: .combine)
    }

    private func formatEstimate(_ value: Double?) -> String {
        guard let value else { return "—" }
        return "\(ChartGeometry.number(value)) \(training.unit.label)"
    }

    private var historyTitle: some View {
        Text("History")
            .font(.title2.bold())
            .accessibilityAddTraits(.isHeader)
    }

    private var progressButton: some View {
        Button {
            Haptics.selection()
            questionFocused = false
            openProgress()
        } label: {
            Label("View Progress", systemImage: "chart.xyaxis.line")
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(AppPalette.accent)
                .padding(.horizontal, 14)
                .padding(.vertical, 8)
                .background(AppPalette.accentTint, in: Capsule())
                .overlay(Capsule().strokeBorder(AppPalette.accentBorder, lineWidth: 0.5))
                .frame(minHeight: AppMetrics.minimumTap)
                .contentShape(Capsule())
        }
        .buttonStyle(TactileButtonStyle())
    }

    private var questionField: some View {
        let canSend = !question.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
        return HStack(spacing: 8) {
            TextField("Ask about \(name)", text: $question, axis: .vertical)
                .focused($questionFocused)
                .lineLimit(1...3)
                .padding(.leading, 8)
                .accessibilityIdentifier("askAboutLift")
            Button {
                let trimmed = question.trimmingCharacters(in: .whitespacesAndNewlines)
                guard !trimmed.isEmpty else { return }
                Haptics.impact(.light)
                if ask("\(name): \(trimmed)") {
                    question = ""
                    questionFocused = false
                }
            } label: {
                Image(systemName: "arrow.up.circle.fill")
                    .font(.title2)
                    .foregroundStyle(canSend ? AppPalette.accent : Color.secondary.opacity(0.45))
                    .frame(width: AppMetrics.minimumTap, height: AppMetrics.minimumTap)
            }
            .disabled(!canSend)
            .accessibilityLabel("Ask about \(name)")
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 6)
        .background {
            RoundedRectangle(cornerRadius: AppMetrics.composerRadius, style: .continuous)
                .fill(.ultraThinMaterial)
                .overlay(
                    RoundedRectangle(cornerRadius: AppMetrics.composerRadius, style: .continuous)
                        .fill(AppPalette.surface.opacity(0.78))
                )
        }
        .overlay(
            RoundedRectangle(cornerRadius: AppMetrics.composerRadius, style: .continuous)
                .strokeBorder(AppPalette.hairline, lineWidth: 0.5)
        )
        .shadow(color: .black.opacity(0.08), radius: 10, y: 3)
        .padding(.horizontal, AppMetrics.inset)
        .padding(.vertical, 8)
        .background {
            LinearGradient(
                colors: [AppPalette.canvas.opacity(0), AppPalette.canvas.opacity(0.92), AppPalette.canvas],
                startPoint: .top,
                endPoint: .bottom
            )
            .ignoresSafeArea(edges: .bottom)
        }
    }

    private func deleteSet(_ set: LiftRecord) {
        do {
            try training.delete(set)
            Haptics.notification(.warning)
        } catch {
            failure = "Couldn’t delete this set."
        }
    }
}
