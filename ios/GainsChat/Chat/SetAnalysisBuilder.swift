import Foundation
import GainsCore

enum SetAnalysisBuilder {
    static func make(
        set: LiftRecord,
        history: [LiftRecord],
        unit: WeightUnit,
        formula: MaxFormula
    ) -> SetAnalysis {
        let earlier = history.filter {
            $0.exerciseID == set.exerciseID && $0.id != set.id &&
                ($0.performedAt < set.performedAt || ($0.performedAt == set.performedAt && $0.id < set.id))
        }.sorted {
            $0.performedAt == $1.performedAt ? $0.id < $1.id : $0.performedAt < $1.performedAt
        }
        return SetAnalysis(records: Array(earlier.suffix(4)) + [set], unit: unit, formula: formula)
    }
}
