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
        XCTAssertEqual(analysis.tone, .above)
        XCTAssertEqual(analysis.title, "Above usual")
        XCTAssertGreaterThan(analysis.score, 75)
        XCTAssertTrue(analysis.explanation.contains("above"))
        XCTAssertTrue(analysis.trend.contains("climbing"))
        XCTAssertEqual(analysis.recommendation, "Raise the weight by 5 lb next session.")
        XCTAssertEqual(analysis.loadText.contains("200"), true)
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
        XCTAssertEqual(analysis.tone, .inside)
        XCTAssertEqual(analysis.score, 75)
        XCTAssertEqual(analysis.title, "In range")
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
        XCTAssertEqual(analysis.tone, .under)
        XCTAssertLessThan(analysis.score, 75)
        XCTAssertEqual(analysis.title, "Under usual")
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
        XCTAssertEqual(analysis.title, "In range")
        XCTAssertEqual(analysis.trend, "No earlier session to compare yet.")
        XCTAssertTrue(analysis.explanation.contains("One set so far"))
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
        XCTAssertEqual(analysis.tone, .above)
        XCTAssertEqual(analysis.title, "Above usual")
        XCTAssertEqual(analysis.trend, "Compared with your last session.")
        XCTAssertEqual(analysis.explanation, "This set is above your last session for bench press.")
        XCTAssertEqual(analysis.recommendation, "Raise the weight by 5 lb next session.")
    }

    func testTheTrendKeepsTheMostRecentEightSessions() {
        let history = (1...10).map { lift(id: "w\($0)", weight: 100 + Double($0), weeksAgo: $0) }
        let current = lift(id: "now", weight: 120, weeksAgo: 0)
        let analysis = SetAnalysisBuilder.make(
            set: current,
            history: history + [current],
            unit: .lb,
            formula: .epley
        )
        XCTAssertTrue(analysis.trend.hasPrefix("Your last 8 sessions"))
        XCTAssertEqual(analysis.tone, .above)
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
