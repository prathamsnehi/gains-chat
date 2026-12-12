import SwiftUI

struct SessionSetRow: View {
    var weight: String
    var reps: Int
    var effort: String?

    var body: some View {
        HStack(alignment: .firstTextBaseline, spacing: 10) {
            Image(systemName: "checkmark.circle.fill")
                .foregroundStyle(AppPalette.accent)
                .accessibilityHidden(true)
            Text("\(weight) × \(reps)")
                .font(.body.monospacedDigit())
                .frame(maxWidth: .infinity, alignment: .leading)
            if let effort {
                Text(effort)
                    .font(.subheadline.weight(.semibold))
                    .monospacedDigit()
                    .foregroundStyle(Color.orange)
            }
        }
        .frame(minHeight: AppMetrics.minimumTap)
        .accessibilityElement(children: .combine)
    }
}
