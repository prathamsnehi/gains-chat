import Foundation
import GainsCore

/// Keep references separate from the historical facts of a transaction.
@MainActor
struct ChatContext {
    let input: [ChatClient.Item]
    let references: [String: LiftRecord]

    init(messages: [ChatMessage], localOnly: Set<String>, training: TrainingStore) {
        let eligible = messages.filter { !localOnly.contains($0.id) }
        let start = eligible.indices.filter { eligible[$0].role == .user }.suffix(6).first ?? 0
        var items: [ChatClient.Item] = []
        var references: [String: LiftRecord] = [:]
        var budget = 65_000
        let current = Dictionary(training.lifts.map { ($0.id, $0) }, uniquingKeysWith: { a, _ in a })
        func describe(_ row: LiftRecord) -> String {
            "\(row.id) exercise_id \(row.exerciseID) \(row.exerciseName) \(WorkoutDay.string(row.performedAt)) \(row.weightText(in: row.unit)) × \(row.reps)"
        }
        func remember(_ id: String) -> String {
            guard let row = current[id] else { return "\(id) absent" }
            references[id] = row
            return describe(row)
        }
        // A bounded summary of actions still referenced by the recent conversation.
        let older = eligible.prefix(start).filter { $0.action != nil || $0.operationTurn != nil }.suffix(6)
        for message in Array(older) + eligible.dropFirst(start) {
            var text = message.text
            if let action = message.action {
                let ids = Set((action.before + action.after).map(\.id))
                var info = ["action": action.title, "status": message.status?.rawValue ?? "unknown",
                            "before": action.before.map(describe).joined(separator: ", "),
                            "after": action.after.map(describe).joined(separator: ", "),
                            "current": ids.sorted().map(remember).joined(separator: ", ")]
                if let turn = message.operationTurn, let source = eligible.last(where: { $0.id == turn }) {
                    info["request"] = String(source.text.prefix(500))
                }
                if case .exercise(let exercise) = action { info["exercise_id"] = exercise.id }
                if case .bodyweight(let sample, let prior) = action {
                    info["before"] = prior.map { "\($0.weight) \($0.unit.label)" }
                    info["after"] = "\(sample.weight) \(sample.unit.label)"
                }
                if let data = try? JSONEncoder().encode(info) {
                    text += " Local action " + String(decoding: data, as: UTF8.self)
                }
            } else {
                switch message.attachment {
                case .record(let id, let before):
                    text += " \(before == nil ? "Logged" : "Edited") set. Current: \(remember(id))"
                case .deleted(let row): text += " Removed \(describe(row)). Current: \(remember(row.id))"
                case .history(let exercise, let ids):
                    let included = Set(ids)
                    let rows = training.history(exercise).filter { included.contains($0.id) }
                    text += " Exercise \(exercise) history in display order (\(rows.count) total): "
                    text += rows.prefix(100).map { remember($0.id) }.joined(separator: "\n")
                case .progress(let id, let range): text += " Progress exercise_id \(id) range \(range)"
                case .choices(let choices): text += " Choices: \(choices.joined(separator: ", "))"
                case .exercise(let id): text += " Exercise ID \(id)"
                case .retry, .form: continue
                default: break
                }
            }
            guard !text.isEmpty else { continue }
            items.append(["role": message.role.rawValue, "content": text])
            budget -= text.utf8.count
            while budget < 0, items.count > 1 {
                budget += (items.removeFirst()["content"] as? String ?? "").utf8.count
            }
        }
        input = items
        self.references = references
    }
}
