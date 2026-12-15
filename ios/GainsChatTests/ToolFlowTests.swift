import Foundation
import XCTest
import GainsCore
@testable import GainsChat

private final class ScriptedStream: URLProtocol, @unchecked Sendable {
    private static let lock = NSLock()
    nonisolated(unsafe) private static var scripts: [String: [Data]] = [:]

    static func enqueue(_ data: Data, id: String) {
        lock.withLock { scripts[id, default: []].append(data) }
    }

    override class func canInit(with request: URLRequest) -> Bool { true }
    override class func canonicalRequest(for request: URLRequest) -> URLRequest { request }
    override func stopLoading() {}
    override func startLoading() {
        let id = request.url!.lastPathComponent
        let data = Self.lock.withLock { () -> Data in
            guard request.value(forHTTPHeaderField: "Accept") == "text/event-stream" else { return Data("{}".utf8) }
            guard Self.scripts[id]?.isEmpty == false else { return Data() }
            return Self.scripts[id]!.removeFirst()
        }
        let response = HTTPURLResponse(url: request.url!, statusCode: 200, httpVersion: nil,
                                       headerFields: ["Content-Type":"text/event-stream"])!
        client?.urlProtocol(self, didReceive: response, cacheStoragePolicy: .notAllowed)
        client?.urlProtocol(self, didLoad: data)
        client?.urlProtocolDidFinishLoading(self)
    }
}

@MainActor
final class ToolFlowTests: XCTestCase {
    private let key = UUID().uuidString
    private lazy var training = TrainingStore(persistence: PersistenceController(inMemory: true),
                                              defaults: UserDefaults(suiteName: key)!)
    private lazy var client: ChatClient = {
        let config = URLSessionConfiguration.ephemeral
        config.protocolClasses = [ScriptedStream.self]
        return ChatClient(endpoint: URL(string: "https://simulator.invalid/" + key)!,
                          token: { "" }, session: URLSession(configuration: config))
    }()
    private lazy var chat = ChatStore(training: training, client: client)

    private func stream(_ events: [[String: Any]]) {
        let data = events.map { event in
            "data: " + String(decoding: try! JSONSerialization.data(withJSONObject: event), as: UTF8.self) + "\n\n"
        }.joined()
        ScriptedStream.enqueue(Data(data.utf8), id: key)
    }

    private func call(_ tool: String, _ args: [String: Any]) {
        let json = String(decoding: try! JSONSerialization.data(withJSONObject: args), as: UTF8.self)
        stream([["type":"response.completed", "response":["output":[
            ["type":"function_call","call_id":UUID().uuidString,"name":tool,"arguments":json]
        ]]]])
    }

    private func reply(_ text: String = "Done") {
        stream([["type":"response.completed","response":["output":[
            ["type":"message","role":"assistant","content":[["type":"output_text","text":text]]]
        ]]]])
    }

    private func wait(_ condition: () -> Bool) async throws {
        for _ in 0..<500 where !condition() { try await Task.sleep(for: .milliseconds(10)) }
        XCTAssertTrue(condition())
    }

    private func send(_ text: String) async throws {
        chat.send(text)
        try await wait { self.chat.activity == nil }
    }

    private func logBench(_ weight: Double, reps: Double = 5) async throws {
        if training.exercises.isEmpty { try training.addExercise(name: "Barbell Bench Press", factorsBodyweight: false) }
        let exercise = try XCTUnwrap(training.exercises.first)
        call("log_set", ["exercise_id":exercise.id, "weight":weight, "reps":reps])
        try await send("Bench \(weight) \(reps)")
        XCTAssertEqual(chat.messages.last?.status, .committed)
    }

    private func approvePreview() throws {
        let preview = try XCTUnwrap(chat.messages.last)
        XCTAssertEqual(preview.status, .proposed)
        chat.confirm(preview.id, accept: true)
    }

    private func requestUndo() async throws {
        call("undo_last_change", [:])
        try await send("Can we roll back the change I just made?")
    }

    private func approveUndo() throws {
        chat.confirmPendingUndo(try XCTUnwrap(chat.pendingUndo?.id))
    }

    func testAcknowledgementsAndReadOnlyQuestionsDoNotWrite() async throws {
        try await logBench(225)
        let set = try XCTUnwrap(training.lifts.first)
        reply("Nice work.")
        try await send("Kewl")
        XCTAssertEqual(training.lifts, [set])
        call("delete_set", ["set_id":set.id])
        try await send("Bro when did I say to log?")
        call("log_set", ["exercise_id":set.exerciseID, "weight":225, "reps":5])
        XCTAssertTrue(chat.ask("What if I logged 225 again?"))
        try await wait { self.chat.activity == nil }
        call("delete_set", ["set_id":set.id])
        XCTAssertTrue(chat.ask("Delete that one"))
        try await wait { self.chat.activity == nil }
        training.reload()
        XCTAssertEqual(training.lifts, [set])
    }

    private func proposePair() async throws -> [LiftRecord] {
        try await logBench(225)
        try await logBench(225)
        let rows = training.lifts
        call("delete_sets", ["set_ids":rows.map(\.id)])
        try await send("Remove both entries.")
        XCTAssertEqual(chat.messages.last?.status, .proposed)
        XCTAssertEqual(training.lifts, rows)
        return rows
    }

    func testGroupedDeleteReloadAndOneUndo() async throws {
        let rows = try await proposePair()
        chat = ChatStore(training: training, client: client)
        let id = try XCTUnwrap(chat.messages.last?.id)
        chat.confirm(id, accept: true)
        chat.confirm(id, accept: true)
        training.reload()
        XCTAssertTrue(training.lifts.isEmpty)
        chat = ChatStore(training: training, client: client)
        XCTAssertEqual(chat.messages.last?.text, "2 top sets removed.")
        try await requestUndo()
        XCTAssertTrue(training.lifts.isEmpty)
        try approveUndo()
        training.reload()
        XCTAssertEqual(training.lifts, rows)
    }

    func testStaleConfirmationDoesNotPartiallyDelete() async throws {
        var rows = try await proposePair()
        rows[1].weight = 235
        try training.update(rows[1])
        chat.confirm(try XCTUnwrap(chat.messages.last?.id), accept: true)
        training.reload()
        XCTAssertEqual(training.lifts, rows)
        XCTAssertEqual(chat.messages.last?.status, .failed)
    }

    func testGroupedUndoConflictAndCancellation() async throws {
        let rows = try await proposePair()
        chat.confirm(try XCTUnwrap(chat.messages.last?.id), accept: false)
        XCTAssertEqual(training.lifts, rows)
        call("delete_sets", ["set_ids":rows.map(\.id)])
        try await send("Delete both sets")
        chat.confirm(try XCTUnwrap(chat.messages.last?.id), accept: true)
        var restored = rows[1]
        restored.reps = 9
        try training.update(restored)
        chat.undo(try XCTUnwrap(chat.messages.last))
        training.reload()
        XCTAssertEqual(training.lifts, [restored])
        XCTAssertNotNil(chat.error)
    }

    func testTypedRepliesCannotConfirmDeletion() async throws {
        let rows = try await proposePair()
        let ids = rows.map(\.id)
        for replyText in ["Yes?", "Yes", "Do it", "Confirm"] {
            reply()
            try await send(replyText)
            training.reload()
            XCTAssertEqual(training.lifts, rows, replyText)
            call("delete_sets", ["set_ids":ids])
            try await send("Delete both sets")
            XCTAssertEqual(chat.messages.last?.status, .proposed)
        }
        let cancelled = try XCTUnwrap(chat.messages.last?.id)
        call("delete_sets", ["set_ids":ids])
        try await send("Remove both entries")
        XCTAssertEqual(training.lifts, rows)
        chat.confirm(cancelled, accept: true)
        XCTAssertEqual(training.lifts, rows)
        chat.confirm(try XCTUnwrap(chat.messages.last?.id), accept: true)
        training.reload()
        XCTAssertTrue(training.lifts.isEmpty)
    }

    func testSequentialDeletesCannotPartiallySatisfyGroupRequest() async throws {
        try await logBench(225)
        try await logBench(225)
        let rows = training.lifts
        call("delete_set", ["set_id":rows[0].id])
        try await send("Remove both entries.")
        XCTAssertEqual(training.lifts, rows)
    }

    func testAgentSelectsDeletionForConversationalWording() async throws {
        try await logBench(225)
        try await logBench(230)
        let rows = training.lifts
        let newest = try XCTUnwrap(rows.last)
        call("get_recent_sets", [:])
        call("delete_set", ["set_id": newest.id])
        try await send("Ninja delete my last record")
        XCTAssertEqual(training.lifts, rows)
        XCTAssertEqual(chat.messages.last?.action, .delete([newest]))
        try approvePreview()
        XCTAssertEqual(training.lifts, Array(rows.dropLast()))
    }

    func testMissingIDFollowedByCorrectionAndUnitChange() async throws {
        try await logBench(225)
        let id = try XCTUnwrap(training.lifts.first?.id)
        call("update_set", ["set_id":"missing", "weight":235])
        call("update_set", ["set_id":id, "weight":235])
        try await send("Actually 235")
        try approvePreview()
        XCTAssertEqual(training.lifts.first?.weight, 235)
        call("update_set", ["set_id":id, "reps":6])
        try await send("I meant 6 reps")
        try approvePreview()
        call("update_set", ["set_id":id, "unit":"kg"])
        try await send("Change the unit to kg")
        try approvePreview()
        training.reload()
        XCTAssertEqual(training.lifts.map(\.id), [id])
        XCTAssertEqual(training.lifts.first?.weight, 235)
        XCTAssertEqual(training.lifts.first?.unit, .kg)
        XCTAssertEqual(training.lifts.first?.reps, 6)
        try await requestUndo()
        XCTAssertEqual(training.lifts.first?.unit, .kg)
        try approveUndo()
        XCTAssertEqual(training.lifts.first?.unit, .lb)
    }

    func testHistoryOrderAndProgress() async throws {
        try await logBench(225)
        try await logBench(230)
        let rows = training.lifts
        let exercise = rows[0].exerciseID
        call("find_exercises", ["query":"Bench","offset":0])
        call("get_exercise_history", ["exercise_id":exercise, "presentation":"table","offset":0])
        reply()
        try await send("Show my bench history")
        XCTAssertTrue(chat.messages.contains { $0.attachment == .history(exercise, rows.reversed().map(\.id)) })
        call("delete_set", ["set_id":rows[0].id])
        try await send("Delete the second one")
        XCTAssertEqual(training.lifts, rows)
        let preview = try XCTUnwrap(chat.messages.last)
        XCTAssertEqual(preview.action, .delete([rows[0]]))
        XCTAssertEqual(preview.status, .proposed)
        chat.confirm(preview.id, accept: true)
        XCTAssertEqual(training.lifts, [rows[1]])
        call("get_exercise_progress", ["exercise_id":exercise, "range":"1M"])
        reply()
        try await send("Show my progress")
        XCTAssertTrue(chat.messages.contains { $0.attachment == .progress(exercise, "1M") })
    }

    func testCreateThenLogAndStopDuringForm() async throws {
        call("create_exercise", ["name":"Test press", "factors_bodyweight":false])
        chat.send("Create a new exercise and log 155 for 5")
        try await wait { self.chat.activity == "Waiting for exercise details…" }
        chat.completeForm(id: try XCTUnwrap(chat.messages.last?.id), name: "Test press", bodyweight: false)
        let id = try XCTUnwrap(training.exercises.first?.id)
        call("log_set", ["exercise_id":id,"weight":155,"reps":5])
        try await wait { self.chat.activity == nil }
        XCTAssertEqual(chat.messages.last?.status, .committed)
        XCTAssertEqual(training.lifts.map(\.exerciseID), [id])
        call("create_exercise", ["name":"Other", "factors_bodyweight":false])
        chat.send("Add an exercise")
        try await wait { self.chat.activity == "Waiting for exercise details…" }
        chat.stop()
        try await wait { self.chat.activity == nil }
        XCTAssertEqual(training.exercises.count, 1)
        XCTAssertEqual(chat.messages.last?.text, "Exercise creation cancelled.")
    }

    func testFinalOnlyTextAndInterruptedDraft() async throws {
        reply("Complete answer")
        try await send("How did I do?")
        XCTAssertEqual(chat.messages.last?.text, "Complete answer")
        stream([["type":"response.output_text.delta","delta":"Partial"]])
        try await send("What about last week?")
        XCTAssertFalse(chat.messages.contains { $0.text == "Partial" })
        chat = ChatStore(training: training, client: client)
        XCTAssertFalse(chat.messages.contains { $0.text.isEmpty })
        guard case .retry = chat.messages.last?.attachment else { return XCTFail("Expected retry") }
    }

    func testBodyweightRetryAfterRelaunch() async throws {
        stream([])
        try await send("Set bodyweight to 175 lb")
        chat = ChatStore(training: training, client: client)
        guard case .retry(let turn) = chat.messages.last?.attachment else { return XCTFail("Expected retry") }
        call("set_bodyweight", ["weight":175,"unit":"lb"])
        chat.retry(turn)
        try await wait { self.chat.activity == nil }
        XCTAssertTrue(training.bodyweightSamples.isEmpty)
        let preview = try XCTUnwrap(chat.messages.last)
        chat.confirm(preview.id, accept: true)
        chat.confirm(preview.id, accept: true)
        XCTAssertEqual(training.bodyweightSamples.map(\.weight), [175])
    }

    func testTypedUndoOfBodyweightRequiresConfirmation() async throws {
        call("set_bodyweight", ["weight":175,"unit":"lb"])
        try await send("Set bodyweight to 175 lb")
        try approvePreview()
        try await requestUndo()
        let pending = try XCTUnwrap(chat.pendingUndo)
        XCTAssertEqual(training.bodyweightSamples.map(\.weight), [175])
        reply()
        try await send("Confirm")
        XCTAssertNil(chat.pendingUndo)
        chat.confirmPendingUndo(pending.id)
        XCTAssertEqual(training.bodyweightSamples.map(\.weight), [175])
        try await requestUndo()
        try approveUndo()
        training.reload()
        XCTAssertTrue(training.bodyweightSamples.isEmpty)
    }

    func testCorrectionAfterReloadWithEchoedValues() async throws {
        try await logBench(155)
        let row = try XCTUnwrap(training.lifts.first)
        chat = ChatStore(training: training, client: client)
        call("get_exercise_history", ["exercise_id":row.exerciseID, "presentation":"lookup","offset":0])
        call("update_set", ["set_id":row.id, "weight":165,"unit":"lb","reps":5,"performed_at":WorkoutDay.string(row.performedAt)])
        try await send("Actually, that bench top set was 165 lb. Please correct it.")
        XCTAssertEqual(training.lifts.first?.weight, 155)
        try approvePreview()
        XCTAssertEqual(training.lifts.first?.weight, 165)
        XCTAssertEqual(training.lifts.first?.id, row.id)
        let context = ChatContext(messages: chat.messages, localOnly: [], training: training)
        XCTAssertEqual(context.references.count, 1)
    }

    func testPendingDeletionReconcilesBeforeAndAfterDatabaseCommit() async throws {
        let rows = try await proposePair()
        var line = try XCTUnwrap(chat.messages.last)
        line.status = .pending
        line.attachment = nil
        try training.persistence.save(message: line)
        chat = ChatStore(training: training, client: client)
        XCTAssertEqual(chat.messages.last?.status, .proposed)
        XCTAssertEqual(training.lifts, rows)
        try training.persistence.save(message: line)
        try training.commit(.delete(rows))
        chat = ChatStore(training: training, client: client)
        XCTAssertEqual(chat.messages.last?.status, .committed)
        XCTAssertTrue(training.lifts.isEmpty)
        chat.undo(try XCTUnwrap(chat.messages.last))
        XCTAssertEqual(training.lifts, rows)
    }

    func testOlderLoggingPreviewAndInterruptedLogRecoverWithoutConfirmation() async throws {
        try training.addExercise(name: "Bench", factorsBodyweight: false)
        let exercise = try XCTUnwrap(training.exercises.first)
        let turn = UUID().uuidString
        let prompt = ChatMessage(id: turn, role: .user, text: "Bench 155 5", createdAt: .now, awaitingReply: true)
        try training.persistence.save(message: prompt)
        let command = LogCommand(exerciseID: exercise.id, name: exercise.name, aliases: exercise.aliases,
                                 weight: 155, reps: 5, unit: .lb, bodyweightSnapshot: nil)
        let action = training.prepareLog(command, operationID: turn)
        var line = ChatMessage(id: UUID().uuidString, role: .assistant, text: "Log set?", createdAt: .now,
                               attachment: .preview, operationTurn: turn, action: action, status: .proposed)

        for status in [ChatMessage.Status.proposed, .pending] {
            line.status = status
            line.attachment = status == .proposed ? .preview : nil
            try training.persistence.save(message: line)
            chat = ChatStore(training: training, client: client)
            XCTAssertTrue(training.lifts.isEmpty)
            XCTAssertEqual(chat.messages.last?.attachment, .retry(turn))
        }

        try training.persistence.save(message: line)
        try training.commit(action)
        chat = ChatStore(training: training, client: client)
        XCTAssertEqual(chat.messages.last?.attachment, .record(turn, before: nil))
        chat.retry(turn)
        XCTAssertEqual(training.lifts.map(\.id), [turn])
    }

    func testWrongCorrectionAndStaleUndoCannotOverwriteANewerValue() async throws {
        try await logBench(155)
        let row = try XCTUnwrap(training.lifts.first)
        let card = try XCTUnwrap(chat.messages.last)
        call("update_set", ["set_id":row.id,"weight":6])
        try await send("I meant 6 reps")
        XCTAssertEqual(chat.messages.last?.status, .proposed)
        XCTAssertEqual(training.lifts, [row])
        chat.confirm(try XCTUnwrap(chat.messages.last?.id), accept: false)
        var newer = row
        newer.reps = 8
        try training.update(newer)
        chat.undo(card)
        XCTAssertEqual(training.lifts, [newer])
        XCTAssertNotNil(chat.error)
    }

    func testInvalidArgumentsAndFailedStreamNeverWrite() async throws {
        try await logBench(155)
        let row = try XCTUnwrap(training.lifts.first)
        call("update_set", ["set_id":row.id, "weight":true, "unit":"invalid"])
        stream([["type":"response.failed"]])
        try await send("Actually 165")
        XCTAssertEqual(training.lifts, [row])
        guard case .retry = chat.messages.last?.attachment else { return XCTFail("Missing Retry") }
    }

    func testLegacyCardAndLocalOnlyQuestion() async throws {
        try await logBench(155)
        let row = try XCTUnwrap(training.lifts.first)
        var legacy = try XCTUnwrap(chat.messages.last)
        legacy.action = nil
        legacy.status = nil
        try training.persistence.save(message: legacy)
        try training.persistence.save(message: ChatMessage(id: "local", role: .user, text: "private question", createdAt: .now))
        try training.persistence.save(message: ChatMessage(id: "answer", role: .assistant,
                                                         text: "Kept that on this phone. Old instructions", createdAt: .now))
        chat = ChatStore(training: training, client: client)
        let context = chat.context()
        XCTAssertEqual(context.references[row.id], row)
        XCTAssertFalse(context.input.contains { ($0["content"] as? String)?.contains("private question") == true })
    }
}
