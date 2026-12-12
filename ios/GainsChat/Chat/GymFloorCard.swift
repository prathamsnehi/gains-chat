import SwiftUI
import GainsCore

struct GymFloorCard: View {
    @ObservedObject var training: TrainingStore
    var busy: Bool
    var log: (String) -> Void

    var body: some View {
        let target = workingTarget()
        let completed = completedToday(named: target.name)
        let open = FloorRow(index: completed, done: false, canLog: true)
        let load = "\(amount(target.weight)) × \(amount(target.reps))"
        VStack(alignment: .leading, spacing: 8) {
            Text(target.name)
                .font(.title2)
                .bold()
                .foregroundStyle(AppPalette.accent)
                .lineLimit(2)
            FloorTargetHero(weight: amount(target.weight), reps: amount(target.reps), unit: target.unit.label)
            if completed > 0 {
                Text("\(completed.formatted()) logged")
                    .font(.headline)
                    .foregroundStyle(.green)
            }
            FloorSetRow(number: open.number, load: load, done: false, canLog: true, busy: busy, log: logNext)
            Text("1:30 REST")
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .frame(maxWidth: .infinity)
            Text("The next sets reuse \(load).")
                .font(.subheadline)
                .foregroundStyle(.secondary)
        }
        .padding(12)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(AppPalette.surface, in: RoundedRectangle(cornerRadius: AppMetrics.cardRadius))
        .accessibilityIdentifier("gymFloor")
    }

    private func logNext() {
        guard !busy else { return }
        let target = workingTarget()
        log("\(target.name) \(amount(target.weight)) \(target.unit.label) x \(amount(target.reps))")
    }

    private func workingTarget() -> (name: String, weight: Double, reps: Double, unit: WeightUnit) {
        if let last = training.lifts.max(by: { $0.performedAt < $1.performedAt }) {
            let converted = last.converted(to: training.unit)
            return (last.exerciseName, converted.weight, last.reps, training.unit)
        }
        return ("Barbell Bench Press", OneRepMax.convert(185, from: .lb, to: training.unit), 5, training.unit)
    }

    private func completedToday(named name: String) -> Int {
        let calendar = Calendar.current
        return training.lifts.filter {
            $0.exerciseName.caseInsensitiveCompare(name) == .orderedSame && calendar.isDateInToday($0.performedAt)
        }.count
    }

    private func amount(_ value: Double) -> String {
        value.formatted(.number.precision(.fractionLength(0...1)))
    }
}
