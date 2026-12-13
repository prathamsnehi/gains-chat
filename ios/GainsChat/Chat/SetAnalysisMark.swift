import SwiftUI

struct SetAnalysisMark: View {
    var analysis: SetAnalysis

    var body: some View {
        VStack(alignment: .leading, spacing: AppMetrics.tight) {
            ViewThatFits(in: .horizontal) {
                HStack(alignment: .firstTextBaseline, spacing: 8) {
                    score
                    label
                }
                VStack(alignment: .leading, spacing: 4) {
                    score
                    label
                }
            }
            Text(analysis.explanation)
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(analysis.score), \(analysis.title). \(analysis.explanation)")
        .accessibilityIdentifier("progressMark")
    }

    private var score: some View {
        Text(analysis.score.formatted())
            .font(.largeTitle.bold())
            .monospacedDigit()
            .foregroundStyle(tint)
    }

    private var label: some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(analysis.title)
                .font(.caption.weight(.semibold))
                .foregroundStyle(tint)
            Image(systemName: analysis.symbolName)
                .font(.caption.weight(.semibold))
                .foregroundStyle(tint)
                .accessibilityHidden(true)
        }
    }

    private var tint: Color {
        switch analysis.tone {
        case .above: .orange
        case .inside: .green
        case .under: .red
        }
    }
}
