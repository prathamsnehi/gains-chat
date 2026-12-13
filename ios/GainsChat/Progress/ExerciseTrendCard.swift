import SwiftUI
import GainsCore

struct ExerciseTrendCard: View {
    let trend: ExerciseTrend
    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        VStack(alignment: .leading, spacing: AppMetrics.stack) {
            HStack {
                Text(trend.exercise.name)
                    .font(.headline)
                    .fixedSize(horizontal: false, vertical: true)
                Spacer(minLength: 8)
                Image(systemName: "chevron.right")
                    .font(.caption.bold())
                    .foregroundStyle(.tertiary)
                    .accessibilityHidden(true)
            }
            if let latest = trend.points.last {
                let layout = typeSize >= .xxLarge
                    ? AnyLayout(VStackLayout(alignment: .leading, spacing: AppMetrics.stack))
                    : AnyLayout(HStackLayout(spacing: 24))
                layout {
                    VStack(alignment: .leading, spacing: 4) {
                        Text("\(amount(latest.estimatedOneRepMax)) \(latest.unit.label)")
                            .font(.title2.weight(.semibold))
                            .accessibilityLabel("Estimated 1RM \(amount(latest.estimatedOneRepMax)) \(latest.unit.label)")
                        if let difference = trend.difference {
                            change(difference, unit: latest.unit.label)
                        } else {
                            Text("Log another top set to see your trend.")
                                .foregroundStyle(.secondary)
                                .fixedSize(horizontal: false, vertical: true)
                        }
                    }
                    .font(.subheadline)
                    .monospacedDigit()
                    .layoutPriority(1)
                    if trend.points.count >= 2 {
                        TrendSparkline(points: trend.points)
                            .accessibilityHidden(true)
                    }
                }
            } else {
                Text("No estimates for recent sessions")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }
        }
        .padding(AppMetrics.inset)
        .background(AppPalette.surface, in: RoundedRectangle(cornerRadius: AppMetrics.cardRadius))
        .contentShape(Rectangle())
        .accessibilityElement(children: .combine)
    }

    private func amount(_ value: Double) -> String {
        value.formatted(.number.precision(.fractionLength(0...1)))
    }

    private func change(_ difference: Double, unit: String) -> some View {
        let up = difference > 0.05
        let down = difference < -0.05
        let sign = up ? "+" : down ? "−" : ""
        let value = up || down ? amount(abs(difference)) : "0"
        let direction = up ? "arrow.up.right" : down ? "arrow.down.right" : "arrow.right"
        return Label("\(sign)\(value) \(unit)", systemImage: direction)
            .fontWeight(.medium)
            .foregroundStyle(up ? AppPalette.accent : down ? Color(uiColor: .systemRed) : Color.secondary)
            .accessibilityLabel(up ? "Up \(value) \(unit)" : down ? "Down \(value) \(unit)" : "Unchanged")
    }
}
