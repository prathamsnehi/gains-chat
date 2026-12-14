import XCTest
import GainsCore
@testable import GainsChat

@MainActor
final class SetAnalysisTests: XCTestCase {
    private let calendar: Calendar = {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(secondsFromGMT: 0) ?? .gmt
        calendar.firstWeekday = 1
        return calendar
    }()

    /// Saturday 12 Dec 2026, noon UTC.
    private var anchor: Date {
        var parts = DateComponents()
        parts.year = 2026
        parts.month = 12
        parts.day = 12
        parts.hour = 12
        guard let date = calendar.date(from: parts) else {
            preconditionFailure("Expected 12 Dec 2026")
        }
        return date
    }

    private func lift(id: String, weight: Double, reps: Double = 5, weeksAgo: Int, exerciseName: String = "Bench Press") -> LiftRecord {
        let date = calendar.date(byAdding: .weekOfYear, value: -weeksAgo, to: anchor) ?? anchor
        return LiftRecord(
            id: id,
            exerciseID: "bench",
            exerciseName: exerciseName,
            weight: weight,
            reps: reps,
            unit: .lb,
            performedAt: date
        )
    }

    func testCurrentMaxComesFromTheNewSet() {
        let history = (1...6).map { week in
            lift(id: "w\(week)", weight: 140 + Double(6 - week) * 5, weeksAgo: week)
        }
        let current = lift(id: "now", weight: 200, weeksAgo: 0)
        let analysis = SetAnalysisBuilder.make(
            set: current,
            history: history + [current],
            unit: .lb,
            formula: .epley
        )
        XCTAssertEqual(analysis.previousLoad, "165 lb × 5")
        XCTAssertEqual(analysis.sessions.map(\.id), ["w4", "w3", "w2", "w1", "now"])
        XCTAssertEqual(analysis.currentMax, current.estimate(unit: .lb, formula: .epley))
        XCTAssertTrue(analysis.isAllTimePR)
        XCTAssertGreaterThan(analysis.delta ?? 0, 0)
    }

    func testFirstSetIsNotMarkedAsAllTimePR() {
        let current = lift(id: "now", weight: 155, weeksAgo: 0)
        let analysis = SetAnalysisBuilder.make(
            set: current,
            history: [current],
            unit: .lb,
            formula: .epley
        )
        XCTAssertFalse(analysis.isAllTimePR)
        XCTAssertNil(analysis.delta)
    }

    func testOlderHigherSetPreventsPRBadgeEvenOutsideFiveSessionWindow() {
        let oldPR = lift(id: "oldPR", weight: 250, weeksAgo: 10)
        let recent = (1...5).map { lift(id: "w\($0)", weight: 150, weeksAgo: $0) }
        let current = lift(id: "now", weight: 180, weeksAgo: 0)
        let analysis = SetAnalysisBuilder.make(
            set: current,
            history: [oldPR] + recent + [current],
            unit: .lb,
            formula: .epley
        )
        XCTAssertFalse(analysis.isAllTimePR)
        XCTAssertGreaterThan(analysis.delta ?? 0, 0)
    }

    func testMatchingSetShowsAFlatComparisonOffline() {
        let history = (1...4).map { lift(id: "w\($0)", weight: 170, weeksAgo: $0) }
        let current = lift(id: "now", weight: 170, weeksAgo: 0)
        let analysis = SetAnalysisBuilder.make(
            set: current,
            history: history + [current],
            unit: .lb,
            formula: .epley
        )
        XCTAssertEqual(analysis.previousLoad, "170 lb × 5")
        XCTAssertEqual(analysis.sessions.count, 5)
        XCTAssertEqual(analysis.comparison, "Estimated 1RM matched your last set.")
    }

    func testLighterSetShowsADecreaseOffline() {
        let history = (1...4).map { lift(id: "w\($0)", weight: 170, weeksAgo: $0) }
        let current = lift(id: "now", weight: 140, weeksAgo: 0)
        let analysis = SetAnalysisBuilder.make(
            set: current,
            history: history + [current],
            unit: .lb,
            formula: .epley
        )
        XCTAssertEqual(analysis.previousLoad, "170 lb × 5")
        XCTAssertEqual(analysis.sessions.last?.id, "now")
        XCTAssertEqual(analysis.comparison, "Estimated 1RM down 35 lb since last set.")
    }

    func testFirstSetDoesNotInventAUsualRange() {
        let current = lift(id: "now", weight: 155, weeksAgo: 0)
        let analysis = SetAnalysisBuilder.make(
            set: current,
            history: [current],
            unit: .lb,
            formula: .epley
        )
        XCTAssertNil(analysis.previousLoad)
        XCTAssertEqual(analysis.sessions.map(\.id), ["now"])
        XCTAssertNil(analysis.comparison)
    }

    func testASetLoggedEarlierTheSameDayIsTheLastSession() {
        let current = lift(id: "now", weight: 155, reps: 7, weeksAgo: 0)
        let earlier = LiftRecord(
            id: "earlier",
            exerciseID: current.exerciseID,
            exerciseName: current.exerciseName,
            weight: 155,
            reps: 5,
            unit: .lb,
            performedAt: current.performedAt.addingTimeInterval(-120)
        )
        let analysis = SetAnalysisBuilder.make(
            set: current,
            history: [earlier, current],
            unit: .lb,
            formula: .epley
        )
        XCTAssertEqual(analysis.previousLoad, "155 lb × 5")
        XCTAssertEqual(analysis.sessions.map(\.id), ["earlier", "now"])
        XCTAssertEqual(analysis.comparison, "Estimated 1RM up 10.3 lb since last set.")
    }

    func testTheOutlineKeepsTheMostRecentFiveSessions() {
        let history = (1...10).map { lift(id: "w\($0)", weight: 100 + Double($0), weeksAgo: $0) }
        let current = lift(id: "now", weight: 120, weeksAgo: 0)
        let analysis = SetAnalysisBuilder.make(
            set: current,
            history: history + [current],
            unit: .lb,
            formula: .epley
        )
        XCTAssertEqual(analysis.sessions.map(\.id), ["w4", "w3", "w2", "w1", "now"])
        XCTAssertEqual(analysis.previousLoad, "101 lb × 5")
        XCTAssertEqual(analysis.records.map(\.id), analysis.sessions.map(\.id))
    }

    func testUnavailableCurrentEstimateNeverDisplaysAnOlderMax() {
        let history = (1...3).map { lift(id: "w\($0)", weight: 150, weeksAgo: $0) }
        let current = lift(id: "now", weight: 120, reps: 40, weeksAgo: 0)
        let analysis = SetAnalysisBuilder.make(set: current, history: history, unit: .kg, formula: .brzycki)
        XCTAssertNil(analysis.currentMax)
        XCTAssertTrue(analysis.sessions.isEmpty)
        XCTAssertNotNil(analysis.previousLoad)
    }

    private func logFixtureSet(in chat: ChatStore, prompt: String) async throws {
        chat.send(prompt)
        for _ in 0..<500 where chat.activity != nil { try await Task.sleep(for: .milliseconds(10)) }
        XCTAssertEqual(chat.messages.last?.status, .committed)
    }

    private func withSetCalls(_ client: ChatClient, exerciseID: String, sets: [(Double, Double)]) -> ChatClient {
        var client = client
        var remaining = sets
        client.fixture = { _ in
            guard !remaining.isEmpty else { throw ChatClient.Failure.incomplete }
            let (weight, reps) = remaining.removeFirst()
            let values: ChatClient.Item = ["exercise_id": exerciseID, "weight": weight, "reps": reps, "unit": "lb"]
            let args = String(decoding: try JSONSerialization.data(withJSONObject: values), as: UTF8.self)
            return [["type": "function_call", "name": "log_set", "arguments": args, "call_id": "set-analysis"]]
        }
        return client
    }

    func testOnePulsePerCardWhenOffline() async throws {
        let training = TrainingStore(
            persistence: PersistenceController(inMemory: true),
            defaults: UserDefaults(suiteName: UUID().uuidString)!
        )
        try training.addExercise(name: "Barbell Bench Press", factorsBodyweight: false)
        let exercise = try XCTUnwrap(training.exercises.first)
        let chat = ChatStore(training: training, client: withSetCalls(.offline(), exerciseID: exercise.id, sets: [(155, 5), (165, 5)]))
        try await logFixtureSet(in: chat, prompt: "bp 155 5")
        try await logFixtureSet(in: chat, prompt: "bp 165 5")
        let id = try XCTUnwrap(chat.messages.last?.id)
        XCTAssertTrue(chat.consumeReveal(id))
        XCTAssertFalse(chat.consumeReveal(id))
        XCTAssertNil(chat.messages.last?.insight)
    }

    func testSummaryPersistsWithCardAndIsInvalidatedByHistoryEdits() async throws {
        let training = TrainingStore(
            persistence: PersistenceController(inMemory: true),
            defaults: UserDefaults(suiteName: UUID().uuidString)!
        )
        let config = URLSessionConfiguration.ephemeral
        config.protocolClasses = [SummaryResponse.self]
        try training.addExercise(name: "Barbell Bench Press", factorsBodyweight: false)
        let exercise = try XCTUnwrap(training.exercises.first)
        let transport = ChatClient(endpoint: URL(string: "https://simulator.invalid/chat")!,
                                   token: { "token" }, session: URLSession(configuration: config))
        let client = withSetCalls(transport, exerciseID: exercise.id, sets: [(155, 5), (155, 7)])
        let chat = ChatStore(training: training, client: client)
        try await logFixtureSet(in: chat, prompt: "bp 155 5")
        try await logFixtureSet(in: chat, prompt: "bp 155 7")
        XCTAssertEqual(training.lifts.count, 2)
        XCTAssertNil(chat.activity)
        for _ in 0..<100 where chat.messages.last?.insight == nil {
            try await Task.sleep(for: .milliseconds(20))
        }
        let restored = ChatStore(training: training, client: client)
        XCTAssertEqual(restored.messages.count, 4)
        XCTAssertNil(restored.messages[1].insight)
        let insight = try XCTUnwrap(restored.messages.last?.insight)
        let current = try XCTUnwrap(training.lifts.last)
        XCTAssertEqual(training.analysis(for: current).summary(insight), "Two more reps at the same weight.")
        var previous = try XCTUnwrap(training.lifts.first)
        previous.reps = 7
        try training.update(previous)
        XCTAssertEqual(training.analysis(for: current).summary(insight), "Estimated 1RM matched your last set.")
    }
}

private final class SummaryResponse: URLProtocol, @unchecked Sendable {
    override class func canInit(with request: URLRequest) -> Bool { true }
    override class func canonicalRequest(for request: URLRequest) -> URLRequest { request }
    override func stopLoading() {}

    override func startLoading() {
        XCTAssertEqual(request.value(forHTTPHeaderField: "X-Firebase-AppCheck"), "token")
        let response = HTTPURLResponse(url: request.url!, statusCode: 200, httpVersion: nil, headerFields: nil)!
        client?.urlProtocol(self, didReceive: response, cacheStoragePolicy: .notAllowed)
        client?.urlProtocol(self, didLoad: Data(#"{"message":"Two more reps at the same weight."}"#.utf8))
        client?.urlProtocolDidFinishLoading(self)
    }
}
