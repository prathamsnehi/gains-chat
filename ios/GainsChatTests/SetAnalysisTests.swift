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

    func testHeavierSetSitsAboveUsualAndSaysToRaise() {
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
        XCTAssertTrue(analysis.trend.contains("climbing"))
        XCTAssertEqual(analysis.recommendation, "Raise the weight by 5 lb next session.")
    }

    func testMatchingSetStaysInRangeAndKeepsTheWeight() {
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
        XCTAssertTrue(analysis.trend.contains("holding level"))
        XCTAssertEqual(analysis.recommendation, "Keep the same weight next session.")
    }

    func testLighterSetSitsUnderUsual() {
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
        XCTAssertEqual(analysis.recommendation, "Keep the same weight next session.")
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
        XCTAssertEqual(analysis.trend, "No earlier session to compare yet.")
        XCTAssertEqual(analysis.recommendation, "Log another session before changing the weight.")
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
        XCTAssertTrue(analysis.trend.contains("climbing"))
        XCTAssertEqual(analysis.recommendation, "Raise the weight by 5 lb next session.")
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
        XCTAssertTrue(analysis.trend.hasPrefix("Your last 5 sessions"))
    }

    func testAFreshLogHoldsTheAnalysisCardUntilTheEntrySettles() throws {
        let training = TrainingStore(
            persistence: PersistenceController(inMemory: true),
            defaults: UserDefaults(suiteName: UUID().uuidString)!
        )
        let chat = ChatStore(training: training)
        chat.send("bp 155 5")
        let id = try XCTUnwrap(chat.messages.last?.id)
        XCTAssertTrue(chat.analysisIsPending(id))
        chat.settleAnalysis(id)
        XCTAssertFalse(chat.analysisIsPending(id))
    }
}
