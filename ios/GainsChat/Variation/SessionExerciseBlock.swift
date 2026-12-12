import SwiftUI

struct SessionExerciseBlock: View {
    var name: String
    var position: Int
    var total: Int
    var sets: [SessionSet]
    var effort: @MainActor (SessionSet) -> String?

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack(alignment: .firstTextBaseline) {
                Text(name)
                    .font(.headline)
                Spacer(minLength: 8)
                Text("\(position) of \(total)")
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(AppPalette.accent)
            }
            ForEach(sets) { set in
                SessionSetRow(
                    weight: TrendComparison.pounds(set.weight),
                    reps: set.reps,
                    effort: effort(set)
                )
            }
        }
        .padding(14)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(AppPalette.surface, in: RoundedRectangle(cornerRadius: AppMetrics.cardRadius, style: .continuous))
    }
}
