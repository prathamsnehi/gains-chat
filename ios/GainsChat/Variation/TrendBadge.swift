import SwiftUI

struct TrendBadge: View {
    var comparison: TrendComparison

    var body: some View {
        HStack(spacing: 4) {
            Image(systemName: symbol)
                .accessibilityHidden(true)
            Text(comparison.badge)
                .font(.subheadline.weight(.semibold))
                .monospacedDigit()
        }
        .padding(.horizontal, 10)
        .frame(minHeight: 32)
        .foregroundStyle(tint)
        .background(tint.opacity(0.15), in: Capsule())
    }

    private var symbol: String {
        switch comparison.direction {
        case .up: "arrow.up"
        case .down: "arrow.down"
        case .flat: "equal"
        case .missing: "minus"
        }
    }

    private var tint: Color {
        switch comparison.direction {
        case .up: Color.green
        case .down: Color.orange
        case .flat, .missing: Color.secondary
        }
    }
}
