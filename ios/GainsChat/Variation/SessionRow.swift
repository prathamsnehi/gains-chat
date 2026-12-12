import SwiftUI

struct SessionRow: View {
    var session: WorkoutSession

    var body: some View {
        HStack(alignment: .center, spacing: 12) {
            Image(systemName: session.isOpen ? "circle" : "checkmark.circle.fill")
                .foregroundStyle(session.isOpen ? Color.secondary : AppPalette.accent)
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 2) {
                Text(session.title)
                    .font(.headline)
                Text(detail)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }
            Spacer(minLength: 8)
        }
        .frame(maxWidth: .infinity, minHeight: AppMetrics.minimumTap, alignment: .leading)
        .padding(.vertical, 4)
        .accessibilityElement(children: .combine)
        .accessibilityIdentifier("session.\(session.id)")
    }

    private var detail: String {
        let length = "\(session.durationMinutes) min · \(session.tag)"
        return session.isOpen ? "In progress · \(length)" : length
    }
}
