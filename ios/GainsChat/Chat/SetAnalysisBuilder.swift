import Foundation
import GainsCore

enum SetAnalysisBuilder {
    static func make(
        set: LiftRecord,
        history: [LiftRecord],
        unit: WeightUnit,
        formula: MaxFormula
    ) -> SetAnalysis {
        let ordered = history.filter { $0.exerciseID == set.exerciseID }.sorted {
            $0.performedAt == $1.performedAt ? $0.id > $1.id : $0.performedAt > $1.performedAt
        }
        return make(set: set, newestFirst: ordered, unit: unit, formula: formula)
    }

    static func make(
        set: LiftRecord,
        newestFirst history: [LiftRecord],
        unit: WeightUnit,
        formula: MaxFormula
    ) -> SetAnalysis {
        let earlier = history.lazy.filter {
            $0.id != set.id && ($0.performedAt < set.performedAt ||
                ($0.performedAt == set.performedAt && $0.id < set.id))
        }
        var isAllTimePR = false
        if let current = set.estimate(unit: unit, formula: formula) {
            for prior in earlier {
                guard let estimate = prior.estimate(unit: unit, formula: formula) else { continue }
                isAllTimePR = current > estimate
                if !isAllTimePR { break }
            }
        }
        return SetAnalysis(
            records: Array(earlier.prefix(4).reversed()) + [set],
            unit: unit,
            formula: formula,
            isAllTimePR: isAllTimePR
        )
    }
}
