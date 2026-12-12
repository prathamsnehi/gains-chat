import SwiftUI

struct DenseChatStrip: View {
    @ObservedObject var session: OneSurfaceSession
    var unitLabel: String
    @State private var analysisOpen = false

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Spacer(minLength: 48)
                Text(session.userText)
                    .font(.body)
                    .multilineTextAlignment(.leading)
                    .padding(.horizontal, 14)
                    .padding(.vertical, 8)
                    .background(
                        Color.primary.opacity(0.08),
                        in: RoundedRectangle(cornerRadius: AppMetrics.bubbleRadius, style: .continuous)
                    )
            }
            Button(action: toggleAnalysis) {
                Label("Analysis", systemImage: "sparkles")
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(AppPalette.accent)
                    .frame(maxWidth: .infinity, minHeight: AppMetrics.minimumTap, alignment: .leading)
            }
            .buttonStyle(.plain)
            .accessibilityHint(analysisOpen ? "Hides how the mark is calculated" : "Shows how the mark is calculated")
            if analysisOpen {
                Text("Compared with the median estimated max of the last \(session.history.count) weeks.")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
            Text(session.assistantText)
                .font(.body)
                .lineLimit(4)
            HStack(spacing: 8) {
                Button("Same weight") { session.useSameWeight() }
                    .buttonStyle(.bordered)
                    .frame(minHeight: AppMetrics.minimumTap)
                Button(addChipTitle) { session.changeWeight(by: session.step(for: unitLabel)) }
                    .buttonStyle(.bordered)
                    .frame(minHeight: AppMetrics.minimumTap)
            }
        }
        .accessibilityIdentifier("denseChat")
    }

    private var addChipTitle: String {
        let step = session.step(for: unitLabel)
        let amount = step.formatted(.number.precision(.fractionLength(0...1)))
        return "Add \(amount) \(unitLabel)"
    }

    private func toggleAnalysis() {
        analysisOpen.toggle()
    }
}
