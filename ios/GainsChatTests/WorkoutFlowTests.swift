import XCTest
import SwiftUI
import Metal
import GainsCore
@testable import GainsChat

@MainActor
final class WorkoutFlowTests: XCTestCase {
    private func library() -> TrainingStore {
        TrainingStore(persistence: PersistenceController(inMemory: true),
                      defaults: UserDefaults(suiteName: UUID().uuidString)!)
    }

    private func fixtureClient(_ replies: [[ChatClient.Item]]) -> ChatClient {
        var remaining = replies
        var client = ChatClient.offline()
        client.fixture = { _ in
            guard !remaining.isEmpty else { throw ChatClient.Failure.incomplete }
            return remaining.removeFirst()
        }
        return client
    }

    private func logCall(_ exercise: String, weight: Double, reps: Double, unit: String = "lb") throws -> [ChatClient.Item] {
        let fields: ChatClient.Item = ["exercise_id": exercise, "weight": weight, "reps": reps, "unit": unit]
        let args = String(decoding: try JSONSerialization.data(withJSONObject: fields), as: UTF8.self)
        return [["type": "function_call", "name": "log_set", "call_id": "fixture", "arguments": args]]
    }

    private func waitForReply(_ chat: ChatStore, timeout: Duration = .seconds(5)) async throws {
        let start = ContinuousClock.now
        while chat.activity != nil && start.duration(to: .now) < timeout {
            try await Task.sleep(for: .milliseconds(10))
        }
        XCTAssertNil(chat.activity)
    }

    private func approvePreview(_ chat: ChatStore) throws {
        let preview = try XCTUnwrap(chat.messages.last)
        let proposal = try XCTUnwrap(preview.status == .proposed ? preview : nil, "Expected a proposal. Got: \(preview.text)")
        chat.confirm(proposal.id, accept: true)
    }

    private func sendLive(_ text: String, to chat: ChatStore) async throws {
        chat.send(text)
        try await waitForReply(chat, timeout: .seconds(45))
        if case .retry(let turn) = chat.messages.last?.attachment {
            chat.retry(turn)
            try await waitForReply(chat, timeout: .seconds(45))
        }
        if case .retry = chat.messages.last?.attachment {
            XCTFail("Live request interrupted: \(chat.messages.last?.text ?? "")")
        }
    }

    func testComposerRespondsToTypingAndGenerationThenRests() async throws {
        var draft = ""
        func composer(generating: Bool) -> ComposerBar {
            ComposerBar(text: Binding(get: { draft }, set: { draft = $0 }),
                        busy: generating, add: {}, send: {}, stop: {})
        }
        let scene = try XCTUnwrap(UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }.first)
        let host = UIHostingController(rootView: composer(generating: false).fixedSize(horizontal: false, vertical: true))
        let window = UIWindow(windowScene: scene)
        window.rootViewController = host
        window.makeKeyAndVisible()
        defer { window.isHidden = true }
        host.view.layoutIfNeeded()

        func descendant<T>(of type: T.Type, in view: UIView) -> T? {
            if let match = view as? T { return match }
            for child in view.subviews {
                if let match = descendant(of: type, in: child) { return match }
            }
            return nil
        }
        let surface = try XCTUnwrap(descendant(of: VoiceSpectrumSurface.self, in: host.view))
        XCTAssertTrue(surface.isPaused)
        let editor = try XCTUnwrap(descendant(of: (any UITextInput).self, in: host.view))
        editor.insertText("b")
        try await Task.sleep(for: .milliseconds(140))
        XCTAssertEqual(draft, "b")
        XCTAssertEqual(surface.isPaused, UIAccessibility.isReduceMotionEnabled)
        try await Task.sleep(for: .milliseconds(1200))
        XCTAssertTrue(surface.isPaused)

        host.rootView = composer(generating: true).fixedSize(horizontal: false, vertical: true)
        try await Task.sleep(for: .milliseconds(1550))
        XCTAssertEqual(surface.isPaused, UIAccessibility.isReduceMotionEnabled)
        host.rootView = composer(generating: false).fixedSize(horizontal: false, vertical: true)
        try await Task.sleep(for: .milliseconds(500))
        XCTAssertTrue(surface.isPaused)
    }

    func testMonochromeCardSnapshotUploadsInDisplayOrder() throws {
        let device = try XCTUnwrap(MTLCreateSystemDefaultDevice())
        let renderer = ImageRenderer(content: VStack(spacing: 0) {
            Color.black.frame(width: 8, height: 4)
            Color.white.frame(width: 8, height: 4)
        })
        let image = try XCTUnwrap(renderer.cgImage)
        let texture = try XCTUnwrap(AsciiPulseSurface.makeContentTexture(from: image, device: device))
        XCTAssertEqual(texture.width, 8)
        XCTAssertEqual(texture.height, 8)
        var pixels = [UInt8](repeating: 0, count: 8 * 8 * 4)
        texture.getBytes(&pixels, bytesPerRow: 8 * 4, from: MTLRegionMake2D(0, 0, 8, 8), mipmapLevel: 0)
        XCTAssertEqual(Array(pixels.prefix(4)), [0, 0, 0, 255])
        XCTAssertEqual(Array(pixels.suffix(4)), [255, 255, 255, 255])
    }

    func testLoggedSetPersistsWithoutConfirmationAndResolvesAfterReload() async throws {
        let training = library()
        try training.addExercise(name: "Barbell Bench Press", factorsBodyweight: false)
        let bench = try XCTUnwrap(training.exercises.first)
        let chat = ChatStore(training: training, client: fixtureClient([try logCall(bench.id, weight: 155, reps: 5)]))
        chat.send("bp 155 5")
        try await waitForReply(chat)
        XCTAssertEqual(chat.messages.last?.status, .committed)
        let set = try XCTUnwrap(training.lifts.first)
        XCTAssertEqual(training.history(set.exerciseID).count, 1)
        let restored = ChatStore(training: training, client: .offline())
        guard case .record(let id, _) = restored.messages.last?.attachment else { return XCTFail("Card missing") }
        XCTAssertEqual(id, set.id)
        training.unit = .kg
        XCTAssertEqual(training.points(set.exerciseID, range: .max).first?.unit, .kg)
        training.formula = .brzycki
        XCTAssertEqual(training.points(set.exerciseID, range: .max).first?.estimatedOneRepMax,
                       set.estimate(unit: .kg, formula: .brzycki))
        let entry = try XCTUnwrap(restored.messages.last)
        restored.undo(entry)
        XCTAssertEqual(restored.pendingUndo?.id, entry.id)
        XCTAssertEqual(training.lifts, [set])
        restored.cancelPendingUndo()
        restored.confirmPendingUndo(entry.id)
        XCTAssertEqual(training.lifts, [set])
        restored.undo(entry)
        restored.confirmPendingUndo(entry.id)
        XCTAssertTrue(training.lifts.isEmpty)
    }

    func testMultipleCandidatesAndInlineBodyweightExercise() async throws {
        let training = library()
        try training.addExercise(name: "Barbell Bench Press", factorsBodyweight: false)
        let bench = try XCTUnwrap(training.exercises.first)
        let alternatives: [ChatClient.Item] = [["content": [["text": "Which top set should I keep?\nChoice: Bench 185 8\nChoice: Bench 185 7\nChoice: Bench 185 6"]]]]
        let chat = ChatStore(training: training, client: fixtureClient([alternatives, try logCall(bench.id, weight: 185, reps: 7)]))
        chat.send("Benched 185 for 8, 7, then 6.")
        try await waitForReply(chat)
        guard case .choices(let choices) = chat.messages.last?.attachment else { return XCTFail("Expected choices") }
        XCTAssertEqual(choices.count, 3)
        XCTAssertTrue(training.lifts.isEmpty)
        chat.send(choices[1])
        try await waitForReply(chat)
        XCTAssertEqual(training.lifts.first?.reps, 7)
        chat.openForm()
        chat.completeForm(id: try XCTUnwrap(chat.messages.last).id, name: "Weighted Dips", bodyweight: true)
        XCTAssertEqual(training.exercises.first { $0.name == "Weighted Dips" }?.factorsBodyweight, true)
    }

    func testRangeEditsAndBodyweightSnapshots() async throws {
        let training = library()
        try training.addExercise(name: "Pull Up", factorsBodyweight: true)
        try training.save(bodyweight: BodyweightReading(weight: 80, unit: .kg))
        let id = try XCTUnwrap(training.exercises.first?.id)
        let amounts: [Double] = [0, 10, -10]
        let chat = ChatStore(training: training, client: fixtureClient(try amounts.map { try logCall(id, weight: $0, reps: 5, unit: "kg") }))
        for amount in amounts {
            chat.send("Pull Up \(amount) kg × 5")
            try await waitForReply(chat)
        }
        XCTAssertEqual(training.history(id).count, 3)
        XCTAssertEqual(training.history(id).map(\.bodyweightSnapshot), [80, 80, 80])
        try training.save(bodyweight: BodyweightReading(weight: 90, unit: .kg))
        var oldest = try XCTUnwrap(training.history(id).last)
        oldest.performedAt = try XCTUnwrap(Calendar.current.date(byAdding: .month, value: -2, to: Date()))
        try training.update(oldest)
        XCTAssertEqual(training.points(id, range: .oneMonth).count, 2)
        XCTAssertEqual(training.points(id, range: .max).first?.id, oldest.id)
        training.unit = .kg
        XCTAssertEqual(training.suggested.map(\.id), [id])
        training.formula = .brzycki
        oldest.reps = 40
        try training.update(oldest)
        XCTAssertEqual(training.points(id, range: .max).count, 2)
        XCTAssertEqual(training.history(id).count, 3)
        XCTAssertEqual(training.history(id).last?.bodyweightSnapshot, 80)
    }

    func testExerciseImportRepairsMissingExerciseAndPreservesEditsOnRetry() throws {
        let store = library()
        let exercise = KnownExercise(id: "builtin:row", name: "Row", aliases: ["bb row"])
        let lift = LiftRecord(id: "first", exerciseID: exercise.id, exerciseName: exercise.name,
                              weight: 45, reps: 8, unit: .kg, performedAt: .now)
        var edited = lift
        edited.weight = 50
        try store.persistence.save(lift: edited)
        var second = lift
        second.id = "second"
        second.performedAt = lift.performedAt.addingTimeInterval(3600)
        let backup = ImportedLibrary(exercises: [exercise], lifts: [lift, second])
        let data = try ExerciseBackup.encode(backup, appVersion: "3.0.0", buildNumber: "1")
        let decoded = try ExerciseBackup.decode(data)

        let added = try store.importExercises(decoded)
        XCTAssertEqual(added.exercises, 1)
        XCTAssertEqual(added.lifts, 1)
        XCTAssertEqual(store.trends(matching: "bb row").count, 1)
        let repeated = try store.importExercises(decoded)
        XCTAssertEqual(repeated.exercises, 0)
        XCTAssertEqual(repeated.lifts, 0)
        XCTAssertEqual(store.history(exercise.id).map(\.weight), [45, 50])
    }

    func testProgressUsesRecordedLiftsAndMatchesTheDetailChart() throws {
        let training = library()
        let now = Date.now
        try training.addExercise(name: "Unused", factorsBodyweight: false)
        XCTAssertTrue(training.trends(matching: "").isEmpty)

        var bench = LogCommand(exerciseID: "bench", name: "Bench Press", aliases: ["bp"],
                               weight: 150, reps: 5, unit: .lb)
        var first = try training.apply(bench, date: now.addingTimeInterval(-86400))
        bench.weight = 160
        let latest = try training.apply(bench, date: now)
        let squat = LogCommand(exerciseID: "squat", name: "Squat", aliases: ["sq"],
                               weight: 200, reps: 5, unit: .lb)
        let oldDate = try XCTUnwrap(Calendar.current.date(byAdding: .month, value: -4, to: now))
        _ = try training.apply(squat, date: oldDate)

        let trends = training.trends(matching: "")
        XCTAssertEqual(trends.map(\.id), ["bench", "squat"])
        XCTAssertEqual(trends.first?.points, training.points("bench", range: .threeMonths))
        XCTAssertGreaterThan(try XCTUnwrap(trends.first?.difference), 0)
        XCTAssertEqual(trends.last?.points.count, 1)
        XCTAssertEqual(training.trends(matching: "sQu").first?.points.count, 1)

        first.weight = 170
        try training.update(first)
        training.unit = .kg
        training.formula = .brzycki
        let edited = try XCTUnwrap(training.trends(matching: "BP").first)
        XCTAssertEqual(edited.points, training.points("bench", range: .max))
        XCTAssertLessThan(try XCTUnwrap(edited.difference), 0)
        try training.delete(latest)
        XCTAssertNil(training.trends(matching: "bp").first?.difference)
        try training.delete(first)
        XCTAssertTrue(training.trends(matching: "bp").isEmpty)
    }

    func testHistoryIndexAndChatAnalysisTrackChanges() throws {
        let training = library()
        var command = LogCommand(exerciseID: "bench", name: "Bench", aliases: ["bp"],
                                 weight: 100, reps: 5, unit: .lb)
        var prior = try training.apply(command, date: .now.addingTimeInterval(-86400))
        command.weight = 120
        let latest = try training.apply(command)
        XCTAssertEqual(training.lift(id: latest.id), latest)
        XCTAssertTrue(training.analysis(for: latest).isAllTimePR)
        XCTAssertGreaterThan(try XCTUnwrap(training.movement(for: "bench")), 0)

        prior.weight = 130
        try training.update(prior)
        XCTAssertEqual(training.lift(id: prior.id), prior)
        XCTAssertFalse(training.analysis(for: latest).isAllTimePR)
        XCTAssertLessThan(try XCTUnwrap(training.movement(for: "bench")), 0)
        training.unit = .kg
        XCTAssertEqual(training.analysis(for: latest).unit, .kg)
        training.formula = .brzycki
        XCTAssertEqual(training.analysis(for: latest).formula, .brzycki)

        try training.delete(prior)
        XCTAssertNil(training.lift(id: prior.id))
        XCTAssertEqual(training.analysis(for: latest).records, [latest])
        XCTAssertNil(training.movement(for: "bench"))
        training.reload()
        XCTAssertEqual(training.history("bench").map(\.id), [latest.id])
    }

    func testProgressPreviewUsesLastFiveSessionsInPerformanceOrder() throws {
        let training = library()
        let now = Date.now
        for index in [4, 0, 3, 1, 5, 2] {
            let bench = LogCommand(exerciseID: "bench", name: "Bench Press", aliases: [],
                                   weight: Double(100 + index), reps: 5, unit: .lb)
            _ = try training.apply(bench, date: now.addingTimeInterval(Double(index - 5) * 86400))
        }
        let trend = try XCTUnwrap(training.trends(matching: "").first)
        let all = training.points("bench", range: .max)
        XCTAssertEqual(all.count, 6)
        XCTAssertEqual(trend.points, Array(all.suffix(5)))
        XCTAssertEqual(trend.difference, all[5].estimatedOneRepMax - all[1].estimatedOneRepMax)
    }

    func testSameDayEntriesKeepTheirOrderAfterEditsAndReload() throws {
        let training = library()
        let day = try XCTUnwrap(WorkoutDay.parse("2026-12-12"))
        let bench = LogCommand(exerciseID: "bench", name: "Bench Press", aliases: [],
                               weight: 150, reps: 5, unit: .lb)
        var first = try training.apply(bench, operationID: "z", date: day)
        let second = try training.apply(bench, operationID: "a", date: day)
        var moved = try training.apply(bench, operationID: "b", date: XCTUnwrap(WorkoutDay.parse("2026-12-11")))
        moved.performedAt = day
        try training.edit(moved)
        first.weight = 145
        try training.edit(first)
        training.reload()

        let points = training.points("bench", range: .max)
        XCTAssertEqual(points.map(\.id), [first.id, second.id, moved.id])
        XCTAssertEqual(points.map(\.dayNumber), [1, 2, 3])
        XCTAssertEqual(training.history("bench").map(\.id), [moved.id, second.id, first.id])
        XCTAssertEqual(training.analysis(for: second).records.map(\.id), [first.id, second.id])
        try training.delete(second)
        XCTAssertEqual(training.points("bench", range: .max).map(\.dayNumber), [1, 2])
    }

    func testCalendarDayRangesAndLegacyDateInput() throws {
        let first = try XCTUnwrap(WorkoutDay.parse("2026-12-05"))
        let now = try XCTUnwrap(WorkoutDay.parse("2026-12-12")).addingTimeInterval(3600)
        XCTAssertTrue(ChartRange.oneWeek.contains(first, now: now))
        XCTAssertFalse(ChartRange.oneWeek.contains(first.addingTimeInterval(-1), now: now))
        XCTAssertEqual(WorkoutDay.parse("2026-12-05T01:00:00Z"), first)
        XCTAssertEqual(WorkoutDay.string(first), "2026-12-05")
    }

    func testBodyweightReadingsAccumulateAndReload() throws {
        let training = library()
        let earlier = Date(timeIntervalSince1970: 1_700_000_000)
        let later = Date(timeIntervalSince1970: 1_700_086_400)
        try training.save(bodyweight: BodyweightReading(weight: 180, unit: .lb), at: earlier)
        try training.save(bodyweight: BodyweightReading(weight: 182, unit: .lb), at: later)
        XCTAssertEqual(training.bodyweight?.weight, 182)
        XCTAssertEqual(training.bodyweightSamples.map(\.weight), [180, 182])
        let restored = TrainingStore(persistence: training.persistence, defaults: training.defaults)
        XCTAssertEqual(restored.bodyweightSamples.map(\.id), training.bodyweightSamples.map(\.id))
        try restored.deleteAll()
        XCTAssertTrue(restored.bodyweightSamples.isEmpty)
        XCTAssertNil(restored.bodyweight)
    }

    func testBodyweightSamplesCanBeEditedAndDeleted() throws {
        let training = library()
        let earlier = Date(timeIntervalSince1970: 1_700_000_000)
        let later = Date(timeIntervalSince1970: 1_700_086_400)
        try training.save(bodyweight: BodyweightReading(weight: 180, unit: .lb), at: earlier)
        try training.save(bodyweight: BodyweightReading(weight: 1850, unit: .lb), at: later)
        XCTAssertEqual(training.bodyweight?.weight, 1850)

        var bad = try XCTUnwrap(training.bodyweightSamples.last)
        bad.weight = 185
        try training.updateBodyweightSample(bad)
        XCTAssertEqual(training.bodyweight?.weight, 185)

        try training.deleteBodyweightSample(id: bad.id)
        XCTAssertEqual(training.bodyweightSamples.count, 1)
        XCTAssertEqual(training.bodyweight?.weight, 180)

        let remaining = try XCTUnwrap(training.bodyweightSamples.first)
        try training.deleteBodyweightSample(id: remaining.id)
        XCTAssertTrue(training.bodyweightSamples.isEmpty)
        XCTAssertNil(training.bodyweight)
    }

    func testExerciseRenameAndAliasUpdate() throws {
        let training = library()
        let bench = LogCommand(exerciseID: "bench", name: "Barbell Bench Press", aliases: ["bp"],
                               weight: 185, reps: 5, unit: .lb)
        _ = try training.apply(bench)
        try training.updateExercise(id: "bench", name: "Flat Bench", aliases: ["bp", "flat", " BP "], factorsBodyweight: true)
        let updated = try XCTUnwrap(training.exercises.first { $0.id == "bench" })
        XCTAssertEqual(updated.name, "Flat Bench")
        XCTAssertEqual(updated.aliases, ["bp", "flat"])
        XCTAssertTrue(updated.factorsBodyweight)
        XCTAssertEqual(training.lifts.first?.exerciseName, "Flat Bench")
    }

    func testAskingAboutALiftDoesNotSaveASet() {
        let training = library()
        let chat = ChatStore(training: training, client: .offline())
        XCTAssertTrue(chat.ask("Barbell Bench Press: 155 5"))
        XCTAssertTrue(training.lifts.isEmpty)
        XCTAssertEqual(chat.activity, "Working…")
        XCTAssertFalse(chat.ask("another question"))
    }

    func testFirstQuestionStartsImmediatelyAndOffersRetryOffline() async throws {
        let training = library()
        let chat = ChatStore(training: training, client: .offline())
        chat.send("what is my bench progress?")
        XCTAssertEqual(chat.activity, "Working…")
        XCTAssertTrue(training.lifts.isEmpty)
        for _ in 0..<100 where chat.activity != nil {
            try await Task.sleep(for: .milliseconds(10))
        }
        guard case .retry(let turn) = chat.messages.last?.attachment else { return XCTFail("Expected retry") }
        XCTAssertEqual(turn, chat.messages.first?.id)
    }

    func testInterruptedStreamCanRetryWithoutDuplicatingASet() async throws {
        let training = library()
        try training.addExercise(name: "Bench", factorsBodyweight: false)
        let exerciseID = try XCTUnwrap(training.exercises.first?.id)
        let configuration = URLSessionConfiguration.ephemeral
        configuration.protocolClasses = [InterruptedStream.self]
        let client = ChatClient(endpoint: URL(string: "https://simulator.invalid/chat")!,
                                token: { exerciseID }, session: URLSession(configuration: configuration))
        let chat = ChatStore(training: training, client: client)
        chat.send("Please add a bench top set of 155 lb for five reps")
        func waitForReply() async throws {
            let start = ContinuousClock.now
            while chat.activity != nil && start.duration(to: .now) < .seconds(5) {
                try await Task.sleep(for: .milliseconds(10))
            }
            XCTAssertNil(chat.activity)
        }
        try await waitForReply()
        XCTAssertTrue(training.lifts.isEmpty)
        guard case .retry(let turn) = chat.messages.last?.attachment else { return XCTFail("Expected retry") }
        chat.retry(turn)
        try await waitForReply()
        XCTAssertEqual(chat.messages.last?.attachment, .record(turn, before: nil))
        chat.retry(turn)
        XCTAssertEqual(training.history(exerciseID).map(\.id), [turn])
    }

    func testLiveAcknowledgementAndGroupedRemoval() async throws {
        guard ProcessInfo.processInfo.environment["GAINS_LIVE_TEST"] == "1" else {
            throw XCTSkip("Opt-in live Firebase benchmark")
        }
        let training = library()
        try training.addExercise(name: "Barbell Bench Press", factorsBodyweight: false)
        let chat = ChatStore(training: training)
        func send(_ text: String) async throws {
            try await sendLive(text, to: chat)
        }
        try await send("Bench 225 5")
        let first = try XCTUnwrap(training.lifts.first)
        try await send("Kewl")
        XCTAssertEqual(training.lifts, [first])
        XCTAssertNotEqual(chat.messages.last?.status, .proposed)
        try await send("Bro when did I say to log?")
        XCTAssertEqual(training.lifts, [first])
        XCTAssertNotEqual(chat.messages.last?.status, .proposed)
        // Deliberately supply the second record absent from the fixed conversation.
        try await send("Bench 225 5")
        let rows = training.lifts
        XCTAssertEqual(rows.count, 2)
        try await send("Ninja delete both of those entries.")
        XCTAssertEqual(training.lifts, rows)
        let preview = try XCTUnwrap(chat.messages.last)
        guard preview.status == .proposed else { return XCTFail("Expected a group proposal. Got: \(preview.text)") }
        XCTAssertEqual(Set(preview.action?.before.map(\.id) ?? []), Set(rows.map(\.id)))
        chat.confirm(preview.id, accept: true)
        XCTAssertTrue(training.lifts.isEmpty)
        try await send("Can you roll that last change back?")
        XCTAssertTrue(training.lifts.isEmpty)
        chat.confirmPendingUndo(try XCTUnwrap(chat.pendingUndo?.id))
        XCTAssertEqual(training.lifts, rows)
        try await send("Ninja delete my last record")
        XCTAssertEqual(training.lifts, rows)
        XCTAssertEqual(chat.messages.last?.action, .delete([try XCTUnwrap(rows.last)]))
    }

    func testProductionStreamingWithSyntheticRecords() async throws {
        guard ProcessInfo.processInfo.environment["GAINS_LIVE_TEST"] == "1" else {
            throw XCTSkip("Opt-in live Firebase benchmark")
        }
        let training = library()
        try training.addExercise(name: "Barbell Bench Press", factorsBodyweight: false)
        let chat = ChatStore(training: training)
        try await sendLive("bp 155 5", to: chat)
        let set = try XCTUnwrap(training.lifts.first)
        let corrected = ChatStore(training: training)
        for (prompt, expected) in [("Actually, that bench top set was 165 lb. Please correct it.", "correction"),
                                   ("Show my bench history.", "history"),
                                   ("How is my bench progressing over the last month?", "progress")] {
            let start = ContinuousClock.now
            try await sendLive(prompt, to: corrected)
            let duration = start.duration(to: .now)
            print("GainsChat live benchmark", expected, duration)
            let messages = corrected.messages
            switch expected {
            case "correction":
                XCTAssertEqual(training.lifts.first?.weight, 155)
                try approvePreview(corrected)
                XCTAssertEqual(training.lifts.count, 1)
                XCTAssertEqual(training.lifts.first?.id, set.id)
                XCTAssertEqual(training.lifts.first?.weight, 165)
            case "history":
                XCTAssertTrue(messages.contains { if case .history(_, let ids) = $0.attachment { return ids == [set.id] }; return false })
            default:
                XCTAssertTrue(messages.contains { if case .progress(let id, _) = $0.attachment { return id == set.exerciseID }; return false })
            }
        }
    }

    func testProductionResolvesExerciseCreationAndBodyweight() async throws {
        guard ProcessInfo.processInfo.environment["GAINS_LIVE_TEST"] == "1" else {
            throw XCTSkip("Opt-in live Firebase benchmark")
        }
        let training = library()
        let chat = ChatStore(training: training)
        chat.send("I'd like to add a new exercise called Harbor Press and record 155 lb for five reps on it.")
        let start = ContinuousClock.now
        while chat.activity != nil && chat.activity != "Waiting for exercise details…" && start.duration(to: .now) < .seconds(45) {
            try await Task.sleep(for: .milliseconds(50))
        }
        let form = try XCTUnwrap(chat.messages.last)
        guard case .form(let name, let factors) = form.attachment else {
            return XCTFail("Expected an exercise form. Got \(form.text)")
        }
        XCTAssertTrue(training.exercises.isEmpty)
        chat.completeForm(id: form.id, name: name, bodyweight: factors)
        try await waitForReply(chat, timeout: .seconds(45))
        let exercise = try XCTUnwrap(training.exercises.first)
        let logged = try XCTUnwrap(training.lifts.first)
        XCTAssertEqual(logged.exerciseID, exercise.id)
        XCTAssertEqual(logged.weight, 155)
        XCTAssertEqual(logged.reps, 5)

        try await sendLive("Put down 180 pounds for my weigh-in.", to: chat)
        XCTAssertTrue(training.bodyweightSamples.isEmpty)
        try approvePreview(chat)
        XCTAssertEqual(training.bodyweightSamples.map(\.weight), [180])
    }
}

// Each exercise gets an interrupted stream followed by one logging call on Retry.
private final class InterruptedStream: URLProtocol, @unchecked Sendable {
    private static let lock = NSLock()
    nonisolated(unsafe) private static var requests: [String: Int] = [:]

    override class func canInit(with request: URLRequest) -> Bool { true }
    override class func canonicalRequest(for request: URLRequest) -> URLRequest { request }
    override func stopLoading() {}

    override func startLoading() {
        let exercise = request.value(forHTTPHeaderField: "X-Firebase-AppCheck") ?? ""
        let count = Self.lock.withLock {
            Self.requests[exercise, default: 0] += 1
            return Self.requests[exercise]!
        }
        let response = HTTPURLResponse(url: request.url!, statusCode: 200, httpVersion: nil,
                                       headerFields: ["Content-Type": "text/event-stream"])!
        client?.urlProtocol(self, didReceive: response, cacheStoragePolicy: .notAllowed)
        var output: [[String: Any]] = []
        if count == 2 {
            let args: [String: Any] = ["exercise_id": exercise, "weight": 155, "reps": 5, "unit": "lb"]
            let arguments = String(decoding: try! JSONSerialization.data(withJSONObject: args), as: UTF8.self)
            output = [["type": "function_call", "name": "log_set", "arguments": arguments, "call_id": "test"]]
        }
        if count == 2 || count > 3 {
            let event: [String: Any] = ["type": "response.completed", "response": ["output": output]]
            let json = String(decoding: try! JSONSerialization.data(withJSONObject: event), as: UTF8.self)
            client?.urlProtocol(self, didLoad: Data(("data: " + json + "\n\n").utf8))
        }
        client?.urlProtocolDidFinishLoading(self)
    }
}
