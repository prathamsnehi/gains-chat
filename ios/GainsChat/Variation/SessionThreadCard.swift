import SwiftUI

struct SessionThreadCard: View {
    var session: WorkoutSession

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(alignment: .firstTextBaseline, spacing: 8) {
                Image(systemName: "checkmark.circle.fill")
                    .foregroundStyle(AppPalette.accent)
                    .accessibilityHidden(true)
                VStack(alignment: .leading, spacing: 2) {
                    Text(session.title)
                        .font(.headline)
                    Text("\(session.durationMinutes) min · \(session.tag)")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }
                Spacer(minLength: 8)
            }
            ForEach(session.exerciseNames, id: \.self) { name in
                VStack(alignment: .leading, spacing: 2) {
                    Text(name)
                        .font(.subheadline.weight(.semibold))
                    ForEach(session.sets(for: name)) { set in
                        Text("\(TrendComparison.pounds(set.weight)) × \(set.reps)")
                            .font(.body.monospacedDigit())
                    }
                }
            }
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(AppPalette.surface, in: RoundedRectangle(cornerRadius: AppMetrics.cardRadius, style: .continuous))
        .accessibilityIdentifier("sessionThread")
    }
}
