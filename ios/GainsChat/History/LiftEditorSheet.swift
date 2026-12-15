import SwiftUI
import GainsCore

struct LiftEditorSheet: View {
    private enum Field: Hashable {
        case bodyweight
        case weight
        case reps
    }

    @Environment(\.dismiss) private var dismiss
    @FocusState private var focused: Field?
    @State private var weightText: String
    @State private var repsText: String
    @State private var snapshotText: String
    @State private var assisted: Bool
    @State private var unit: WeightUnit
    @State private var performedAt: Date
    @State private var saveFailed = false

    private let lift: LiftRecord
    private let showsBodyweight: Bool
    private let formula: MaxFormula
    private let currentBodyweight: BodyweightReading?
    private let onSave: (LiftRecord) throws -> Void

    private let initialWeightText: String
    private let initialRepsText: String
    private let initialSnapshotText: String
    private let initialAssisted: Bool
    private let initialUnit: WeightUnit

    init(
        lift: LiftRecord,
        factorsBodyweight: Bool,
        displayUnit: WeightUnit? = nil,
        formula: MaxFormula,
        currentBodyweight: BodyweightReading? = nil,
        onSave: @escaping (LiftRecord) throws -> Void
    ) {
        self.lift = lift
        self.formula = formula
        self.currentBodyweight = currentBodyweight
        self.onSave = onSave

        let targetUnit = displayUnit ?? lift.unit
        let converted = lift.converted(to: targetUnit)
        let showsBW = factorsBodyweight || lift.bodyweightSnapshot != nil
        self.showsBodyweight = showsBW

        let initialAssisted = showsBW && converted.weight < 0
        let weightValue = showsBW ? abs(converted.weight) : converted.weight
        let weightStr = Self.formatInput(weightValue)
        let repsStr = Self.formatInput(converted.reps)

        let snapshotValue: Double?
        if let existing = converted.bodyweightSnapshot {
            snapshotValue = existing
        } else if showsBW, let reading = currentBodyweight {
            snapshotValue = OneRepMax.convert(reading.weight, from: reading.unit, to: targetUnit)
        } else {
            snapshotValue = nil
        }
        let snapshotStr = snapshotValue.map(Self.formatInput) ?? ""

        self.initialWeightText = weightStr
        self.initialRepsText = repsStr
        self.initialSnapshotText = snapshotStr
        self.initialAssisted = initialAssisted
        self.initialUnit = targetUnit

        _weightText = State(initialValue: weightStr)
        _repsText = State(initialValue: repsStr)
        _snapshotText = State(initialValue: snapshotStr)
        _assisted = State(initialValue: initialAssisted)
        _unit = State(initialValue: targetUnit)
        _performedAt = State(initialValue: lift.performedAt)
    }

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    previewHeader
                }

                Section {
                    if showsBodyweight {
                        bodyweightRow
                        Picker("Load direction", selection: $assisted) {
                            Text("Added").tag(false)
                            Text("Assisted").tag(true)
                        }
                        .pickerStyle(.segmented)
                        .onChange(of: assisted) { _ in Haptics.selection() }
                    }
                    weightRow
                    repsRow
                }

                Section {
                    Picker("Unit", selection: unitBinding) {
                        Text("lb").tag(WeightUnit.lb)
                        Text("kg").tag(WeightUnit.kg)
                    }
                    .pickerStyle(.segmented)
                    DatePicker("Date", selection: $performedAt, in: ...Date.now, displayedComponents: .date)
                }

                if saveFailed {
                    Section {
                        Text("This set could not be saved.")
                            .foregroundStyle(AppPalette.negative)
                    }
                }
            }
            .scrollDismissesKeyboard(.interactively)
            .navigationTitle("Edit set")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel", role: .cancel, action: cancel)
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save", action: save)
                        .disabled(!canSave)
                }
                ToolbarItemGroup(placement: .keyboard) {
                    Spacer()
                    Button("Done") { focused = nil }
                }
            }
        }
        .presentationDetents([.medium, .large])
        .presentationDragIndicator(.visible)
    }

    private var isModified: Bool {
        weightText != initialWeightText
            || repsText != initialRepsText
            || snapshotText != initialSnapshotText
            || assisted != initialAssisted
            || unit != initialUnit
    }

    private var previewHeader: some View {
        let estimate = liveEstimate
        let original = lift.estimate(unit: unit, formula: formula)
        let delta: Double? = {
            guard isModified, let estimate, let original else { return nil }
            let diff = ((estimate - original) * 10).rounded() / 10
            return diff == 0 ? nil : diff
        }()

        return VStack(alignment: .leading, spacing: 6) {
            Text(lift.exerciseName)
                .font(.headline)
            previewLoadText
                .font(.title2.weight(.semibold))
                .monospacedDigit()
            HStack(alignment: .center, spacing: 8) {
                Text("Est. 1RM \(estimate.map { ChartGeometry.number($0) + " " + unit.label } ?? "—")")
                    .font(.subheadline)
                    .monospacedDigit()
                    .foregroundStyle(.secondary)
                if let delta {
                    Text(ChartGeometry.signedDelta(delta, unit: unit.label))
                        .font(.caption.weight(.semibold))
                        .monospacedDigit()
                        .foregroundStyle(delta > 0 ? AppPalette.positive : AppPalette.negative)
                        .padding(.horizontal, 7)
                        .padding(.vertical, 3)
                        .background(
                            delta > 0 ? AppPalette.accentTint : AppPalette.negative.opacity(0.12),
                            in: Capsule()
                        )
                }
            }
        }
        .padding(.vertical, 4)
    }

    private var previewLoadText: Text {
        let weightPart: String
        if let weight = parsedWeight {
            if showsBodyweight {
                if weight == 0 {
                    weightPart = "BW"
                } else {
                    let amount = ChartGeometry.number(abs(weight)) + " " + unit.label
                    weightPart = "BW " + (weight > 0 ? "+ " : "− ") + amount
                }
            } else {
                weightPart = ChartGeometry.number(weight) + " " + unit.label
            }
        } else {
            weightPart = "— \(unit.label)"
        }
        let repsPart = parsedReps.map(ChartGeometry.number) ?? "—"
        if #available(iOS 17, *) {
            return Text(weightPart)
                + Text(" × ").fontWeight(.regular).foregroundStyle(.tertiary)
                + Text(repsPart)
        } else {
            return Text(weightPart)
                + Text(" × ").fontWeight(.regular).foregroundColor(Color(uiColor: .tertiaryLabel))
                + Text(repsPart)
        }
    }

    private var bodyweightRow: some View {
        VStack(alignment: .leading, spacing: 8) {
            LabeledContent("Bodyweight") {
                HStack(spacing: 6) {
                    TextField("0", text: $snapshotText)
                        .keyboardType(.decimalPad)
                        .multilineTextAlignment(.trailing)
                        .monospacedDigit()
                        .focused($focused, equals: .bodyweight)
                    Text(unit.label)
                        .foregroundStyle(.secondary)
                }
            }
            if let currentBW = currentBodyweightInUnit,
               parsedSnapshot.map({ abs($0 - currentBW) >= 0.05 }) ?? true {
                Button {
                    Haptics.selection()
                    snapshotText = Self.formatInput(currentBW)
                } label: {
                    Label("Use current BW (\(ChartGeometry.number(currentBW)) \(unit.label))", systemImage: "scalemass")
                        .font(.caption.weight(.medium))
                        .foregroundStyle(AppPalette.accent)
                }
                .buttonStyle(.plain)
            }
        }
    }

    private var weightRow: some View {
        let step: Double = unit == .lb ? 5 : 2.5
        let stepLabel = ChartGeometry.number(step)
        let title = showsBodyweight ? (assisted ? "Assisted weight" : "Added weight") : "Weight"
        return VStack(alignment: .leading, spacing: 8) {
            LabeledContent(title) {
                HStack(spacing: 6) {
                    TextField("0", text: $weightText)
                        .keyboardType(.decimalPad)
                        .multilineTextAlignment(.trailing)
                        .monospacedDigit()
                        .focused($focused, equals: .weight)
                    Text(unit.label)
                        .foregroundStyle(.secondary)
                }
            }
            HStack(spacing: 8) {
                Spacer()
                nudgeButton("−\(stepLabel)") { nudgeWeight(by: -step) }
                nudgeButton("+\(stepLabel)") { nudgeWeight(by: step) }
            }
        }
    }

    private var repsRow: some View {
        VStack(alignment: .leading, spacing: 8) {
            LabeledContent("Reps") {
                TextField("0", text: $repsText)
                    .keyboardType(.decimalPad)
                    .multilineTextAlignment(.trailing)
                    .monospacedDigit()
                    .focused($focused, equals: .reps)
            }
            HStack(spacing: 8) {
                Spacer()
                nudgeButton("−1") { nudgeReps(by: -1) }
                nudgeButton("+0.5") { nudgeReps(by: 0.5) }
                nudgeButton("+1") { nudgeReps(by: 1) }
            }
        }
    }

    private func nudgeButton(_ label: String, action: @escaping () -> Void) -> some View {
        Button {
            Haptics.selection()
            action()
        } label: {
            Text(label)
                .font(.caption.weight(.semibold))
                .monospacedDigit()
                .foregroundStyle(.primary)
                .padding(.horizontal, 11)
                .padding(.vertical, 6)
                .background(AppPalette.controlFill, in: Capsule())
        }
        .buttonStyle(.plain)
    }

    private var unitBinding: Binding<WeightUnit> {
        Binding(get: { unit }, set: { next in
            guard next != unit else { return }
            Haptics.selection()
            if let magnitude = parsedWeightMagnitude {
                let converted = OneRepMax.convert(magnitude, from: unit, to: next)
                weightText = Self.formatInput(Self.roundToHalf(converted))
            }
            if let snapshot = parsedSnapshot {
                let converted = OneRepMax.convert(snapshot, from: unit, to: next)
                snapshotText = Self.formatInput(Self.roundToHalf(converted))
            }
            unit = next
        })
    }

    private var currentBodyweightInUnit: Double? {
        currentBodyweight.map { OneRepMax.convert($0.weight, from: $0.unit, to: unit) }
    }

    private var parsedWeightMagnitude: Double? {
        let trimmed = weightText.trimmingCharacters(in: .whitespacesAndNewlines)
        if showsBodyweight, trimmed.isEmpty { return 0 }
        guard let value = Self.parseDecimal(trimmed), value.isFinite, value >= 0 else { return nil }
        return value
    }

    private var parsedWeight: Double? {
        guard let magnitude = parsedWeightMagnitude else { return nil }
        if showsBodyweight {
            return assisted ? -magnitude : magnitude
        }
        return magnitude
    }

    private var parsedReps: Double? {
        guard let value = Self.parseDecimal(repsText), value.isFinite else { return nil }
        return value
    }

    private var parsedSnapshot: Double? {
        guard let value = Self.parseDecimal(snapshotText), value.isFinite else { return nil }
        return value
    }

    private var liveEstimate: Double? {
        guard let weight = parsedWeight, let reps = parsedReps, reps > 0 else { return nil }
        let snapshot = showsBodyweight ? parsedSnapshot : nil
        if showsBodyweight, (snapshot ?? 0) <= 0 { return nil }
        let effective = LiftLoad.effective(weight: weight, snapshot: snapshot)
        return formula.estimate(load: effective, reps: reps)
    }

    private var canSave: Bool {
        guard let reps = parsedReps, reps > 0, reps <= 100 else { return false }
        guard let weight = parsedWeight else { return false }
        if showsBodyweight {
            guard let snapshot = parsedSnapshot, snapshot > 0 else { return false }
            return snapshot + weight > 0
        }
        return weight > 0
    }

    private func nudgeWeight(by delta: Double) {
        let current = parsedWeightMagnitude ?? 0
        let floor: Double = showsBodyweight ? 0 : (unit == .lb ? 1 : 0.5)
        let next = max(floor, current + delta)
        weightText = Self.formatInput(next)
    }

    private func nudgeReps(by delta: Double) {
        let current = parsedReps ?? 0
        let next = min(100, max(0.5, current + delta))
        repsText = Self.formatInput(next)
    }

    private func cancel() {
        dismiss()
    }

    private func save() {
        guard let weight = parsedWeight, let reps = parsedReps else { return }
        let snapshot = showsBodyweight ? parsedSnapshot : nil
        let loadChanged = weightText != initialWeightText
            || snapshotText != initialSnapshotText
            || assisted != initialAssisted
            || unit != initialUnit
            || (showsBodyweight && lift.bodyweightSnapshot == nil)

        var updated = lift
        updated.weight = loadChanged ? weight : lift.weight
        updated.reps = reps
        updated.unit = loadChanged ? unit : lift.unit
        updated.performedAt = performedAt
        updated.bodyweightSnapshot = loadChanged ? snapshot : lift.bodyweightSnapshot

        do {
            try onSave(updated)
            Haptics.notification(.success)
            dismiss()
        } catch {
            Haptics.notification(.error)
            saveFailed = true
        }
    }

    private static func roundToHalf(_ value: Double) -> Double {
        (value * 2).rounded() / 2
    }

    private static func formatInput(_ value: Double) -> String {
        let rounded = (value * 10).rounded() / 10
        if rounded == rounded.rounded() {
            return String(Int(rounded))
        }
        return String(format: "%.1f", rounded)
    }

    private static func parseDecimal(_ raw: String) -> Double? {
        let trimmed = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return nil }
        if let direct = Double(trimmed) { return direct }
        let normalized = trimmed.replacingOccurrences(of: ",", with: ".")
        if let dotParsed = Double(normalized) { return dotParsed }
        let formatter = NumberFormatter()
        formatter.numberStyle = .decimal
        return formatter.number(from: trimmed)?.doubleValue
    }
}
