import Foundation
import GainsCore

enum FloorSeries {
    static func snapshot(
        history: [LiftRecord],
        range: ChartRange,
        metric: FloorMetric,
        unit: WeightUnit,
        formula: MaxFormula,
        now: Date = .now
    ) -> FloorSnapshot? {
        let calendar = Calendar.current
        let inRange = history.filter { range.contains($0.performedAt, now: now, calendar: calendar) }
        guard !inRange.isEmpty else { return nil }
        let days = Set(inRange.map { calendar.startOfDay(for: $0.performedAt) })
        let sample = days.count < 2
        let visible: [FloorPlotPoint]
        let source: [FloorPlotPoint]
        if sample {
            guard let anchor = inRange.max(by: { $0.performedAt < $1.performedAt }) else { return nil }
            let converted = anchor.converted(to: unit)
            let generated = samplePoints(
                weight: converted.weight,
                reps: anchor.reps,
                metric: metric,
                unit: unit,
                formula: formula,
                now: now,
                calendar: calendar
            )
            visible = generated.filter { range.contains($0.date, now: now, calendar: calendar) }
            source = generated
        } else {
            visible = dayPoints(from: inRange, metric: metric, unit: unit, formula: formula, calendar: calendar)
            let earlier = history.filter { !range.contains($0.performedAt, now: now, calendar: calendar) }
            source = dayPoints(from: earlier, metric: metric, unit: unit, formula: formula, calendar: calendar)
        }
        let ordered = visible.sorted { $0.date < $1.date }
        guard let latest = ordered.last else { return nil }
        let change = change(latest: latest.value, visible: ordered, source: source, range: range, now: now, calendar: calendar)
        return FloorSnapshot(
            points: ordered,
            delta: change.delta,
            baseline: change.baseline,
            comparedWith: change.comparedWith,
            isSample: sample
        )
    }

    private static func dayPoints(
        from lifts: [LiftRecord],
        metric: FloorMetric,
        unit: WeightUnit,
        formula: MaxFormula,
        calendar: Calendar
    ) -> [FloorPlotPoint] {
        let groups = Dictionary(grouping: lifts) { calendar.startOfDay(for: $0.performedAt) }
        return groups.keys.sorted().compactMap { day in
            guard let sets = groups[day], let best = winner(in: sets, metric: metric, unit: unit, formula: formula) else {
                return nil
            }
            return point(from: best, metric: metric, unit: unit, formula: formula)
        }
    }

    private static func winner(
        in sets: [LiftRecord],
        metric: FloorMetric,
        unit: WeightUnit,
        formula: MaxFormula
    ) -> LiftRecord? {
        sets.max { lhs, rhs in
            score(lhs, metric: metric, unit: unit, formula: formula) < score(rhs, metric: metric, unit: unit, formula: formula)
        }
    }

    private static func score(_ set: LiftRecord, metric: FloorMetric, unit: WeightUnit, formula: MaxFormula) -> Double {
        let converted = set.converted(to: unit)
        switch metric {
        case .heaviest:
            return converted.weight
        case .oneRepMax:
            return set.estimate(unit: unit, formula: formula) ?? converted.weight
        case .bestSet:
            return converted.weight * converted.reps
        }
    }

    private static func point(from set: LiftRecord, metric: FloorMetric, unit: WeightUnit, formula: MaxFormula) -> FloorPlotPoint {
        let converted = set.converted(to: unit)
        let plotted = plottedValue(weight: converted.weight, reps: converted.reps, metric: metric, formula: formula)
        let labels = labels(weight: converted.weight, reps: converted.reps, plotted: plotted, metric: metric)
        return FloorPlotPoint(id: set.id, date: set.performedAt, value: plotted, mark: labels.mark, headline: labels.headline)
    }

    private static func samplePoints(
        weight: Double,
        reps: Double,
        metric: FloorMetric,
        unit: WeightUnit,
        formula: MaxFormula,
        now: Date,
        calendar: Calendar
    ) -> [FloorPlotPoint] {
        let offsets = [56, 49, 42, 35, 28, 21, 14, 7, 0]
        let factors = [0.78, 0.84, 0.80, 0.88, 0.86, 0.92, 0.90, 0.96, 1.0]
        var points: [FloorPlotPoint] = []
        for (offset, factor) in zip(offsets, factors) {
            guard let date = calendar.date(byAdding: .day, value: -offset, to: now) else { continue }
            let sampleWeight = offset == 0 ? weight : gymWeight(weight * factor, unit: unit)
            let plotted = plottedValue(weight: sampleWeight, reps: reps, metric: metric, formula: formula)
            let labels = labels(weight: sampleWeight, reps: reps, plotted: plotted, metric: metric)
            points.append(FloorPlotPoint(
                id: "sample-\(offset)",
                date: date,
                value: plotted,
                mark: labels.mark,
                headline: labels.headline
            ))
        }
        return points
    }

    private static func plottedValue(weight: Double, reps: Double, metric: FloorMetric, formula: MaxFormula) -> Double {
        switch metric {
        case .heaviest, .bestSet:
            return weight
        case .oneRepMax:
            return formula.estimate(load: weight, reps: reps) ?? weight
        }
    }

    private static func labels(weight: Double, reps: Double, plotted: Double, metric: FloorMetric) -> (mark: String, headline: String) {
        let bar = weight.formatted(.number.precision(.fractionLength(0...1)))
        let repetitions = reps.formatted(.number.precision(.fractionLength(0...1)))
        let value = plotted.formatted(.number.precision(.fractionLength(0...1)))
        switch metric {
        case .bestSet:
            return ("\(bar)×\(repetitions)", "\(bar) × \(repetitions)")
        case .heaviest, .oneRepMax:
            return (value, value)
        }
    }

    private static func gymWeight(_ raw: Double, unit: WeightUnit) -> Double {
        let step: Double = unit == .lb ? 5 : 2.5
        guard step > 0 else { return raw }
        return (raw / step).rounded() * step
    }

    private static func change(
        latest: Double,
        visible: [FloorPlotPoint],
        source: [FloorPlotPoint],
        range: ChartRange,
        now: Date,
        calendar: Calendar
    ) -> (delta: Double, baseline: Double, comparedWith: String) {
        if let start = range.windowStart(from: now, calendar: calendar) {
            let length = now.timeIntervalSince(start)
            let priorStart = start.addingTimeInterval(-length)
            let prior = source.filter { $0.date >= priorStart && $0.date < start }
            if let baseline = average(prior) {
                return (latest - baseline, baseline, "the previous \(range.windowName)")
            }
        }
        if let first = visible.first, visible.count > 1 {
            return (latest - first.value, first.value, "the first set in this range")
        }
        return (0, latest, "")
    }

    private static func average(_ points: [FloorPlotPoint]) -> Double? {
        guard !points.isEmpty else { return nil }
        let total = points.reduce(0) { $0 + $1.value }
        return total / Double(points.count)
    }
}
