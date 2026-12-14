import Foundation
import Testing
@testable import GainsCore

struct MessageRouterTests {
    @Test func aClearSetLogsEvenIfTheModelThinksItIsAQuestion() {
        let route = MessageRouter.decide(text: "bp 155 5", exercises: [], lifts: [], scores: { _ in
            IntentScores(log: 0.1, question: 0.9)
        })
        guard case .log(let command) = route else {
            Issue.record("expected a log, got \(route)")
            return
        }
        #expect(command.name == "Barbell Bench Press")
        #expect(command.exerciseID == nil)
        #expect(command.weight == 155)
        #expect(command.reps == 5)
        #expect(command.unit == .lb)
    }

    @Test func twoMatchingExercisesAskInsteadOfSaving() {
        let exercises = [
            KnownExercise(id: "a", name: "Barbell Bench Press", aliases: ["bp"]),
            KnownExercise(id: "b", name: "Competition Bench Press", aliases: ["bp"]),
        ]
        let route = MessageRouter.decide(text: "bp 155 5", exercises: exercises, lifts: [], scores: { _ in
            IntentScores(log: 0.9, question: 0.1)
        })
        guard case .clarify(let message) = route else {
            Issue.record("expected clarification, got \(route)")
            return
        }
        #expect(message.contains("Barbell Bench Press"))
        #expect(message.contains("Competition Bench Press"))
    }

    @Test func historyQuestionStaysOnTheQuestionPath() {
        let exercise = KnownExercise(id: "bench", name: "Barbell Bench Press", aliases: ["bp"])
        let lift = LiftRecord(
            id: "lift-1",
            exerciseID: "bench",
            exerciseName: "Barbell Bench Press",
            weight: 165,
            reps: 5,
            unit: .lb,
            performedAt: Date(timeIntervalSince1970: 1_700_000_000)
        )
        let route = MessageRouter.decide(
            text: "what was the last weight I did on bp",
            exercises: [exercise],
            lifts: [lift],
            scores: { _ in IntentScores(log: 0.2, question: 0.8) }
        )
        guard case .question(_, let snippets) = route else {
            Issue.record("expected a question, got \(route)")
            return
        }
        #expect(snippets.count == 1)
        #expect(snippets[0].weight == 165)
        #expect(snippets[0].reps == 5)
    }

    @Test func aQuestionAboutACustomExerciseDoesNotBorrowAnotherLift() {
        let mid = KnownExercise(id: "mid", name: "Mid Back Row", aliases: ["mid back row"])
        let bench = KnownExercise(id: "bench", name: "Barbell Bench Press", aliases: ["bp"])
        let midLift = LiftRecord(
            id: "mid-lift",
            exerciseID: "mid",
            exerciseName: "Mid Back Row",
            weight: 110,
            reps: 8,
            unit: .lb,
            performedAt: Date(timeIntervalSince1970: 1_700_000_000)
        )
        let benchLift = LiftRecord(
            id: "bench-lift",
            exerciseID: "bench",
            exerciseName: "Barbell Bench Press",
            weight: 155,
            reps: 5,
            unit: .lb,
            performedAt: Date(timeIntervalSince1970: 1_700_000_100)
        )
        let route = MessageRouter.decide(
            text: "what did I last mid back row",
            exercises: [mid, bench],
            lifts: [midLift, benchLift],
            scores: { _ in IntentScores(log: 0.2, question: 0.8) }
        )
        guard case .question(_, let snippets) = route else {
            Issue.record("expected a question, got \(route)")
            return
        }
        #expect(snippets.count == 1)
        #expect(snippets[0].exerciseName == "Mid Back Row")
        #expect(snippets[0].weight == 110)
    }

    @Test func aBodyweightExerciseCopiesTheCurrentBodyweight() {
        let exercise = KnownExercise(id: "pu", name: "Pull-Up", aliases: ["pull-up"], factorsBodyweight: true)
        let route = MessageRouter.decide(
            text: "pullup -20 8",
            exercises: [exercise],
            lifts: [],
            bodyweight: BodyweightReading(weight: 180, unit: .lb),
            scores: { _ in IntentScores(log: 0.2, question: 0.8) }
        )
        guard case .log(let command) = route else {
            Issue.record("expected a log, got \(route)")
            return
        }
        #expect(command.weight == -20)
        #expect(command.bodyweightSnapshot == 180)
        #expect(command.exerciseID == "pu")
    }

    @Test func aBodyweightExerciseWithoutASettingAsksInsteadOfSaving() {
        let exercise = KnownExercise(id: "pu", name: "Pull-Up", aliases: ["pull-up"], factorsBodyweight: true)
        let route = MessageRouter.decide(
            text: "pullup 0 8",
            exercises: [exercise],
            lifts: [],
            scores: { _ in IntentScores(log: 0.9, question: 0.1) }
        )
        guard case .clarify(let message) = route else {
            Issue.record("expected clarification, got \(route)")
            return
        }
        #expect(message.contains("Settings"))
    }

    @Test func assistancePastBodyweightIsRejected() {
        let exercise = KnownExercise(id: "pu", name: "Pull-Up", aliases: ["pull-up"], factorsBodyweight: true)
        let route = MessageRouter.decide(
            text: "pullup -200 8",
            exercises: [exercise],
            lifts: [],
            bodyweight: BodyweightReading(weight: 180, unit: .lb),
            scores: { _ in IntentScores(log: 0.9, question: 0.1) }
        )
        guard case .clarify = route else {
            Issue.record("expected clarification, got \(route)")
            return
        }
    }
}

extension MessageRouterTests {
    @Test func proseNeverBecomesAnOfflineLift() {
        for input in ["bench 225 maybe 5", "remove bench 225 5", "is bench 225 5 good", "I plan to bench 225 5",
                      "Don't log bench 225 5", "Bench 225 5?", "Kewl", "Why did you log that?",
                      "For example bench 225 5", "Should I log bench 225 5", "actually bench 225 5"] {
            #expect(ShorthandParser.parse(input) == .notALog)
        }
        guard case .lift(let draft) = ShorthandParser.parse("bench 100 5 kg") else {
            Issue.record("Expected shorthand with a trailing unit")
            return
        }
        #expect(draft.weight == 100 && draft.reps == 5 && draft.unit == .kg)
        #expect(ChatIntent.classify("Remove both entries.") == .deleteGroup)
        #expect(ChatIntent.classify("Delete the second one") == .delete)
        #expect(ChatIntent.classify("Actually 235") == .update)
        #expect(ChatIntent.classify("I meant 6 reps") == .update)
        #expect(ChatIntent.classify("Kewl") == .read)
        #expect(ChatIntent.classify("Undo that") == .undo)
        #expect(ChatIntent.classify("Create a new exercise and log 155 for 5") == .log)
        if case .lift = ShorthandParser.parse("bench 225 101") { Issue.record("Invalid rep count") }
    }
}
