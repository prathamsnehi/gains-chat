import Foundation

struct SetAnalysis: Equatable {
    struct Session: Identifiable, Equatable {
        var id: String
        var date: Date
        var estimatedMax: Double
    }

    var trend: String
    var recommendation: String
    /// The set logged before this one. Nil on the first session for the exercise.
    var previousLoad: String?
    var sessions: [Session]
    var unitLabel: String
}
