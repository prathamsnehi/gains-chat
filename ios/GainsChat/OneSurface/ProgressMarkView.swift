import SwiftUI

struct ProgressMarkView: View {
    var mark: ProgressMark

    var body: some View {
        VStack(alignment: .leading, spacing: AppMetrics.tight) {
            HStack(alignment: .firstTextBaseline, spacing: 8) {
                Text(mark.score.formatted())
                    .font(.largeTitle.bold())
                    .monospacedDigit()
                    .foregroundStyle(tint)
                VStack(alignment: .leading, spacing: 2) {
                    Text(mark.title)
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(tint)
                    Image(systemName: mark.symbolName)
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(tint)
                        .accessibilityHidden(true)
                }
            }
            Text(mark.sentence)
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Progress mark, \(mark.score), \(mark.title). \(mark.sentence)")
        .accessibilityIdentifier("progressMark")
    }

    private var tint: Color {
        switch mark.tone {
        case .above: Color.orange
        case .inside: Color.green
        case .under: Color.red
        }
    }
}
