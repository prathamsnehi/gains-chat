import SwiftUI

struct DayRule: View {
    var title: String

    var body: some View {
        HStack(spacing: 12) {
            line
            Text(title)
                .font(.subheadline)
                .foregroundStyle(.secondary)
            line
        }
        .accessibilityElement(children: .combine)
    }

    private var line: some View {
        Rectangle()
            .fill(Color.secondary.opacity(0.35))
            .frame(height: 1)
    }
}
