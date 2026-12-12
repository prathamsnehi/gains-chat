import Foundation

enum FloorTurn: String, CaseIterable, Identifiable {
    case log
    case ask

    var id: String { rawValue }

    var title: String {
        switch self {
        case .log: "Log"
        case .ask: "Ask"
        }
    }
}
