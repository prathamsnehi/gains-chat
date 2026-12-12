import Foundation

struct CoachSuggestion: Equatable {
    enum Phase: Equatable {
        case choosing
        case confirmed
    }

    struct Option: Equatable, Identifiable {
        enum Kind: Equatable {
            case addSet(exercise: String, weight: Double, reps: Int)
            case leave
        }

        var id: String
        var title: String
        var kind: Kind
    }

    var prompt: String
    var options: [Option]
    var selectedID: String?
    var phase: Phase
    var confirmation: String?
}
