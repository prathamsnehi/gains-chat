import Foundation

struct FloorRow: Identifiable, Equatable {
    var index: Int
    var done: Bool
    var canLog: Bool

    var id: String { "\(index)" }
    var number: Int { index + 1 }
}
