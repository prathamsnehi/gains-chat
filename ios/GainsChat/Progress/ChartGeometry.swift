import Foundation
import GainsCore

enum ChartGeometry {
    static func paddedDomain(for values: [Double]) -> ClosedRange<Double> {
        guard let low = values.min(), let high = values.max() else { return 0...1 }
        let span = high - low
        let padding: Double
        if span < 0.001 {
            padding = max(1, abs(high) * 0.05)
        } else {
            padding = max(abs(high) * 0.025, span * 0.22)
        }
        return (low - padding)...(high + padding)
    }

    static func number(_ value: Double) -> String {
        value.formatted(.number.precision(.fractionLength(0...1)))
    }

    static func signedDelta(_ value: Double, unit: String) -> String {
        let rounded = (value * 10).rounded() / 10
        let amount = abs(rounded).formatted(.number.precision(.fractionLength(0...1)))
        if rounded > 0 { return "+\(amount) \(unit)" }
        if rounded < 0 { return "−\(amount) \(unit)" }
        return "0 \(unit)"
    }
}
