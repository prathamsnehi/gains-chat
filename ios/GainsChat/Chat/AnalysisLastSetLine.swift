import SwiftUI

struct AnalysisLastSetLine: View {
    var load: String?

    var body: some View {
        VStack(alignment: .leading, spacing: 2) {
            Text("Last set")
                .font(.subheadline)
                .foregroundStyle(.secondary)
            Text(load ?? "None yet")
                .font(.title3.weight(.semibold))
                .monospacedDigit()
        }
        .accessibilityElement(children: .combine)
        .accessibilityIdentifier("lastSetLine")
    }
}
