import SwiftUI
import GainsCore

struct SettingsExerciseRow: View {
    var exercise: KnownExercise
    var setCount: Int

    var body: some View {
        HStack(spacing: 10) {
            VStack(alignment: .leading, spacing: 3) {
                HStack(spacing: 6) {
                    Text(exercise.name)
                        .font(.headline)
                        .foregroundStyle(.primary)
                    if exercise.factorsBodyweight {
                        Text("BW")
                            .font(.caption2.weight(.semibold))
                            .foregroundStyle(AppPalette.accent)
                            .padding(.horizontal, 6)
                            .padding(.vertical, 2)
                            .background(AppPalette.accentTint, in: Capsule())
                            .accessibilityLabel("Factors bodyweight")
                    }
                }
                Text(subtitle)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
                    .monospacedDigit()
            }
            Spacer(minLength: 8)
            Image(systemName: "chevron.right")
                .font(.caption.weight(.semibold))
                .foregroundStyle(.tertiary)
                .accessibilityHidden(true)
        }
        .frame(maxWidth: .infinity, minHeight: AppMetrics.minimumTap, alignment: .leading)
        .padding(.vertical, 2)
        .contentShape(Rectangle())
        .accessibilityElement(children: .combine)
    }

    private var subtitle: String {
        let countText = setCount == 0 ? "No sets" : (setCount == 1 ? "1 set" : "\(setCount) sets")
        let extraAliases = exercise.aliases.filter {
            $0.caseInsensitiveCompare(exercise.name) != .orderedSame
        }
        guard !extraAliases.isEmpty else { return countText }
        let preview = extraAliases.prefix(3).joined(separator: ", ")
        return "\(countText) · \(preview)"
    }
}
