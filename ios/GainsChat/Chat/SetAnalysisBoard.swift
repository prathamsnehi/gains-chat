import SwiftUI

struct SetAnalysisBoard: View {
    var analysis: SetAnalysis

    var body: some View {
        VStack(alignment: .leading, spacing: AppMetrics.stack) {
            SetAnalysisMark(analysis: analysis)
            UsualRangeBar(position: analysis.position, tone: analysis.tone)
            AnalysisLastSetLine(load: analysis.loadText)
            Text(analysis.recommendation)
                .font(.body)
                .bold()
                .fixedSize(horizontal: false, vertical: true)
                .accessibilityIdentifier("analysisRecommendation")
        }
        .padding(AppMetrics.inset)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(AppPalette.surface, in: RoundedRectangle(cornerRadius: AppMetrics.cardRadius, style: .continuous))
    }
}
