import SwiftUI

struct SetAnalysisBoard: View {
    var analysis: SetAnalysis
    var insight: ChatMessage.Insight?
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    var body: some View {
        if let previous = analysis.previousLoad {
            let layout = dynamicTypeSize >= .xxLarge
                ? AnyLayout(VStackLayout(alignment: .leading, spacing: AppMetrics.stack))
                : AnyLayout(HStackLayout(alignment: .center, spacing: AppMetrics.stack))
            let sessions = analysis.sessions
            layout {
                VStack(alignment: .leading, spacing: 6) {
                    Text("Last set · \(previous)")
                        .font(.footnote)
                        .monospacedDigit()
                        .foregroundStyle(.secondary)
                        .accessibilityIdentifier("lastSetLine")
                    if let summary = analysis.summary(insight) {
                        Text(summary)
                            .font(.subheadline.weight(.medium))
                            .fixedSize(horizontal: false, vertical: true)
                            .accessibilityIdentifier("analysisTrend")
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                if sessions.count >= 2 {
                    SessionOutlineChart(sessions: sessions, unitLabel: analysis.unit.label)
                } else {
                    Text("Two 1RM estimates are needed for a trend.")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
            }
        } else {
            Label {
                VStack(alignment: .leading, spacing: 3) {
                    Text("First set for this exercise")
                        .font(.subheadline.weight(.medium))
                    Text("Your trend will appear after your next set.")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
            } icon: {
                Image(systemName: "chart.line.uptrend.xyaxis")
                    .foregroundStyle(AppPalette.accent)
            }
            .accessibilityElement(children: .combine)
            .accessibilityIdentifier("firstSetBaseline")
        }
    }
}
