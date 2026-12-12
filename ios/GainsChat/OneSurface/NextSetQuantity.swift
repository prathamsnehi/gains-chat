import SwiftUI

struct NextSetQuantity: View {
    var title: String
    var value: String
    var unit: String?
    var decreaseLabel: String
    var increaseLabel: String
    var decrease: @MainActor () -> Void
    var increase: @MainActor () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(title)
                .font(.caption)
                .foregroundStyle(.secondary)
            HStack(spacing: 4) {
                Button(decreaseLabel, systemImage: "minus", action: decrease)
                    .labelStyle(.iconOnly)
                    .buttonStyle(.bordered)
                    .frame(minWidth: AppMetrics.minimumTap, minHeight: AppMetrics.minimumTap)
                Text(value)
                    .font(.title3.weight(.semibold))
                    .monospacedDigit()
                    .lineLimit(1)
                    .minimumScaleFactor(0.7)
                    .frame(minWidth: 36)
                if let unit {
                    Text(unit)
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }
                Button(increaseLabel, systemImage: "plus", action: increase)
                    .labelStyle(.iconOnly)
                    .buttonStyle(.bordered)
                    .frame(minWidth: AppMetrics.minimumTap, minHeight: AppMetrics.minimumTap)
            }
        }
        .accessibilityElement(children: .contain)
    }
}
