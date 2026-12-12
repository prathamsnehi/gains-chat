import SwiftUI

struct SessionBoard: View {
    @ObservedObject var session: OneSurfaceSession
    var unitLabel: String
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    var body: some View {
        VStack(alignment: .leading, spacing: AppMetrics.stack) {
            if dynamicTypeSize.isAccessibilitySize {
                ProgressMarkView(mark: session.mark)
                SessionTrendChart(samples: session.trend, unitLabel: unitLabel)
            } else {
                HStack(alignment: .center, spacing: 12) {
                    ProgressMarkView(mark: session.mark)
                        .layoutPriority(1)
                    SessionTrendChart(samples: session.trend, unitLabel: unitLabel)
                }
            }
            UsualRangeTrack(position: session.mark.position, tone: session.mark.tone)
            LastSetLine(set: session.sets.last, unitLabel: unitLabel)
        }
        .padding(AppMetrics.inset)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(AppPalette.surface, in: RoundedRectangle(cornerRadius: AppMetrics.cardRadius, style: .continuous))
        .accessibilityIdentifier("sessionBoard")
    }
}
