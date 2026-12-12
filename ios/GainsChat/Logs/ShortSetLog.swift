import SwiftUI

struct ShortSetLog: View {
    @Binding var weight: String
    @Binding var reps: String
    var unitLabel: String
    var log: (Double, Double) -> Void
    @FocusState private var weightFocused: Bool
    @FocusState private var repsFocused: Bool

    var body: some View {
        HStack(alignment: .bottom, spacing: 8) {
            field("Weight", unit: unitLabel, text: $weight, focused: $weightFocused, identifier: "shortSetWeight")
            field("Reps", unit: nil, text: $reps, focused: $repsFocused, identifier: "shortSetReps")
            Button(action: save) {
                Text("Log")
                    .font(.body.weight(.semibold))
                    .foregroundStyle(Color(uiColor: .systemBackground))
                    .frame(minWidth: 72, minHeight: AppMetrics.minimumTap)
                    .background(Color.primary, in: Capsule())
            }
            .buttonStyle(.plain)
            .disabled(!canSave)
            .accessibilityLabel("Log set")
            .accessibilityIdentifier("shortSetLog")
        }
        .toolbar {
            ToolbarItemGroup(placement: .keyboard) {
                Spacer()
                Button("Done") {
                    weightFocused = false
                    repsFocused = false
                }
            }
        }
    }

    private var canSave: Bool {
        guard let weight = Self.parse(weight), let reps = Self.parse(reps) else { return false }
        return weight > 0 && reps > 0 && reps <= 100
    }

    private func save() {
        guard let weight = Self.parse(weight), let reps = Self.parse(reps) else { return }
        log(weight, reps)
    }

    private func field(
        _ title: String,
        unit: String?,
        text: Binding<String>,
        focused: FocusState<Bool>.Binding,
        identifier: String
    ) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(unit.map { "\(title) (\($0))" } ?? title)
                .font(.caption)
                .foregroundStyle(.secondary)
            TextField("0", text: text)
                .focused(focused)
                .keyboardType(.decimalPad)
                .font(.title3.weight(.semibold))
                .monospacedDigit()
                .multilineTextAlignment(.center)
                .frame(maxWidth: .infinity, minHeight: AppMetrics.minimumTap)
                .padding(.horizontal, 8)
                .background(AppPalette.surface, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                .accessibilityLabel(title)
                .accessibilityIdentifier(identifier)
        }
    }

    static func parse(_ text: String) -> Double? {
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return nil }
        let formatter = NumberFormatter()
        formatter.locale = .current
        formatter.numberStyle = .decimal
        if let number = formatter.number(from: trimmed) { return number.doubleValue }
        return Double(trimmed.replacingOccurrences(of: ",", with: "."))
    }
}
