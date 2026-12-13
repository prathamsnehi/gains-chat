import SwiftUI

struct SetAnalysisCard: View {
    var analysis: SetAnalysis

    var body: some View {
        VStack(alignment: .leading, spacing: AppMetrics.stack) {
            Label("Analysis", systemImage: "sparkles")
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(AppPalette.accent)
                .accessibilityAddTraits(.isHeader)
            Text(analysis.trend)
                .font(.body)
                .fixedSize(horizontal: false, vertical: true)
                .accessibilityIdentifier("analysisTrend")
            SetAnalysisBoard(analysis: analysis)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .accessibilityIdentifier("analysisCard")
    }
}

#Preview {
    SetAnalysisCard(analysis: SetAnalysis(
        score: 86,
        title: "Above usual",
        explanation: "This set sits above your usual range for barbell bench press.",
        position: 0.8,
        tone: .above,
        trend: "Your last 7 sessions are still climbing.",
        recommendation: "Raise the weight by 5 lb next session.",
        loadText: "185 lb × 5"
    ))
    .padding()
    .background(AppPalette.canvas)
}
