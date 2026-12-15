import SwiftUI
import GainsCore

struct ExerciseTrendCard: View {
    let trend: ExerciseTrend
    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        let cardShape = RoundedRectangle(cornerRadius: AppMetrics.cardRadius, style: .continuous)

        VStack(alignment: .leading, spacing: AppMetrics.stack) {
            HStack(alignment: .firstTextBaseline, spacing: 6) {
                Text(trend.exercise.name)
                    .font(.headline)
                    .fixedSize(horizontal: false, vertical: true)
                Spacer(minLength: 8)
                Text(lastPerformedLabel)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .accessibilityLabel("Last performed \(lastPerformedLabel)")
                Image(systemName: "chevron.right")
                    .font(.caption.bold())
                    .foregroundStyle(.tertiary)
                    .accessibilityHidden(true)
            }

            if let latest = trend.points.last {
                let layout = typeSize >= .xxLarge
                    ? AnyLayout(VStackLayout(alignment: .leading, spacing: AppMetrics.stack))
                    : AnyLayout(HStackLayout(alignment: .center, spacing: 20))
                layout {
                    VStack(alignment: .leading, spacing: 6) {
                        HStack(alignment: .firstTextBaseline, spacing: 4) {
                            Text(ChartGeometry.number(latest.estimatedOneRepMax))
                                .font(.title2.weight(.semibold))
                            Text(latest.unit.label)
                                .font(.subheadline.weight(.medium))
                                .foregroundStyle(.secondary)
                        }
                        .monospacedDigit()
                        .accessibilityElement(children: .ignore)
                        .accessibilityLabel(
                            "Estimated 1RM \(ChartGeometry.number(latest.estimatedOneRepMax)) \(latest.unit.label)"
                        )

                        if let difference = trend.difference {
                            changeBadge(difference, unit: latest.unit.label)
                        } else {
                            Text("Baseline")
                                .font(.caption.weight(.medium))
                                .foregroundStyle(.secondary)
                                .padding(.horizontal, 8)
                                .padding(.vertical, 4)
                                .background(AppPalette.controlFill, in: Capsule())
                        }
                    }
                    .layoutPriority(1)

                    if trend.points.count >= 2 {
                        TrendSparkline(points: trend.points)
                            .accessibilityHidden(true)
                    } else {
                        baselineSparkline
                    }
                }
            } else {
                Text("No estimates for recent sessions")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }
        }
        .padding(AppMetrics.inset)
        .background(AppPalette.surface, in: cardShape)
        .overlay(cardShape.strokeBorder(AppPalette.hairline, lineWidth: 0.5))
        .contentShape(cardShape)
        .accessibilityElement(children: .combine)
    }

    private var lastPerformedLabel: String {
        let calendar = Calendar.current
        if calendar.isDateInToday(trend.lastPerformed) { return "Today" }
        if calendar.isDateInYesterday(trend.lastPerformed) { return "Yesterday" }
        let startOfPerformed = calendar.startOfDay(for: trend.lastPerformed)
        let startOfToday = calendar.startOfDay(for: .now)
        if let days = calendar.dateComponents([.day], from: startOfPerformed, to: startOfToday).day,
           (2...6).contains(days) {
            return "\(days)d ago"
        }
        let includeYear = !calendar.isDate(trend.lastPerformed, equalTo: .now, toGranularity: .year)
        return WorkoutDay.label(trend.lastPerformed, number: nil, year: includeYear)
    }

    private func changeBadge(_ difference: Double, unit: String) -> some View {
        let rounded = (difference * 10).rounded() / 10
        let up = rounded > 0
        let down = rounded < 0
        let icon = up ? "arrow.up.right" : down ? "arrow.down.right" : "minus"
        let foreground = up ? AppPalette.positive : down ? AppPalette.negative : Color.secondary
        let background = up ? AppPalette.accentTint : down ? AppPalette.negative.opacity(0.12) : AppPalette.controlFill
        let amount = ChartGeometry.number(abs(rounded))

        return HStack(spacing: 3) {
            Image(systemName: icon)
                .font(.caption2.weight(.bold))
            Text(ChartGeometry.signedDelta(difference, unit: unit))
                .font(.caption.weight(.semibold))
                .monospacedDigit()
        }
        .foregroundStyle(foreground)
        .padding(.horizontal, 8)
        .padding(.vertical, 4)
        .background(background, in: Capsule())
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(up ? "Up \(amount) \(unit)" : down ? "Down \(amount) \(unit)" : "Unchanged")
    }

    private var baselineSparkline: some View {
        GeometryReader { geometry in
            let midY = geometry.size.height / 2
            let startX: CGFloat = 6
            let endX = max(startX, geometry.size.width - 6)
            ZStack {
                Path { path in
                    path.move(to: CGPoint(x: startX, y: midY))
                    path.addLine(to: CGPoint(x: endX, y: midY))
                }
                .stroke(
                    Color.secondary.opacity(0.28),
                    style: StrokeStyle(lineWidth: 1.5, lineCap: .round, dash: [4, 4])
                )
                ZStack {
                    Circle()
                        .fill(AppPalette.surface)
                        .frame(width: 10, height: 10)
                    Circle()
                        .fill(AppPalette.accent)
                        .frame(width: 6, height: 6)
                }
                .position(x: endX, y: midY)
            }
        }
        .frame(maxWidth: .infinity)
        .frame(height: 54)
        .accessibilityHidden(true)
    }
}
