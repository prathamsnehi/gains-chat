import SwiftUI

struct QuietSummaryView: View {
    var session: GlanceSession

    var body: some View {
        VStack(spacing: 14) {
            Text(session.timestamp)
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .frame(maxWidth: .infinity)
            LazyVGrid(columns: columns, spacing: 18) {
                QuietStat(title: "Sets", value: session.sets)
                QuietStat(title: "Reps", value: session.reps)
                QuietStat(title: "Volume", value: session.volume)
                QuietStat(title: "Last", value: session.last)
            }
            .padding(16)
            .background(AppPalette.surface, in: RoundedRectangle(cornerRadius: 22, style: .continuous))
        }
        .accessibilityElement(children: .combine)
        .accessibilityLabel("\(session.timestamp). \(session.sets) sets, \(session.reps) reps, volume \(session.volume), last set \(session.last)")
        .accessibilityIdentifier("quietSummary")
    }

    private var columns: [GridItem] {
        [GridItem(.flexible(), alignment: .leading), GridItem(.flexible(), alignment: .leading)]
    }
}

struct QuietStat: View {
    var title: String
    var value: String

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(title)
                .font(.caption)
                .foregroundStyle(.secondary)
            Text(value)
                .font(.title3.weight(.semibold))
                .monospacedDigit()
                .foregroundStyle(.primary)
                .lineLimit(1)
                .minimumScaleFactor(0.7)
        }
        .frame(maxWidth: .infinity, minHeight: AppMetrics.minimumTap, alignment: .leading)
    }
}
