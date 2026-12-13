import SwiftUI
import GainsCore

struct LogsExerciseRow: View {
    var exercise: KnownExercise
    var latest: LiftRecord?
    var latestEstimate: Double?
    var delta: Double?
    var unit: WeightUnit
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    var body: some View {
        let layout = dynamicTypeSize.isAccessibilitySize
            ? AnyLayout(VStackLayout(alignment: .leading, spacing: AppMetrics.tight))
            : AnyLayout(HStackLayout(alignment: .center, spacing: 12))
        layout {
            VStack(alignment: .leading, spacing: 3) {
                Text(exercise.name)
                    .font(.headline)
                    .foregroundStyle(.primary)
                Text(secondaryLine)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .monospacedDigit()
            }
            .frame(maxWidth: .infinity, alignment: .leading)

            if latestEstimate != nil || delta != nil {
                VStack(alignment: dynamicTypeSize.isAccessibilitySize ? .leading : .trailing, spacing: 4) {
                    if let latestEstimate {
                        Text("\(ChartGeometry.number(latestEstimate)) \(unit.label)")
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(.primary)
                            .monospacedDigit()
                    }
                    if let delta {
                        deltaCapsule(delta)
                    }
                }
            }
        }
        .frame(maxWidth: .infinity, minHeight: AppMetrics.minimumTap, alignment: .leading)
        .padding(.vertical, AppMetrics.tight)
        .accessibilityElement(children: .combine)
    }

    private var secondaryLine: String {
        guard let latest else { return "No sets yet" }
        let when = latest.performedAt.formatted(.dateTime.month(.abbreviated).day())
        return "\(latest.weightText(in: unit)) × \(latest.reps.formatted()) · \(when)"
    }

    private func deltaCapsule(_ value: Double) -> some View {
        let up = value > 0.05
        let down = value < -0.05
        let symbol = up ? "arrow.up.right" : down ? "arrow.down.right" : "arrow.right"
        let foreground: Color = up ? AppPalette.positive : down ? AppPalette.negative : .secondary
        let fill: Color = up ? AppPalette.accentTint : down ? AppPalette.negative.opacity(0.12) : AppPalette.controlFill
        return HStack(spacing: 3) {
            Image(systemName: symbol)
                .font(.caption2.weight(.bold))
                .accessibilityHidden(true)
            Text(ChartGeometry.signedDelta(value, unit: unit.label))
                .font(.caption.weight(.semibold))
                .monospacedDigit()
        }
        .foregroundStyle(foreground)
        .padding(.horizontal, 8)
        .padding(.vertical, 3)
        .background(fill, in: Capsule())
        .accessibilityLabel(
            up ? "Up \(ChartGeometry.number(abs(value))) \(unit.label)"
               : down ? "Down \(ChartGeometry.number(abs(value))) \(unit.label)"
               : "Unchanged"
        )
    }
}
