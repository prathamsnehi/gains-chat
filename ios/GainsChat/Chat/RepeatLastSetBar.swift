import SwiftUI
import GainsCore

/// A new set prefilled from the last one. Saving creates another record and leaves history editable on its own sheet.
struct RepeatLastSetBar: View {
    var source: LiftRecord
    var busy: Bool
    var log: (Double, Double, WeightUnit) -> Void

    @State private var weight: String
    @State private var reps: String
    @State private var unit: WeightUnit
    @State private var enteredUnit: WeightUnit

    init(source: LiftRecord, busy: Bool, log: @escaping (Double, Double, WeightUnit) -> Void) {
        self.source = source
        self.busy = busy
        self.log = log
        _weight = State(initialValue: Self.format(source.weight))
        _reps = State(initialValue: Self.format(source.reps))
        _unit = State(initialValue: source.unit)
        _enteredUnit = State(initialValue: source.unit)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("New set")
                .font(.caption)
                .foregroundStyle(.secondary)
            Text(source.exerciseName)
                .font(.headline)
            HStack(spacing: 8) {
                decimalField("Weight", text: $weight)
                Picker("Unit", selection: $unit) {
                    Text("lb").tag(WeightUnit.lb)
                    Text("kg").tag(WeightUnit.kg)
                }
                .pickerStyle(.segmented)
                .frame(maxWidth: 132)
                .accessibilityLabel("Unit")
                Text("×")
                    .foregroundStyle(.secondary)
                    .accessibilityHidden(true)
                decimalField("Reps", text: $reps)
            }
            Button(action: submit) {
                Text("Log set")
                    .font(.body.weight(.semibold))
                    .frame(maxWidth: .infinity, minHeight: AppMetrics.minimumTap)
            }
            .buttonStyle(.plain)
            .foregroundStyle(Color(uiColor: .systemBackground))
            .background(Color.primary, in: Capsule())
            .disabled(busy || !canLog)
            .opacity(busy || !canLog ? 0.4 : 1)
        }
        .padding(12)
        .background(AppPalette.surface, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
        .accessibilityIdentifier("repeatLastSet")
        .onChange(of: unit) { newUnit in
            convertWeight(to: newUnit)
        }
    }

    private var canLog: Bool {
        guard let weight = Self.parse(weight), let reps = Self.parse(reps) else { return false }
        return weight > 0 && reps > 0 && reps <= 100
    }

    private func decimalField(_ title: String, text: Binding<String>) -> some View {
        TextField(title, text: text)
            .keyboardType(.decimalPad)
            .font(.title3.monospacedDigit())
            .padding(.horizontal, 10)
            .frame(minHeight: AppMetrics.minimumTap)
            .background(AppPalette.canvas, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
            .accessibilityLabel(title)
    }

    private func convertWeight(to newUnit: WeightUnit) {
        guard newUnit != enteredUnit, let value = Self.parse(weight) else {
            enteredUnit = newUnit
            return
        }
        weight = Self.format(OneRepMax.convert(value, from: enteredUnit, to: newUnit))
        enteredUnit = newUnit
    }

    private func submit() {
        guard let weight = Self.parse(weight), let reps = Self.parse(reps), reps <= 100 else { return }
        UIApplication.shared.sendAction(#selector(UIResponder.resignFirstResponder), to: nil, from: nil, for: nil)
        log(weight, reps, unit)
    }

    private static func parse(_ text: String) -> Double? {
        let formatter = NumberFormatter()
        formatter.numberStyle = .decimal
        guard let number = formatter.number(from: text.trimmingCharacters(in: .whitespacesAndNewlines)) else { return nil }
        let value = number.doubleValue
        guard value.isFinite, value > 0 else { return nil }
        return value
    }

    private static func format(_ value: Double) -> String {
        value.formatted(.number.precision(.fractionLength(0...1)))
    }
}
