import Foundation
import GainsCore

/// Stored on the local chat line before touching the separately synced workout store.
enum WorkoutChange: Codable, Equatable {
    case log(LiftRecord, exercise: KnownExercise, previous: KnownExercise?)
    case edit(before: LiftRecord, after: LiftRecord)
    case delete([LiftRecord])
    case bodyweight(BodyweightSample, previous: BodyweightSample?)
    case exercise(KnownExercise)

    func removesRecords(undo: Bool = false) -> Bool {
        switch self {
        case .delete: !undo
        case .log, .bodyweight: undo
        case .edit, .exercise: false
        }
    }

    var before: [LiftRecord] {
        switch self {
        case .edit(let old, _): [old]
        case .delete(let sets): sets
        default: []
        }
    }

    var after: [LiftRecord] {
        switch self {
        case .log(let set, _, _), .edit(_, let set): [set]
        default: []
        }
    }

    var title: String {
        switch self {
        case .log: "Log set"
        case .edit: "Update set"
        case .delete(let rows): rows.count == 1 ? "Remove set" : "Remove \(rows.count) sets"
        case .bodyweight: "Save bodyweight"
        case .exercise: "Add exercise"
        }
    }

    var receipt: (String, ChatMessage.Attachment) {
        switch self {
        case .log(let row, _, _): ("", .record(row.id, before: nil))
        case .edit(let old, let row): ("", .record(row.id, before: old))
        case .delete(let rows): (rows.count == 1 ? "Top set removed." : "\(rows.count) top sets removed.", .receipt)
        case .bodyweight(let sample, _): ("Bodyweight saved at \(sample.weight.formatted()) \(sample.unit.label).", .receipt)
        case .exercise(let exercise): (exercise.name, .exercise(exercise.id))
        }
    }

    /// Resolve a process interruption between the workout and chat saves without replaying it.
    @MainActor func matches(_ store: TrainingStore, applied: Bool) -> Bool {
        switch self {
        case .exercise(let exercise):
            let existing = store.exercises.first { $0.id == exercise.id }
            return existing == (applied ? exercise : nil)
        case .bodyweight(let sample, let previous):
            return store.bodyweightSamples.last == (applied ? sample : previous)
        default:
            let expected = applied ? after : before
            let ids = Set((before + after).map(\.id))
            let current = store.lifts.filter { ids.contains($0.id) }
            return current.count == expected.count && expected.allSatisfy(current.contains)
        }
    }
}
