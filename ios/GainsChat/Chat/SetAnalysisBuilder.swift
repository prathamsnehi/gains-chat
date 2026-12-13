import Foundation
import GainsCore

enum SetAnalysisBuilder {
    /// Earlier top sets kept for the trend sentence. The mark itself uses only the latest one.
    private static let sessionWindow = 8

    static func make(
        set: LiftRecord,
        history: [LiftRecord],
        unit: WeightUnit,
        formula: MaxFormula
    ) -> SetAnalysis {
        let loadText = "\(set.weightText(in: unit)) × \(set.reps.formatted())"
        let estimates = sessionEstimates(before: set, history: history, unit: unit, formula: formula)
        let name = set.exerciseName.lowercased()
        let trend = trendSentence(estimates: estimates)
        guard let current = set.estimate(unit: unit, formula: formula),
              let usual = estimates.last, usual > 0 else {
            let hasHistory = !estimates.isEmpty
            return SetAnalysis(
                score: 75,
                title: "In range",
                explanation: hasHistory
                    ? "This set could not be placed against your last session for \(name)."
                    : "One set so far. Log another session of \(name) to place it against your last one.",
                position: 0.5,
                tone: .inside,
                trend: trend,
                recommendation: hasHistory
                    ? "Keep the same weight next session."
                    : "Log another session before changing the weight.",
                loadText: loadText
            )
        }

        let ratio = current / usual
        let raw = (75 + (ratio - 1) * 250).rounded()
        let score = Int(min(100, max(0, raw)))
        let position = min(1, max(0, (ratio - (1 - SetAnalysis.halfWindow)) / (SetAnalysis.halfWindow * 2)))
        let tone: SetAnalysis.Tone
        let title: String
        let placement: String
        if ratio >= 1 + SetAnalysis.usualBand {
            tone = .above
            title = "Above usual"
            placement = "above"
        } else if ratio <= 1 - SetAnalysis.usualBand {
            tone = .under
            title = "Under usual"
            placement = "under"
        } else {
            tone = .inside
            title = "In range"
            placement = "inside"
        }
        return SetAnalysis(
            score: score,
            title: title,
            explanation: explanation(placement: placement, exerciseName: name),
            position: position,
            tone: tone,
            trend: trend,
            recommendation: recommendation(tone: tone, unit: unit),
            loadText: loadText
        )
    }

    /// Raise only after a set clears the last session. Matching or missing it keeps the same weight.
    private static func recommendation(tone: SetAnalysis.Tone, unit: WeightUnit) -> String {
        switch tone {
        case .above:
            let step = unit == .kg ? 2.5 : 5.0
            let amount = step.formatted(.number.precision(.fractionLength(0...1)))
            return "Raise the weight by \(amount) \(unit.label) next session."
        case .inside, .under:
            return "Keep the same weight next session."
        }
    }

    private static func explanation(placement: String, exerciseName: String) -> String {
        switch placement {
        case "above":
            return "This set is above your last session for \(exerciseName)."
        case "under":
            return "This set is under your last session for \(exerciseName)."
        default:
            return "This set matches your last session for \(exerciseName)."
        }
    }

    private static func trendSentence(estimates: [Double]) -> String {
        guard estimates.count >= 2, let start = estimates.first, start > 0 else {
            if estimates.isEmpty { return "No earlier session to compare yet." }
            return "Compared with your last session."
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

    /// Each earlier top set is a session. The last one is the comparison, including a set logged earlier the same day.
    private static func sessionEstimates(
        before set: LiftRecord,
        history: [LiftRecord],
        unit: WeightUnit,
        formula: MaxFormula
    ) -> [Double] {
        let earlier = history
            .filter { candidate in
                candidate.id != set.id
                    && candidate.exerciseID == set.exerciseID
                    && candidate.performedAt < set.performedAt
            }
            .sorted { $0.performedAt < $1.performedAt }
        return earlier.suffix(sessionWindow).compactMap { $0.estimate(unit: unit, formula: formula) }
    }
}
