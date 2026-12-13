import Foundation

struct SetAnalysis: Equatable {
    enum Tone: Equatable {
        case above
        case inside
        case under
    }

    /// How far a set can sit from the usual estimated max before the label changes.
    static let usualBand = 0.04
    /// Half-width of the range bar, as a fraction of the usual estimated max.
    static let halfWindow = 0.15

    static var bandStart: Double {
        ((1 - usualBand) - (1 - halfWindow)) / (halfWindow * 2)
    }

    static var bandEnd: Double {
        ((1 + usualBand) - (1 - halfWindow)) / (halfWindow * 2)
    }

    var score: Int
    var title: String
    var explanation: String
    var position: Double
    var tone: Tone
    var trend: String
    var recommendation: String
    var loadText: String

    var symbolName: String {
        switch tone {
        case .above: "arrow.up"
        case .inside: "equal"
        case .under: "arrow.down"
        }
    }
}
