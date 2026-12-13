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
    let start = Date(timeIntervalSince1970: 1_765_555_200)
    SetAnalysisCard(analysis: SetAnalysis(
        trend: "Your last 5 sessions are still climbing.",
        recommendation: "Raise the weight by 5 lb next session.",
        previousLoad: "180 lb × 5",
        sessions: (0..<5).map { index in
            SetAnalysis.Session(
                id: "s\(index)",
                date: start.addingTimeInterval(Double(index) * 86_400 * 7),
                estimatedMax: 200 + Double(index) * 8
            )
        },
        unitLabel: "lb"
    ))
    .padding()
    .background(AppPalette.canvas)
}
