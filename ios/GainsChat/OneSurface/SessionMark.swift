import Foundation

enum SessionMark {
    private static let halfWindow = 0.15
    private static let usualBand = 0.04

    static var bandStart: Double {
        ((1 - usualBand) - (1 - halfWindow)) / (halfWindow * 2)
    }

    static var bandEnd: Double {
        ((1 + usualBand) - (1 - halfWindow)) / (halfWindow * 2)
    }

    static func make(last: MockSet, history: [TrendSample], exerciseName: String) -> ProgressMark {
        let name = exerciseName.lowercased()
        let baselines = history.map(\.estimatedMax)
        guard let usual = median(baselines), usual > 0 else {
            return ProgressMark(
                score: 75,
                title: "In range",
                sentence: "One set so far. Log another week of \(name) to place it against your usual range.",
                symbolName: "equal",
                position: 0.5,
                tone: .inside
            )
        }

        let ratio = last.estimatedMax / usual
        let raw = (75 + (ratio - 1) * 250).rounded()
        let score = Int(min(100, max(0, raw)))
        let position = min(1, max(0, (ratio - (1 - halfWindow)) / (halfWindow * 2)))
        let tone: ProgressMark.Tone
        let title: String
        let symbolName: String
        let placement: String
        if ratio >= 1 + usualBand {
            tone = .above
            title = "Above usual"
            symbolName = "arrow.up"
            placement = "above"
        } else if ratio <= 1 - usualBand {
            tone = .under
            title = "Under usual"
            symbolName = "arrow.down"
            placement = "under"
        } else {
            tone = .inside
            title = "In range"
            symbolName = "equal"
            placement = "inside"
        }
        return ProgressMark(
            score: score,
            title: title,
            sentence: "This set sits \(placement) your usual range for \(name).",
            symbolName: symbolName,
            position: position,
            tone: tone
        )
    }

    private static func median(_ values: [Double]) -> Double? {
        guard !values.isEmpty else { return nil }
        let sorted = values.sorted()
        let middle = sorted.count / 2
        if sorted.count.isMultiple(of: 2) {
            return (sorted[middle - 1] + sorted[middle]) / 2
        }
        return sorted[middle]
    }
}
