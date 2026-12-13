import SwiftUI

struct SetAnalysisBoard: View {
    var analysis: SetAnalysis
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    var body: some View {
        Group {
            if dynamicTypeSize.isAccessibilitySize {
                VStack(alignment: .leading, spacing: AppMetrics.stack) {
                    details
                    SessionOutlineChart(sessions: analysis.sessions, unitLabel: analysis.unitLabel)
                }
            } else {
                HStack(alignment: .center, spacing: 12) {
                    details
                        .layoutPriority(1)
                    SessionOutlineChart(sessions: analysis.sessions, unitLabel: analysis.unitLabel)
                }
            }
        }
        .padding(AppMetrics.inset)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(AppPalette.surface, in: RoundedRectangle(cornerRadius: AppMetrics.cardRadius, style: .continuous))
    }

    private var details: some View {
        VStack(alignment: .leading, spacing: AppMetrics.stack) {
            AnalysisLastSetLine(load: analysis.previousLoad)
            Text(analysis.recommendation)
                .font(.body)
                .bold()
                .fixedSize(horizontal: false, vertical: true)
                .accessibilityIdentifier("analysisRecommendation")
        }
    }
}
