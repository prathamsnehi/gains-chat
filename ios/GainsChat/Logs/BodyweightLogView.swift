import SwiftUI
import GainsCore

struct BodyweightLogView: View {
    @ObservedObject var training: TrainingStore
    @State private var range = ChartRange.threeMonths
    @State private var selection: String?
    @State private var draft = ""
    @State private var failure: String?
    @State private var savePulse = 0
    @State private var editing = false
    @State private var editingSample: BodyweightSample?
    @State private var pendingDelete: BodyweightSample?
    @FocusState private var draftFocused: Bool
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        let samples = filteredSamples
        let points = chartPoints(from: samples)
        let selectedPoint = points.first { $0.id == selection }

        ScrollView {
            VStack(alignment: .leading, spacing: 24) {
                if let latest = training.bodyweightSamples.last ?? syntheticCurrent {
                    let summary = SeriesSummary.make(values: points.map {
                        SeriesValue(date: $0.performedAt, value: $0.estimatedOneRepMax)
                    })
                    SeriesReadout(
                        label: "Bodyweight",
                        valueText: formatted(summary?.latest ?? latest.value(in: training.unit), unit: training.unit.label),
                        sentence: sentence(for: summary),
                        summary: summary ?? SeriesSummary(
                            count: 1,
                            latest: latest.value(in: training.unit),
                            average: latest.value(in: training.unit),
                            difference: 0,
                            earliest: latest.recordedAt,
                            latestDate: latest.recordedAt
                        ),
                        unitLabel: training.unit.label,
                        selectedPoint: selectedPoint,
                        neutralSentiment: true
                    )
                    .overlay {
                        if savePulse > 0, !reduceMotion {
                            AsciiPulseView(style: .reveal, reduceMotion: false)
                                .id(savePulse)
                                .allowsHitTesting(false)
                                .accessibilityHidden(true)
                        }
                    }

                    if !points.isEmpty {
                        ProgressChart(
                            points: points,
                            selection: $selection,
                            average: points.count >= 2 ? summary?.average : nil,
                            interactive: true
                        )
                        if training.bodyweightSamples.count < 2 {
                            Text("One reading so far. Save another to see the change.")
                                .font(.subheadline)
                                .foregroundStyle(.secondary)
                        }
                    } else if training.bodyweightSamples.isEmpty {
                        Text("One reading so far. Save another to see the change.")
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                    } else {
                        Text("No readings in this period.")
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .padding(AppMetrics.inset)
                            .background(
                                AppPalette.surface,
                                in: RoundedRectangle(cornerRadius: AppMetrics.cardRadius, style: .continuous)
                            )
                            .overlay(
                                RoundedRectangle(cornerRadius: AppMetrics.cardRadius, style: .continuous)
                                    .strokeBorder(AppPalette.hairline, lineWidth: 0.5)
                            )
                    }

                    ChartRangePicker(selection: $range, populatedRanges: populatedRanges)

                    if !points.isEmpty {
                        VStack(alignment: .leading, spacing: 10) {
                            Text("Readings")
                                .font(.title2.bold())
                                .accessibilityAddTraits(.isHeader)
                            readingsList(points: points, samples: samples)
                        }
                    }
                } else {
                    EmptyStateView(
                        title: "Bodyweight",
                        systemImage: "scalemass",
                        message: "Save a reading. Exercises that factor bodyweight use the latest one.",
                        pulse: true
                    )
                    .frame(maxWidth: .infinity)
                }
            }
            .padding(AppMetrics.inset)
        }
        .scrollDismissesKeyboard(.interactively)
        .background(AppPalette.canvas)
        .navigationTitle("Bodyweight")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            if !training.bodyweightSamples.isEmpty {
                ToolbarItem(placement: .primaryAction) {
                    Button(editing ? "Done" : "Edit") {
                        Haptics.selection()
                        editing.toggle()
                    }
                }
            }
            ToolbarItemGroup(placement: .keyboard) {
                Spacer()
                Button("Done") { draftFocused = false }
            }
        }
        .safeAreaInset(edge: .bottom) { entry }
        .sheet(item: $editingSample) { sample in
            BodyweightEditorSheet(
                sample: sample,
                displayUnit: training.unit,
                onSave: { updated in
                    try training.updateBodyweightSample(updated)
                    Haptics.notification(.success)
                },
                onDelete: {
                    try training.deleteBodyweightSample(id: sample.id)
                    Haptics.notification(.warning)
                }
            )
        }
        .alert("Save failed", isPresented: Binding(get: { failure != nil }, set: { if !$0 { failure = nil } })) {
            Button("OK") { failure = nil }
        } message: { Text(failure ?? "") }
        .confirmationDialog(
            "Delete this bodyweight reading?",
            isPresented: Binding(get: { pendingDelete != nil }, set: { if !$0 { pendingDelete = nil } }),
            titleVisibility: .visible
        ) {
            if let sample = pendingDelete {
                Button("Delete Reading", role: .destructive) {
                    deleteSample(sample)
                    pendingDelete = nil
                }
            }
            Button("Cancel", role: .cancel) { pendingDelete = nil }
        } message: {
            if let sample = pendingDelete {
                Text("Removes \(formatted(sample.value(in: training.unit), unit: training.unit.label)) from \(WorkoutDay.label(sample.recordedAt, number: nil, year: true)). This cannot be undone.")
            }
        }
        .onChange(of: range) { _ in selection = nil }
        .onChange(of: training.bodyweightSamples.isEmpty) { isEmpty in
            if isEmpty { editing = false }
        }
    }

    private var entry: some View {
        let canSave = !draft.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
        return HStack(spacing: 8) {
            TextField("Bodyweight", text: $draft)
                .focused($draftFocused)
                .keyboardType(.decimalPad)
                .font(.body)
                .padding(.leading, 8)
            Text(training.unit.label)
                .font(.subheadline.weight(.medium))
                .foregroundStyle(.secondary)
            Button("Save", action: save)
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(.white)
                .padding(.horizontal, 16)
                .frame(minHeight: 36)
                .background(canSave ? AppPalette.accent : Color.secondary.opacity(0.35), in: Capsule())
                .frame(minHeight: AppMetrics.minimumTap)
                .disabled(!canSave)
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

    private var filteredSamples: [BodyweightSample] {
        training.bodyweightSamples.filter { range.contains($0.recordedAt) }
    }

    private var populatedRanges: Set<ChartRange> {
        Set(ChartRange.allCases.filter { candidate in
            training.bodyweightSamples.contains { candidate.contains($0.recordedAt) }
        })
    }

    private func chartPoints(from samples: [BodyweightSample]) -> [ChartPoint] {
        let numbers = WorkoutDay.numbers(oldestFirst: samples, date: \.recordedAt)
        return samples.map { sample in
            var point = ChartPoint(
                id: sample.id,
                performedAt: sample.recordedAt,
                estimatedOneRepMax: sample.value(in: training.unit),
                unit: training.unit
            )
            point.dayNumber = numbers[sample.id]
            return point
        }
    }

    /// A current reading saved before samples existed, shown until the next save.
    private var syntheticCurrent: BodyweightSample? {
        guard training.bodyweightSamples.isEmpty, let reading = training.bodyweight else { return nil }
        return BodyweightSample(id: "current", weight: reading.weight, unit: reading.unit, recordedAt: .now)
    }

    private func sentence(for summary: SeriesSummary?) -> String {
        guard let summary else { return "Factored lifts use this reading." }
        if summary.count == 1 { return "Factored lifts use this reading." }
        return summary.changeSentence(unitLabel: training.unit.label, comparedWith: "the first reading in this range")
            ?? "Factored lifts use this reading."
    }

    private func readingsList(points: [ChartPoint], samples: [BodyweightSample]) -> some View {
        let sampleByID = Dictionary(uniqueKeysWithValues: samples.map { ($0.id, $0) })
        let ordered = Array(points.reversed())
        return LazyVStack(spacing: 0) {
            ForEach(ordered) { point in
                let sample = sampleByID[point.id]
                HStack(spacing: 10) {
                    if editing, let sample {
                        Button(role: .destructive) {
                            draftFocused = false
                            pendingDelete = sample
                        } label: {
                            Image(systemName: "minus.circle.fill")
                                .font(.title3)
                                .foregroundStyle(AppPalette.negative)
                                .frame(width: AppMetrics.minimumTap, height: AppMetrics.minimumTap)
                                .contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)
                        .accessibilityLabel("Delete reading on \(point.dateLabel)")
                        .transition(reduceMotion ? .opacity : .move(edge: .leading).combined(with: .opacity))
                    }
                    Button {
                        if let sample {
                            draftFocused = false
                            editingSample = sample
                        }
                    } label: {
                        HStack(spacing: 8) {
                            Text(point.dateLabel)
                                .font(.body)
                                .foregroundStyle(.secondary)
                            Spacer()
                            Text(formatted(point.estimatedOneRepMax, unit: point.unit.label))
                                .font(.body)
                                .foregroundStyle(.primary)
                                .monospacedDigit()
                            if !editing {
                                Image(systemName: "chevron.right")
                                    .font(.caption.weight(.semibold))
                                    .foregroundStyle(.tertiary)
                                    .accessibilityHidden(true)
                            }
                        }
                        .frame(minHeight: AppMetrics.minimumTap)
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(TactileButtonStyle(pressedScale: 0.99, pressedOpacity: 0.82))
                    .disabled(sample == nil)
                }
                .overlay(alignment: .top) {
                    if point.id != ordered.first?.id { Divider() }
                }
                .contextMenu {
                    if let sample {
                        Button("Edit reading", systemImage: "pencil") {
                            draftFocused = false
                            editingSample = sample
                        }
                        Button(role: .destructive) {
                            draftFocused = false
                            pendingDelete = sample
                        } label: {
                            Label("Delete reading", systemImage: "trash")
                        }
                    }
                }
            }
        }
        .padding(.horizontal, 14)
        .background(
            AppPalette.surface,
            in: RoundedRectangle(cornerRadius: AppMetrics.cardRadius, style: .continuous)
        )
        .overlay(
            RoundedRectangle(cornerRadius: AppMetrics.cardRadius, style: .continuous)
                .strokeBorder(AppPalette.hairline, lineWidth: 0.5)
        )
        .animation(reduceMotion ? nil : .spring(response: 0.28, dampingFraction: 0.86), value: editing)
    }

    private func formatted(_ value: Double, unit: String) -> String {
        ChartGeometry.number(value) + " " + unit
    }

    private func save() {
        let formatter = NumberFormatter()
        formatter.numberStyle = .decimal
        let trimmed = draft.trimmingCharacters(in: .whitespacesAndNewlines)
        guard let number = formatter.number(from: trimmed), number.doubleValue > 0 else {
            failure = "Enter a bodyweight above zero."
            return
        }
        do {
            try training.save(bodyweight: BodyweightReading(weight: number.doubleValue, unit: training.unit))
            draft = ""
            draftFocused = false
            savePulse += 1
            Haptics.notification(.success)
        } catch {
            failure = "Bodyweight could not be saved."
        }
    }

    private func deleteSample(_ sample: BodyweightSample) {
        do {
            try training.deleteBodyweightSample(id: sample.id)
            if selection == sample.id { selection = nil }
            Haptics.notification(.warning)
        } catch {
            failure = "Reading could not be deleted."
        }
    }
}

private struct BodyweightEditorSheet: View {
    @Environment(\.dismiss) private var dismiss
    @State private var weight: Double
    @State private var unit: WeightUnit
    @State private var recordedAt: Date
    @State private var failure: String?
    @State private var confirmDelete = false
    private let sample: BodyweightSample
    var onSave: (BodyweightSample) throws -> Void
    var onDelete: () throws -> Void

    init(
        sample: BodyweightSample,
        displayUnit: WeightUnit,
        onSave: @escaping (BodyweightSample) throws -> Void,
        onDelete: @escaping () throws -> Void
    ) {
        self.sample = sample
        self.onSave = onSave
        self.onDelete = onDelete
        let initialWeight = sample.value(in: displayUnit)
        _weight = State(initialValue: (initialWeight * 10).rounded() / 10)
        _unit = State(initialValue: displayUnit)
        _recordedAt = State(initialValue: sample.recordedAt)
    }

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    HStack {
                        Text("Weight")
                        Spacer()
                        TextField("Weight", value: $weight, format: .number)
                            .keyboardType(.decimalPad)
                            .multilineTextAlignment(.trailing)
                            .monospacedDigit()
                    }
                    Picker("Unit", selection: Binding(
                        get: { unit },
                        set: { next in
                            let converted = OneRepMax.convert(weight, from: unit, to: next)
                            weight = (converted * 10).rounded() / 10
                            unit = next
                        }
                    )) {
                        Text("lb").tag(WeightUnit.lb)
                        Text("kg").tag(WeightUnit.kg)
                    }
                    DatePicker("Date", selection: $recordedAt, displayedComponents: .date)
                }
                Section {
                    Button("Delete Reading", role: .destructive) {
                        confirmDelete = true
                    }
                }
            }
            .navigationTitle("Edit Reading")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel", role: .cancel) { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save", action: save)
                        .disabled(!weight.isFinite || weight <= 0)
                }
            }
            .confirmationDialog("Delete this bodyweight reading?", isPresented: $confirmDelete, titleVisibility: .visible) {
                Button("Delete Reading", role: .destructive, action: remove)
                Button("Cancel", role: .cancel) {}
            } message: {
                Text("Removes \(ChartGeometry.number(sample.value(in: unit))) \(unit.label) from \(WorkoutDay.label(sample.recordedAt, number: nil, year: true)). This cannot be undone.")
            }
            .alert("Save Failed", isPresented: Binding(get: { failure != nil }, set: { if !$0 { failure = nil } })) {
                Button("OK") { failure = nil }
            } message: { Text(failure ?? "") }
        }
    }

    private func save() {
        var updated = sample
        updated.weight = weight
        updated.unit = unit
        updated.recordedAt = recordedAt
        do {
            try onSave(updated)
            dismiss()
        } catch {
            failure = "Reading could not be saved."
        }
    }

    private func remove() {
        do {
            try onDelete()
            dismiss()
        } catch {
            failure = "Reading could not be deleted."
        }
    }
}
