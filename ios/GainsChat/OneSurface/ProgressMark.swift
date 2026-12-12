import Foundation

struct ProgressMark: Equatable {
    enum Tone: Equatable {
        case above, inside, under
    }

    var score: Int
    var title: String
    var sentence: String
    var symbolName: String
    var position: Double
    var tone: Tone
}
