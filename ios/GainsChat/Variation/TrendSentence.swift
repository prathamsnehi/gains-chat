import SwiftUI

struct TrendSentence: View {
    var comparison: TrendComparison
    var identifier: String

    var body: some View {
        VStack(alignment: .leading, spacing: AppMetrics.tight) {
            TrendBadge(comparison: comparison)
            Text(comparison.sentence)
                .font(.subheadline)
                .fixedSize(horizontal: false, vertical: true)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .accessibilityElement(children: .combine)
        .accessibilityIdentifier(identifier)
    }
}
