import CryptoKit
import Foundation
import GainsCore

struct SetAnalysis: Equatable {
    struct Session: Identifiable, Equatable {
        var id: String
        var estimatedMax: Double
    }

    var records: [LiftRecord]
    var unit: WeightUnit
    var formula: MaxFormula
    var isAllTimePR: Bool = false

    var previousLoad: String? {
        guard let previous = records.dropLast().last else { return nil }
        return "\(previous.weightText(in: unit)) × \(previous.reps.formatted())"
    }

    var currentMax: Double? {
        records.last?.estimate(unit: unit, formula: formula)
    }

    var delta: Double? {
        guard let currentMax,
              let previous = records.dropLast().last?.estimate(unit: unit, formula: formula) else {
            return nil
        }
        let rounded = ((currentMax - previous) * 10).rounded() / 10
        return rounded == 0 ? 0 : rounded
    }

    var sessions: [Session] {
        guard currentMax != nil else { return [] }
        return records.compactMap { record in
            guard let estimate = record.estimate(unit: unit, formula: formula) else { return nil }
            return Session(id: record.id, estimatedMax: estimate)
        }
    }

    // Invalidate the saved sentence on edits without copying lift history into the transcript.
    var inputDigest: Data {
        let values = records.map {
            "\($0.weight),\($0.unit.rawValue),\($0.reps),\($0.bodyweightSnapshot ?? 0)"
        }
        let input = [unit.rawValue, formula.rawValue] + values
        return Data(SHA256.hash(data: Data(input.joined(separator: "|").utf8)))
    }

    func summary(_ insight: ChatMessage.Insight?) -> String? {
        if let insight, insight.inputDigest == inputDigest { return insight.text }
        return comparison
    }

    var comparison: String? {
        guard let change = delta else { return nil }
        if change == 0 { return "Estimated 1RM matched your last set." }
        let amount = abs(change).formatted(.number.precision(.fractionLength(0...1)))
        return "Estimated 1RM \(change > 0 ? "up" : "down") \(amount) \(unit.label) since last set."
    }
}
