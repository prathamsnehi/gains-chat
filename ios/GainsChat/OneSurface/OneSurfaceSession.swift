import Combine
import Foundation
import GainsCore

@MainActor
final class OneSurfaceSession: ObservableObject {
    let exerciseName = "Bench Press"
    let history: [TrendSample]
    @Published var sets: [MockSet]
    @Published var nextWeight: Double
    @Published var nextReps: Int
    @Published var userText: String
    @Published var assistantText: String
    @Published var draft = ""

    init() {
        let now = Date()
        history = Self.priorWeeks(endingAt: now)
        let seeded = Self.todaySets(at: now)
        sets = seeded
        nextWeight = seeded.last?.weight ?? 185
        nextReps = seeded.last?.reps ?? 5
        userText = "Where is bench today?"
        let opening = SessionMark.make(
            last: seeded[seeded.count - 1],
            history: history,
            exerciseName: exerciseName
        )
        assistantText = "The \(history.count)-week line is still climbing. \(opening.sentence)"
    }

    var mark: ProgressMark {
        guard let last = sets.last else {
            return SessionMark.make(
                last: MockSet(id: UUID(), weight: 0, reps: 1, loggedAt: Date()),
                history: [],
                exerciseName: exerciseName
            )
        }
        return SessionMark.make(last: last, history: history, exerciseName: exerciseName)
    }

    var trend: [TrendSample] {
        guard let last = sets.last else { return history }
        return history + [TrendSample(date: last.loggedAt, estimatedMax: last.estimatedMax)]
    }

    func step(for unitLabel: String) -> Double {
        unitLabel == "kg" ? 2.5 : 5
    }

    func changeWeight(by delta: Double) {
        let next = ((nextWeight + delta) * 10).rounded() / 10
        guard (5...800).contains(next) else { return }
        nextWeight = next
    }

    func decreaseReps() {
        nextReps = max(1, nextReps - 1)
    }

    func increaseReps() {
        nextReps = min(30, nextReps + 1)
    }

    func useSameWeight() {
        guard let last = sets.last else { return }
        nextWeight = last.weight
        nextReps = last.reps
    }

    func logNextSet(unitLabel: String) {
        let set = MockSet(id: UUID(), weight: nextWeight, reps: nextReps, loggedAt: Date())
        sets.append(set)
        userText = set.loadText(unitLabel: unitLabel)
        assistantText = mark.sentence
    }

    @discardableResult
    func receive(_ raw: String) -> Bool {
        let trimmed = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return false }
        draft = ""
        userText = trimmed
        assistantText = "The mark is \(mark.score), \(mark.title.lowercased()). \(mark.sentence)"
        return true
    }

    private static func priorWeeks(endingAt now: Date) -> [TrendSample] {
        let plan: [(Int, Double, Double)] = [
            (7, 145, 5),
            (6, 155, 5),
            (5, 165, 5),
            (4, 170, 5),
            (3, 175, 5),
            (2, 180, 5),
            (1, 180, 4),
        ]
        return plan.map { weeks, weight, reps in
            TrendSample(
                date: Calendar.current.date(byAdding: .day, value: -7 * weeks, to: now) ?? now,
                estimatedMax: OneRepMax.estimate(weight: weight, reps: reps)
            )
        }
    }

    private static func todaySets(at now: Date) -> [MockSet] {
        [
            MockSet(id: UUID(), weight: 135, reps: 8, loggedAt: now.addingTimeInterval(-20 * 60)),
            MockSet(id: UUID(), weight: 165, reps: 5, loggedAt: now.addingTimeInterval(-12 * 60)),
            MockSet(id: UUID(), weight: 185, reps: 5, loggedAt: now.addingTimeInterval(-4 * 60)),
        ]
    }
}
