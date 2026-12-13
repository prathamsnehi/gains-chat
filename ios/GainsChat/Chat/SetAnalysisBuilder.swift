import Foundation
import GainsCore

enum SetAnalysisBuilder {
    /// Sessions drawn on the outline, including the set just logged.
    private static let sessionCount = 5
    private static let usualBand = 0.04

    static func make(
        set: LiftRecord,
        history: [LiftRecord],
        unit: WeightUnit,
        formula: MaxFormula
    ) -> SetAnalysis {
        let earlier = earlierSets(before: set, history: history)
        let plotted = Array(earlier.suffix(sessionCount - 1)) + [set]
        let sessions = plotted.compactMap { record -> SetAnalysis.Session? in
            guard let estimatedMax = record.estimate(unit: unit, formula: formula) else { return nil }
            return SetAnalysis.Session(id: record.id, date: record.performedAt, estimatedMax: estimatedMax)
        }
        let previous = earlier.last
        return SetAnalysis(
            trend: trendSentence(estimates: sessions.map(\.estimatedMax)),
            recommendation: recommendation(set: set, previous: previous, unit: unit, formula: formula),
            previousLoad: previous.map { "\($0.weightText(in: unit)) × \($0.reps.formatted())" },
            sessions: sessions,
            unitLabel: unit.label
        )
    }

    /// Raise only after a set clears the previous session by more than the usual band.
    private static func recommendation(
        set: LiftRecord,
        previous: LiftRecord?,
        unit: WeightUnit,
        formula: MaxFormula
    ) -> String {
        guard let previous,
              let current = set.estimate(unit: unit, formula: formula),
              let usual = previous.estimate(unit: unit, formula: formula),
              usual > 0 else {
            return previous == nil
                ? "Log another session before changing the weight."
                : "Keep the same weight next session."
        }
        guard current / usual >= 1 + usualBand else {
            return "Keep the same weight next session."
        }
        let step = unit == .kg ? 2.5 : 5.0
        let amount = step.formatted(.number.precision(.fractionLength(0...1)))
        return "Raise the weight by \(amount) \(unit.label) next session."
    }

    private static func trendSentence(estimates: [Double]) -> String {
        guard estimates.count >= 2, let start = estimates.first, start > 0 else {
            return "No earlier session to compare yet."
        }
        let change = estimates[estimates.count - 1] - start
        let sessions = estimates.count
        if change > start * 0.01 {
            return "Your last \(sessions) sessions are still climbing."
        }
        if change < -start * 0.01 {
            return "Your last \(sessions) sessions are easing off."
        }
        return "Your last \(sessions) sessions are holding level."
    }

    private static func earlierSets(before set: LiftRecord, history: [LiftRecord]) -> [LiftRecord] {
        history
            .filter { candidate in
                candidate.id != set.id
                    && candidate.exerciseID == set.exerciseID
                    && candidate.performedAt < set.performedAt
            }
            .sorted { $0.performedAt < $1.performedAt }
    }
}
