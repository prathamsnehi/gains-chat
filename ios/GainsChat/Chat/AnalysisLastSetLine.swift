import SwiftUI

struct AnalysisLastSetLine: View {
    var load: String

    var body: some View {
        HStack(alignment: .center, spacing: 12) {
            VStack(alignment: .leading, spacing: 2) {
                Text("Last set")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                Text(load)
                    .font(.title3.weight(.semibold))
                    .monospacedDigit()
            }
            Spacer(minLength: 8)
            Label("Logged", systemImage: "checkmark.circle.fill")
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(.green)
        }
        .accessibilityElement(children: .combine)
        .accessibilityIdentifier("lastSetLine")
    }
}
