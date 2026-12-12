import Foundation
import GainsCore

struct MockSet: Identifiable, Equatable {
    var id: UUID
    var weight: Double
    var reps: Int
    var loggedAt: Date

    var estimatedMax: Double {
        OneRepMax.estimate(weight: weight, reps: Double(reps))
    }

    func loadText(unitLabel: String) -> String {
        let amount = weight.formatted(.number.precision(.fractionLength(0...1)))
        return "\(amount) \(unitLabel) × \(reps)"
    }
}
