import SwiftUI

struct LastSetLine: View {
    var set: MockSet?
    var unitLabel: String

    var body: some View {
        HStack(alignment: .center, spacing: 12) {
            VStack(alignment: .leading, spacing: 2) {
                Text("Last set")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                Text(set?.loadText(unitLabel: unitLabel) ?? "None yet")
                    .font(.title3.weight(.semibold))
                    .monospacedDigit()
            }
            Spacer(minLength: 8)
            if set != nil {
                Label("Logged", systemImage: "checkmark.circle.fill")
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(.green)
            }
        }
        .accessibilityElement(children: .combine)
        .accessibilityIdentifier("lastSetLine")
    }
}
