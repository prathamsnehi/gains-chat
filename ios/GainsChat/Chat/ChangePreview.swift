import SwiftUI
import GainsCore

struct ChangePreview: View {
    let action: WorkoutChange
    @ObservedObject var training: TrainingStore
    let active: Bool
    var removalPrompt: String? = nil
    let decide: (Bool) -> Void

    var body: some View {
        if case .delete(let sets) = action {
            removalCard(sets)
        } else {
            standardPreview
        }
    }

    private var standardPreview: some View {
        VStack(alignment: .leading, spacing: 12) {
            ForEach(action.before) { row in
                detail(row)
            }
            if case .edit = action {
                Text("Change to").foregroundStyle(.secondary)
            }
            ForEach(action.after) { row in detail(row, includeSetNumber: false) }
            if case .bodyweight(let sample, _) = action {
                Text("Bodyweight · \(sample.weight.formatted()) \(sample.unit.label)")
            }
            if active {
                Button(action.title) { decide(true) }
                    .buttonStyle(.borderedProminent)
                Button("Cancel") { decide(false) }
                    .frame(minHeight: AppMetrics.minimumTap)
            }
        }
        .padding(AppMetrics.inset)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(AppPalette.surface, in: RoundedRectangle(cornerRadius: AppMetrics.cardRadius))
    }

    private func removalCard(_ sets: [LiftRecord]) -> some View {
        let shape = RoundedRectangle(cornerRadius: AppMetrics.cardRadius)
        return VStack(alignment: .leading, spacing: 0) {
            Label(removalPrompt ?? "\(action.title)?", systemImage: "exclamationmark.circle.fill")
                .font(.caption.weight(.semibold))
                .foregroundStyle(AppPalette.negative)
                .accessibilityAddTraits(.isHeader)
                .padding(.bottom, AppMetrics.tight)

            ForEach(sets) { set in
                if set.id != sets.first?.id {
                    Divider().padding(.vertical, AppMetrics.stack)
                }
                let load = Text("\(set.weightText(in: set.unit)) × \(set.reps.formatted())")
                    .font(.title2.weight(.semibold))
                    .monospacedDigit()
                let date = Text(setDate(set))
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                VStack(alignment: .leading, spacing: 3) {
                    Text(set.exerciseName).font(.headline)
                    ViewThatFits(in: .horizontal) {
                        HStack(alignment: .firstTextBaseline, spacing: 0) {
                            load
                            Spacer(minLength: AppMetrics.stack)
                            date
                        }
                        VStack(alignment: .leading, spacing: 3) {
                            load
                            date
                        }
                    }
                }
                .accessibilityElement(children: .combine)
            }

            if active {
                Divider().padding(.top, AppMetrics.stack)
                ViewThatFits(in: .horizontal) {
                    HStack(spacing: AppMetrics.stack) {
                        cancelRemoval
                        Spacer(minLength: 0)
                        confirmRemoval
                    }
                    VStack(alignment: .trailing, spacing: 0) {
                        cancelRemoval
                        confirmRemoval
                    }
                    .frame(maxWidth: .infinity, alignment: .trailing)
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.horizontal, AppMetrics.inset)
        .padding(.top, AppMetrics.inset)
        .padding(.bottom, active ? 4 : AppMetrics.inset)
        .background(AppPalette.surface, in: shape)
        .overlay {
            shape.strokeBorder(AppPalette.hairline, lineWidth: 0.5)
                .allowsHitTesting(false)
        }
    }

    private var cancelRemoval: some View {
        removalButton("Cancel", icon: "xmark", role: .cancel, foreground: .secondary, accept: false)
    }

    private var confirmRemoval: some View {
        removalButton(action.title, icon: "trash", role: .destructive, foreground: AppPalette.negative, accept: true)
    }

    private func removalButton(_ title: String, icon: String, role: ButtonRole, foreground: Color, accept: Bool) -> some View {
        Button(role: role) { decide(accept) } label: {
            Label(title, systemImage: icon)
                .font(.subheadline.weight(.medium))
                .foregroundStyle(foreground)
                .frame(minWidth: AppMetrics.minimumTap, minHeight: AppMetrics.minimumTap)
                .contentShape(Rectangle())
        }
        .buttonStyle(TactileButtonStyle())
    }

    private func setDate(_ row: LiftRecord, includeSetNumber: Bool = true) -> String {
        let number = includeSetNumber
            ? WorkoutDay.numbers(oldestFirst: training.history(row.exerciseID).reversed(), date: \.performedAt)[row.id]
            : nil
        return WorkoutDay.label(row.performedAt, number: number, year: true)
    }

    private func detail(_ row: LiftRecord, includeSetNumber: Bool = true) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(row.exerciseName).font(.headline)
            Text(setDate(row, includeSetNumber: includeSetNumber))
                .foregroundStyle(.secondary)
            Text("\(row.weightText(in: row.unit)) × \(row.reps.formatted())")
        }
        .accessibilityElement(children: .combine)
    }
}
