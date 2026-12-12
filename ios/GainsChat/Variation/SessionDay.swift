import Foundation

struct SessionDay: Equatable, Identifiable {
    var start: Date
    var title: String
    var sessions: [WorkoutSession]

    var id: Date { start }
}
