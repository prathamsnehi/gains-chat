import Foundation

struct FloorSnapshot: Equatable {
    var points: [FloorPlotPoint]
    var delta: Double
    var baseline: Double
    var comparedWith: String
    var isSample: Bool

    func sentence(unitLabel: String) -> String {
        guard points.count > 1, !comparedWith.isEmpty else { return "One top set in this range." }
        let amount = abs(delta).formatted(.number.precision(.fractionLength(0...1)))
        let percent: String
        if baseline > 0.5 {
            let share = abs(delta / baseline * 100).formatted(.number.precision(.fractionLength(0)))
            percent = " (\(share)%)"
        } else {
            percent = ""
        }
        if delta > 0.05 { return "Up \(amount) \(unitLabel)\(percent) from \(comparedWith)." }
        if delta < -0.05 { return "Down \(amount) \(unitLabel)\(percent) from \(comparedWith)." }
        return "Same as \(comparedWith)."
    }
}
