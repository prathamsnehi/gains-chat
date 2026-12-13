import Foundation
import GainsCore

struct ExerciseTrend: Identifiable {
    static let sessionLimit = 5

    let exercise: KnownExercise
    let lastPerformed: Date
    let points: [ChartPoint]

    var id: String { exercise.id }

    var difference: Double? {
        guard points.count > 1, let first = points.first, let last = points.last else { return nil }
        return last.estimatedOneRepMax - first.estimatedOneRepMax
    }
}
