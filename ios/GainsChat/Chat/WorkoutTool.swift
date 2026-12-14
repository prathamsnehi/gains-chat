import Foundation
import GainsCore

enum WorkoutTool: String, CaseIterable {
    case find = "find_exercises", create = "create_exercise", log = "log_set", update = "update_set"
    case delete = "delete_set", group = "delete_sets", bodyweight = "set_bodyweight", undo = "undo_last_change"
    case history = "get_exercise_history", progress = "get_exercise_progress", recent = "get_recent_sets"

    enum Mode: String {
        case full, read, afterCreate

        var tools: [WorkoutTool] {
            let lookup: [WorkoutTool] = [.find, .history, .progress, .recent]
            switch self {
            case .full: return WorkoutTool.allCases
            case .read: return lookup
            case .afterCreate: return lookup + [.log]
            }
        }
    }

    var activity: String {
        switch self {
        case .find: "Looking up exercises…"
        case .history, .recent: "Checking exercise history…"
        case .progress: "Checking exercise progress…"
        case .create: "Preparing an exercise form…"
        case .log: "Preparing your top set…"
        case .update: "Preparing your correction…"
        case .delete, .group: "Checking the selected sets…"
        case .bodyweight: "Preparing your bodyweight entry…"
        case .undo: "Checking your latest change…"
        }
    }

    struct Arguments: Decodable {
        let query, name, exerciseId, setId, performedAt, presentation, range: String?
        let setIds: [String]?
        let factorsBodyweight: Bool?
        let weight, reps: Double?
        let unit: WeightUnit?
        let offset: Int?

        static func parse(_ json: String) throws -> Self {
            let decoder = JSONDecoder()
            decoder.keyDecodingStrategy = .convertFromSnakeCase
            return try decoder.decode(Self.self, from: Data(json.utf8))
        }
    }

    struct Result {
        let status: String
        let detail: String
        var stop = false

        init(_ status: String, _ detail: String, stop: Bool = false) {
            self.status = status
            self.detail = detail
            self.stop = stop
        }

        var output: String {
            let data = try? JSONEncoder().encode(["status": status, "detail": detail])
            return data.map { String(decoding: $0, as: UTF8.self) } ?? "{}"
        }
    }
}
