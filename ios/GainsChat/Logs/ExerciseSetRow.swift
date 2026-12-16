import SwiftUI
import GainsCore

struct SetHistoryTable: View {
    let sets: [LiftRecord]
    @ObservedObject var training: TrainingStore
    var bestSetID: String? = nil
    var edit: ((LiftRecord) -> Void)? = nil
    var remove: ((LiftRecord) -> Void)? = nil
    var onContextDelete: ((LiftRecord) -> Void)? = nil
    @Environment(\.dynamicTypeSize) private var size
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        let numbers = WorkoutDay.numbers(oldestFirst: sets.reversed(), date: \.performedAt)
        let months = Dictionary(grouping: sets) {
            Calendar.current.dateInterval(of: .month, for: $0.performedAt)?.start ?? $0.performedAt
        }
        LazyVStack(alignment: .leading, spacing: 18) {
            if sets.isEmpty {
                EmptyStateView(
                    title: "No sets yet",
                    systemImage: "dumbbell",
                    message: "Log a top set in Chat to build your history.",
                    pulse: true
                )
                .frame(maxWidth: .infinity)
            }
            ForEach(months.keys.sorted(by: >), id: \.self) { month in
                let rows = months[month] ?? []
                VStack(alignment: .leading, spacing: 8) {
                    Text(month.formatted(.dateTime.month(.wide).year()))
                        .font(.headline)
                        .padding(.horizontal, 4)
                    LazyVStack(spacing: 0) {
                        ForEach(rows) { set in
                            VStack(spacing: 0) {
                                if set.id != rows.first?.id { Divider() }
                                row(set, number: numbers[set.id])
                            }
                        }
                    }
                    .padding(.horizontal, 14)
                    .background(
                        AppPalette.surface,
                        in: RoundedRectangle(cornerRadius: AppMetrics.cardRadius, style: .continuous)
                    )
                    .overlay(
                        RoundedRectangle(cornerRadius: AppMetrics.cardRadius, style: .continuous)
                            .strokeBorder(AppPalette.hairline, lineWidth: 0.5)
                    )
                }
            }
        }
        .animation(reduceMotion ? nil : .spring(response: 0.28, dampingFraction: 0.86), value: remove != nil)
    }

    @ViewBuilder
    private func row(_ set: LiftRecord, number: Int?) -> some View {
        let dateLabel = WorkoutDay.label(set.performedAt, number: number)
        let estimate = set.estimate(unit: training.unit, formula: training.formula)
        let estimateLabel = estimate.map {
            ChartGeometry.number($0) + " " + training.unit.label
        } ?? "—"
        let load = "\(set.weightText(in: training.unit)) × \(set.reps.formatted())"
        let isBest = bestSetID != nil && set.id == bestSetID && estimate != nil
        let deleteHandler = remove ?? onContextDelete

        HStack(spacing: 10) {
            if let remove {
                Button(role: .destructive) {
                    remove(set)
                } label: {
                    Image(systemName: "minus.circle.fill")
                        .font(.title3)
                        .foregroundStyle(AppPalette.negative)
                        .frame(width: AppMetrics.minimumTap, height: AppMetrics.minimumTap)
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityLabel("Delete set on \(dateLabel)")
                .transition(reduceMotion ? .opacity : .move(edge: .leading).combined(with: .opacity))
            }

            if let edit {
                Button {
                    edit(set)
                } label: {
                    ledger(
                        dateLabel,
                        load: load,
                        estimate: estimateLabel,
                        isBest: isBest,
                        showsChevron: remove == nil
                    )
                }
                .buttonStyle(TactileButtonStyle(pressedScale: 0.99, pressedOpacity: 0.82))
                .accessibilityLabel(accessibilitySummary(date: dateLabel, load: load, estimate: estimateLabel, isBest: isBest))
            } else {
                ledger(
                    dateLabel,
                    load: load,
                    estimate: estimateLabel,
                    isBest: isBest,
                    showsChevron: false
                )
                .accessibilityElement(children: .combine)
            }
        }
        .contextMenu {
            if let edit {
                Button("Edit set", systemImage: "pencil") {
                    edit(set)
                }
            }
            if let deleteHandler {
                Button(role: .destructive) {
                    deleteHandler(set)
                } label: {
                    Label("Delete set", systemImage: "trash")
                }
            }
        }
    }

    private func accessibilitySummary(date: String, load: String, estimate: String, isBest: Bool) -> String {
        let prSuffix = isBest ? ", personal record" : ""
        return "\(date), \(load), Est. 1RM \(estimate)\(prSuffix)"
    }

    @ViewBuilder
    private func ledger(_ date: String, load: String, estimate: String, isBest: Bool, showsChevron: Bool) -> some View {
        if size.isAccessibilitySize {
            VStack(alignment: .leading, spacing: 4) {
                HStack(spacing: 6) {
                    Text(date)
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                    if isBest { prBadge }
                }
                Text(load)
                    .font(.body)
                    .monospacedDigit()
                LabeledContent("Est. 1RM", value: estimate)
                    .monospacedDigit()
            }
            .padding(.vertical, 10)
            .frame(maxWidth: .infinity, minHeight: AppMetrics.minimumTap, alignment: .leading)
            .contentShape(Rectangle())
        } else {
            HStack(alignment: .center, spacing: 10) {
                VStack(alignment: .leading, spacing: 2) {
                    HStack(spacing: 6) {
                        Text(date)
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                        if isBest { prBadge }
                    }
                    Text(load)
                        .font(.body)
                        .foregroundStyle(.primary)
                        .monospacedDigit()
                }
                Spacer(minLength: 8)
                Text(estimate)
                    .font(.body.weight(isBest ? .semibold : .regular))
                    .foregroundStyle(.primary)
                    .monospacedDigit()
                if showsChevron {
                    Image(systemName: "chevron.right")
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(.tertiary)
                        .accessibilityHidden(true)
                }
            }
            .padding(.vertical, 10)
            .frame(maxWidth: .infinity, minHeight: AppMetrics.minimumTap, alignment: .leading)
            .contentShape(Rectangle())
        }
    }

    private var prBadge: some View {
        Text("PR")
            .font(.caption2.weight(.semibold))
            .foregroundStyle(AppPalette.accent)
            .padding(.horizontal, 6)
            .padding(.vertical, 2)
            .background(AppPalette.accentTint, in: Capsule())
    }
}
