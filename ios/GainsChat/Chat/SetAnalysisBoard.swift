import SwiftUI

struct SetAnalysisBoard: View {
    var analysis: SetAnalysis
    var insight: ChatMessage.Insight?
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    private var horizontal: Bool { dynamicTypeSize < .xxLarge }

    var body: some View {
        let layout = horizontal
            ? AnyLayout(HStackLayout(alignment: .center, spacing: AppMetrics.stack))
            : AnyLayout(VStackLayout(alignment: .leading, spacing: AppMetrics.stack))

        if let previous = analysis.previousLoad {
            let sessions = analysis.sessions
            let summary = analysis.summary(insight)
            if sessions.count >= 2 {
                layout {
                    VStack(alignment: .leading, spacing: 6) {
                        Text("Last set · \(previous)")
                            .font(.footnote)
                            .monospacedDigit()
                            .foregroundStyle(.secondary)
                            .accessibilityIdentifier("lastSetLine")
                        if let summary {
                            Text(summary)
                                .font(.subheadline.weight(.medium))
                                .fixedSize(horizontal: false, vertical: true)
                                .id(summary)
                                .transition(.opacity)
                                .accessibilityIdentifier("analysisTrend")
                        }
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .animation(reduceMotion ? nil : .easeInOut(duration: 0.24), value: insight?.text)

                    SessionOutlineChart(sessions: sessions, unitLabel: analysis.unit.label)
                        .frame(width: horizontal ? 116 : nil, alignment: .leading)
                        .frame(maxWidth: horizontal ? 116 : .infinity, alignment: .leading)
                }
            } else {
                VStack(alignment: .leading, spacing: 6) {
                    Text("Last set · \(previous)")
                        .font(.footnote)
                        .monospacedDigit()
                        .foregroundStyle(.secondary)
                        .accessibilityIdentifier("lastSetLine")
                    Text("Two 1RM estimates are needed for a trend.")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                        .fixedSize(horizontal: false, vertical: true)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            }
        } else {
            layout {
                VStack(alignment: .leading, spacing: 3) {
                    Text("First set for this exercise")
                        .font(.subheadline.weight(.medium))
                    Text("Your trend will appear after your next set.")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                        .fixedSize(horizontal: false, vertical: true)
                }
                .frame(maxWidth: .infinity, alignment: .leading)

                firstSetPreview
                    .frame(width: horizontal ? 116 : nil, alignment: .leading)
                    .frame(maxWidth: horizontal ? 116 : .infinity, alignment: .leading)
                    .accessibilityHidden(true)
            }
            .accessibilityElement(children: .combine)
            .accessibilityIdentifier("firstSetBaseline")
        }
    }

    private var firstSetPreview: some View {
        VStack(alignment: .leading, spacing: 2) {
            Text("1RM · 1 session")
                .font(.caption)
                .foregroundStyle(.tertiary)
            Canvas { context, size in
                let midY = size.height * 0.56
                var rule = Path()
                rule.move(to: CGPoint(x: 6, y: midY))
                rule.addLine(to: CGPoint(x: size.width - 6, y: midY))
                context.stroke(
                    rule,
                    with: .color(Color.secondary.opacity(0.24)),
                    style: StrokeStyle(lineWidth: 1.25, lineCap: .round, dash: [3, 4])
                )
                let center = CGPoint(x: size.width * 0.5, y: midY)
                let halo = CGRect(x: center.x - 6, y: center.y - 6, width: 12, height: 12)
                context.fill(Path(ellipseIn: halo), with: .color(AppPalette.accent.opacity(0.18)))
                let core = CGRect(x: center.x - 3, y: center.y - 3, width: 6, height: 6)
                context.fill(Path(ellipseIn: core), with: .color(AppPalette.accent.opacity(0.65)))
            }
            .frame(height: 48)
        }
    }
}
