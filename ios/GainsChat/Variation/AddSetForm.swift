import SwiftUI

struct AddSetForm: View {
    var exercises: [String]
    @Binding var exercise: String
    @Binding var weight: String
    @Binding var reps: String
    var add: @MainActor () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Add a set")
                .font(.headline)
            Picker("Exercise", selection: $exercise) {
                ForEach(exercises, id: \.self) { name in
                    Text(name).tag(name)
                }
            }
            TextField("Weight in pounds", text: $weight)
                .keyboardType(.decimalPad)
                .textFieldStyle(.roundedBorder)
            TextField("Reps", text: $reps)
                .keyboardType(.numberPad)
                .textFieldStyle(.roundedBorder)
            Button("Add to session", action: add)
                .buttonStyle(.borderedProminent)
                .frame(minHeight: AppMetrics.minimumTap)
                .disabled(!canAdd)
                .accessibilityIdentifier("addSetConfirm")
        }
        .padding(14)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(AppPalette.surface, in: RoundedRectangle(cornerRadius: AppMetrics.cardRadius, style: .continuous))
    }

    private var canAdd: Bool {
        guard let weight = Double(weight.replacingOccurrences(of: ",", with: ".")),
              let reps = Int(reps) else { return false }
        return weight > 0 && reps > 0
    }
}
