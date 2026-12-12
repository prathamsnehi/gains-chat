import Foundation

struct WorkoutSession: Equatable, Identifiable {
    var id: String
    var title: String
    var tag: String
    var startedAt: Date
    var durationMinutes: Int
    var isOpen: Bool
    var sets: [SessionSet]

    var exerciseNames: [String] {
        var names: [String] = []
        for set in sets where !names.contains(set.exercise) {
            names.append(set.exercise)
        }
        return names
    }

    func sets(for exercise: String) -> [SessionSet] {
        sets.filter { $0.exercise == exercise }
    }
}
