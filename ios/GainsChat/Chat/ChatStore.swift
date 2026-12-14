import Foundation
import GainsCore

@MainActor
final class ChatStore: ObservableObject {
    @Published private(set) var messages: [ChatMessage]
    @Published private(set) var activity: String?
    @Published private(set) var pendingUndo: ChatMessage?
    private var freshRecordIDs: Set<String> = []
    private var summaryTasks: [String: Task<Void, Never>] = [:]
    @Published var error: String?
    private let training: TrainingStore
    private let client: ChatClient
    private let appCheck: AppCheckController
    private var localOnlyMessageIDs: Set<String> = []
    private var started = ContinuousClock.now
    private func mark(_ event: String) {
        #if DEBUG
        let elapsed = started.duration(to: .now)
        print("GainsChat latency", event, elapsed)
        #endif
    }
    private var task: Task<Void, Never>?
    private var stopRequested = false
    private var waitingFormID: String?
    private var waitingTurn: String?
    private var formReply: CheckedContinuation<String, Never>?
    private var undoNoticeID: String?

    init(training: TrainingStore, client: ChatClient = .live(), appCheck: AppCheckController = .shared) {
        self.training = training
        self.client = client
        self.appCheck = appCheck
        messages = training.persistence.loadMessages()
        // Older builds promised to keep these questions local. Drop the obsolete Settings instructions.
        for index in messages.indices where messages[index].role == .assistant
            && messages[index].text.hasPrefix("Kept that on this phone. ") {
            messages[index].text = "Kept that on this phone."
            localOnlyMessageIDs.insert(messages[index].id)
            if index > 0, messages[index - 1].role == .user {
                localOnlyMessageIDs.insert(messages[index - 1].id)
            }
        }
        for message in messages {
            if let action = message.action, message.status == .pending || message.status == .undoing {
                let undoing = message.status == .undoing
                if training.persistence.isOpen && action.matches(training, applied: !undoing) {
                    finish(message.id, action, undone: undoing)
                } else if undoing && action.matches(training, applied: true) {
                    finish(message.id, action, undone: false)
                } else if !undoing, training.persistence.isOpen, action.matches(training, applied: false),
                          message.id == messages.last?.id, message.operationTurn != nil {
                    if case .log = action {
                        recoverUnsavedLog(message)
                    } else {
                        change(message.id) {
                            $0.status = .proposed
                            $0.attachment = .preview
                            $0.text = "This change was interrupted. Apply it now?"
                        }
                    }
                } else {
                    change(message.id) {
                        $0.status = .failed
                        $0.attachment = nil
                        $0.text = "Change interrupted. Check your log before trying again."
                    }
                }
            } else if message.status == .proposed, case .log = message.action {
                recoverUnsavedLog(message)
            } else if case .form = message.attachment, message.operationTurn != nil {
                change(message.id) { $0.attachment = nil; $0.text = "Exercise creation interrupted." }
            }
        }
        if let last = messages.last, last.role == .user, let saved = training.lifts.first(where: { $0.id == last.id }) {
            append(.assistant, "", .record(saved.id, before: nil), operation: last.id)
            change(last.id) { $0.awaitingReply = false }
        } else if let turn = messages.last(where: { $0.role == .user }),
                  turn.awaitingReply == true || messages.last?.role == .user {
            change(turn.id) { $0.awaitingReply = false }
            if messages.last?.status != .proposed, messages.last?.status != .failed, messages.last?.attachment != .retry(turn.id) {
                append(.assistant, interruptedText(turn.id), .retry(turn.id))
            }
        }
    }

    private func recoverUnsavedLog(_ message: ChatMessage) {
        let turn = message.operationTurn
        let canRetry = message.id == messages.last?.id && turn == messages.last(where: { $0.role == .user })?.id
        change(message.id) {
            $0.status = .cancelled
            $0.action = nil
            $0.attachment = canRetry ? turn.map(ChatMessage.Attachment.retry) : nil
            $0.text = "This set wasn’t saved."
        }
    }

    func erase() async throws {
        task?.cancel()
        cancelSummaries()
        finishForm("Cancelled")
        try training.deleteAll()
        messages = []
        pendingUndo = nil
        undoNoticeID = nil
        localOnlyMessageIDs.removeAll()
        await training.persistence.deleteCloudZone()
    }

    @discardableResult
    private func append(_ role: ChatMessage.Role, _ text: String, _ attachment: ChatMessage.Attachment? = nil, operation: String? = nil, readOnly: Bool? = nil) -> String {
        let message = ChatMessage(id: UUID().uuidString, role: role, text: text, createdAt: .now, attachment: attachment, operationTurn: operation, readOnly: readOnly)
        messages.append(message)
        persist(message)
        return message.id
    }

    func consumeReveal(_ id: String) -> Bool {
        freshRecordIDs.remove(id) != nil
    }

    private func finish(_ id: String, _ action: WorkoutChange, undone: Bool) {
        change(id) {
            $0.status = undone ? .undone : .committed
            $0.text = undone ? "Change undone." : action.receipt.0
            if !undone, case .bodyweight(let sample, let previous) = action {
                let series = [previous, sample].compactMap { $0 }.map {
                    SeriesValue(date: $0.recordedAt, value: $0.value(in: training.unit))
                }
                let value = sample.value(in: training.unit).formatted(.number.precision(.fractionLength(0...1)))
                $0.text = "Bodyweight saved at \(value) \(training.unit.label)."
                if let comparison = SeriesSummary.make(values: series)?.changeSentence(
                    unitLabel: training.unit.label, comparedWith: "the previous reading") {
                    $0.text += " " + comparison
                }
            }
            $0.attachment = undone ? nil : action.receipt.1
            $0.insight = nil
        }
    }

    /// The local line is a write-ahead record. Its ID stays stable across approval and Undo.
    @discardableResult
    private func apply(_ action: WorkoutChange, turn: String, preview: Bool = false, replacing id: String? = nil,
                       undo: Bool = false, confirmed: Bool = false) throws -> Bool {
        let requiresApproval = action.removesRecords(undo: undo) && !confirmed
        if undo && requiresApproval {
            guard let original = messages.first(where: { $0.id == id }), action.matches(training, applied: true) else {
                throw StoreError.staleChange
            }
            pendingUndo = original
            return false
        }
        let preview = preview || requiresApproval
        var line = id.flatMap { key in messages.first { $0.id == key } }
            ?? ChatMessage(id: UUID().uuidString, role: .assistant, text: "", createdAt: .now)
        line.action = action
        line.operationTurn = turn
        line.status = preview ? .proposed : (undo ? .undoing : .pending)
        line.attachment = preview ? .preview : nil
        line.text = preview ? "\(action.title)?" : ""
        try training.persistence.save(message: line)
        if let i = messages.firstIndex(where: { $0.id == line.id }) { messages[i] = line }
        else { messages.append(line) }
        guard !preview else { return false }
        do {
            try training.commit(action, undo: undo)
        } catch {
            if undo {
                finish(line.id, action, undone: false)
            } else {
                change(line.id) {
                    $0.status = .failed
                    $0.text = (error as? StoreError) == .staleChange
                        ? "The records changed. Check your log and select them again."
                        : "Couldn’t save the change. Your records were left unchanged."
                }
            }
            throw error
        }
        finish(line.id, action, undone: undo)
        mark(undo ? "undone" : "committed")
        if !undo, let set = action.after.first {
            freshRecordIDs.insert(line.id)
            summarize(set, messageID: line.id)
        }
        return true
    }

    func confirm(_ id: String, accept: Bool) {
        guard activity == nil, let message = messages.last, message.id == id,
              message.status == .proposed, let action = message.action, let turn = message.operationTurn else { return }
        guard accept else {
            change(id) { $0.status = .cancelled; $0.attachment = nil; $0.text = "Change cancelled." }
            return
        }
        do { try apply(action, turn: turn, replacing: id, confirmed: true) }
        catch { self.error = "Couldn’t apply the selected change." }
    }

    func edit(_ set: LiftRecord, messageID: String) throws {
        let saved = try training.edit(set)
        summarize(saved, messageID: messageID)
    }

    private func cancelSummaries() {
        for task in summaryTasks.values { task.cancel() }
        summaryTasks.removeAll()
    }

    private func summarize(_ set: LiftRecord, messageID: String) {
        summaryTasks.removeValue(forKey: messageID)?.cancel()
        let analysis = training.analysis(for: set)
        guard analysis.records.count > 1, appCheck.prepare() else { return }
        summaryTasks[messageID] = Task {
            defer {
                if !Task.isCancelled { summaryTasks[messageID] = nil }
            }
            guard let text = try? await client.summarize(analysis), !Task.isCancelled,
                  let current = training.lifts.first(where: { $0.id == set.id }),
                  training.analysis(for: current) == analysis else { return }
            change(messageID) { $0.insight = .init(text: text, inputDigest: analysis.inputDigest) }
        }
    }

    private func persist(_ message: ChatMessage) {
        do { try training.persistence.save(message: message) }
        catch { self.error = "Conversation could not be saved." }
    }

    private func change(_ id: String, _ body: (inout ChatMessage) -> Void) {
        guard let i = messages.firstIndex(where: { $0.id == id }) else { return }
        body(&messages[i])
        persist(messages[i])
    }

    func openForm() {
        guard activity == nil else { return }
        append(.assistant, "", .form("", false))
    }

    private func finishForm(_ result: String) {
        formReply?.resume(returning: result)
        formReply = nil
        waitingFormID = nil
        waitingTurn = nil
    }

    func completeForm(id: String, name: String?, bodyweight: Bool) {
        guard let form = messages.first(where: { $0.id == id }), case .form = form.attachment,
              form.operationTurn == nil || waitingFormID == id else { return }
        guard let name else {
            change(id) { $0.attachment = nil; $0.text = "Exercise creation cancelled."; $0.status = .cancelled }
            if waitingFormID == id { finishForm("") }
            return
        }
        do {
            let trimmed = name.trimmingCharacters(in: .whitespacesAndNewlines)
            guard !trimmed.isEmpty else { return }
            let exercise: KnownExercise
            if let existing = training.exercises.first(where: { $0.name.caseInsensitiveCompare(trimmed) == .orderedSame }) {
                exercise = existing
                change(id) { $0.attachment = .exercise(existing.id); $0.text = existing.name }
            } else {
                exercise = KnownExercise(id: UUID().uuidString, name: trimmed,
                                         aliases: [trimmed.lowercased()], factorsBodyweight: bodyweight)
                try apply(.exercise(exercise), turn: waitingTurn ?? id, replacing: id)
            }
            if waitingFormID == id { finishForm("Available exercise: \(exercise.name), id \(exercise.id)") }
        } catch {
            self.error = "Couldn’t save this exercise."
            if waitingFormID == id { finishForm("") }
        }
    }

    @discardableResult
    func undo(_ message: ChatMessage) -> Bool {
        performUndo(message, confirmed: false)
    }

    func cancelPendingUndo() {
        if pendingUndo != nil { pendingUndo = nil }
        if let notice = undoNoticeID {
            undoNoticeID = nil
            change(notice) { $0.text = "Undo cancelled." }
        }
    }

    func confirmPendingUndo(_ id: String) {
        guard let pending = pendingUndo, pending.id == id else { return }
        pendingUndo = nil
        let notice = undoNoticeID
        undoNoticeID = nil
        let current = messages.first { $0.id == id && $0.status == .committed && $0.action == pending.action }
        let undone = current.map { performUndo($0, confirmed: true) } ?? false
        if let notice {
            change(notice) { $0.text = undone ? "Change undone." : "Couldn’t undo that change. Check your log." }
        }
    }

    @discardableResult
    private func performUndo(_ message: ChatMessage, confirmed: Bool) -> Bool {
        guard activity == nil, messages.contains(message) else { return false }
        let action: WorkoutChange
        if let saved = message.action, message.status == .committed {
            action = saved
        } else if case .deleted(let old) = message.attachment {
            action = .delete([old])
        } else if case .record(let id, let before) = message.attachment,
                  let current = training.lifts.first(where: { $0.id == id }) {
            // Legacy cards lack an after-snapshot. Show the exact reversal for approval.
            let reversal: WorkoutChange = before.map { .edit(before: current, after: $0) } ?? .delete([current])
            do { try apply(reversal, turn: message.id, preview: true) }
            catch { self.error = "Couldn’t prepare the change." }
            return false
        } else {
            self.error = "This older card can’t be safely undone. Check your log."
            return false
        }
        do {
            guard try apply(action, turn: message.operationTurn ?? message.id, replacing: message.id,
                            undo: true, confirmed: confirmed) else { return false }
            summaryTasks.removeValue(forKey: message.id)?.cancel()
            return true
        } catch {
            self.error = "The records changed or couldn’t be restored. Check your log."
            return false
        }
    }

    func send(_ raw: String) {
        submit(raw)
    }

    @discardableResult
    private func submit(_ raw: String, readOnly: Bool? = nil) -> Bool {
        guard activity == nil, !raw.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else { return false }
        if let last = messages.last, last.status == .proposed {
            confirm(last.id, accept: false)
        }
        startOnline(append(.user, raw, readOnly: readOnly))
        return true
    }

    func retry(_ turn: String) {
        guard activity == nil, messages.last?.attachment == .retry(turn), messages.last(where: { $0.role == .user })?.id == turn else { return }
        startOnline(turn)
    }

    /// The exercise log's Ask field is a read-only entry point.
    @discardableResult
    func ask(_ raw: String) -> Bool {
        submit(raw, readOnly: true)
    }

    func stop() {
        guard activity != nil else { return }
        stopRequested = true
        task?.cancel()
        if let waitingFormID { completeForm(id: waitingFormID, name: nil, bodyweight: false) }
    }

    private func startOnline(_ turn: String) {
        cancelPendingUndo()
        guard appCheck.prepare() else {
            append(.assistant, "Online chat needs Firebase configuration.")
            return
        }
        started = .now
        stopRequested = false
        change(turn) { $0.awaitingReply = true }
        activity = "Working…"
        mark("pending")
        task = Task {
            defer {
                change(turn) { $0.awaitingReply = false }
                let stopped = stopRequested
                stopRequested = false
                activity = nil
                if stopped, messages.last?.role == .user {
                    append(.assistant, "Stopped.")
                }
            }
            do { try await run(turn) }
            catch {
                if !Task.isCancelled {
                    if error is StoreError || messages.last?.status == .failed {
                        self.error = "Couldn’t save the change. Check your log."
                        return
                    }
                    let failure = error as? ChatClient.Failure
                    mark(failure?.rawValue ?? "transport-error")
                    let text: String
                    switch failure {
                    case .oversized: text = "This request is too long. Try a shorter message."
                    case .loopLimit: text = "I couldn't finish the lookup. Try a more specific request."
                    case .malformed: text = "The assistant sent an invalid response."
                    case .incomplete: text = "The assistant’s reply was cut short."
                    case .provider: text = "The assistant is temporarily unavailable."
                    case nil: text = interruptedText(turn)
                    }
                    let saved = completed(turn) && failure != nil ? " Your change was saved." : ""
                    append(.assistant, text + saved, failure == .oversized || failure == .loopLimit ? nil : .retry(turn))
                }
            }
        }
    }

    private func completed(_ turn: String) -> Bool {
        messages.contains {
            guard $0.operationTurn == turn else { return false }
            if case .exercise = $0.attachment { return false }
            return $0.status == .committed || $0.status == .undone || ($0.status == nil && $0.attachment != nil)
        }
    }

    private func interruptedText(_ turn: String) -> String {
        completed(turn) ? "Change saved. The reply was interrupted." : "The assistant connection was interrupted."
    }

    func context() -> ChatContext {
        ChatContext(messages: messages, localOnly: localOnlyMessageIDs, training: training)
    }

    private func run(_ turn: String) async throws {
        guard let request = messages.first(where: { $0.id == turn }) else { return }
        let context = context()
        var references = context.references
        var input = context.input
        var created = messages.contains { line in
            if case .exercise = line.attachment { return line.operationTurn == turn }
            return false
        }
        var calls = Set<String>()
        var lastIssue: String?
        var presented = false
        for _ in 0..<8 {
            try Task.checkCancellation()
            let finished = completed(turn)
            let mode: WorkoutTool.Mode = request.readOnly == true || finished ? .read : (created ? .afterCreate : .full)
            var draft: String?
            // Streaming drafts are transient. Only a terminal response can enter future context.
            defer {
                if let draft { messages.removeAll { $0.id == draft } }
            }
            let output = try await client.stream(input: input, unit: training.unit.rawValue, mode: mode) { type, item in
                if type == "response.output_item.added", let call = item["item"] as? ChatClient.Item,
                   let name = call["name"] as? String, let tool = WorkoutTool(rawValue: name) {
                    self.activity = tool.activity
                }
                if type == "response.output_text.delta", let delta = item["delta"] as? String {
                    if draft == nil {
                        self.mark("first-text")
                        let id = UUID().uuidString
                        draft = id
                        self.messages.append(ChatMessage(id: id, role: .assistant, text: "", createdAt: .now))
                    }
                    if let i = self.messages.lastIndex(where: { $0.id == draft }) { self.messages[i].text += delta }
                }
            }
            try Task.checkCancellation()
            let functions = output.filter { $0["type"] as? String == "function_call" }
            if functions.isEmpty {
                let final = output.compactMap { $0["content"] as? [ChatClient.Item] }.flatMap { $0 }
                    .compactMap { $0["text"] as? String ?? $0["refusal"] as? String }.joined(separator: "\n")
                let text = final.isEmpty ? messages.last(where: { $0.id == draft })?.text ?? "" : final
                if !text.isEmpty {
                    let lines = text.components(separatedBy: "\n")
                    let choices = lines.filter { $0.hasPrefix("Choice: ") }.map { String($0.dropFirst(8)) }
                    let visible = lines.filter { !$0.hasPrefix("Choice: ") }.joined(separator: "\n")
                        .trimmingCharacters(in: .whitespacesAndNewlines)
                    let message = ChatMessage(id: draft ?? UUID().uuidString, role: .assistant, text: visible,
                                              createdAt: .now, attachment: choices.isEmpty ? nil : .choices(choices))
                    if let i = messages.firstIndex(where: { $0.id == draft }) { messages[i] = message }
                    else { messages.append(message) }
                    persist(message)
                    draft = nil
                } else if let lastIssue { append(.assistant, lastIssue) }
                else if !finished && !presented && !created { throw ChatClient.Failure.incomplete }
                mark("complete")
                return
            }
            guard functions.count == 1, let call = functions.first,
                  let name = call["name"] as? String, let tool = WorkoutTool(rawValue: name),
                  let callID = call["call_id"] as? String, !callID.isEmpty, calls.insert(callID).inserted,
                  let args = call["arguments"] as? String else { throw ChatClient.Failure.malformed }
            guard mode.tools.contains(tool) else {
                mark("blocked " + tool.rawValue)
                append(.assistant, finished ? "Your change was saved." : "This view can look up workouts. Open Chat to propose a change.")
                return
            }
            mark("tool-ready \(tool.rawValue)")
            let result: WorkoutTool.Result
            if let fields = try? WorkoutTool.Arguments.parse(args) {
                result = try await execute(tool, fields, turn: turn, references: &references, created: created)
            } else {
                result = .init("invalid", "Invalid tool arguments. Check the parameter types and units.")
            }
            mark("\(name) \(result.status)")
            if result.stop { return }
            if tool == .create && result.status == "available" { created = true }
            if result.status == "displayed" { presented = true }
            lastIssue = ["invalid", "missing"].contains(result.status) ? result.detail : nil
            input += output
            input.append(["type":"function_call_output", "call_id":callID, "output":result.output])
            activity = "Finishing reply…"
        }
        if let lastIssue { append(.assistant, lastIssue); return }
        throw ChatClient.Failure.loopLimit
    }

    private func execute(_ tool: WorkoutTool, _ a: WorkoutTool.Arguments, turn: String,
                         references: inout [String: LiftRecord], created: Bool) async throws -> WorkoutTool.Result {
        typealias Result = WorkoutTool.Result
        let exercise = training.exercises.first { $0.id == a.exerciseId }
        let unit = a.unit ?? training.unit
        let offset = a.offset ?? 0
        let invalid = Result("invalid", "Check the exercise, weight and rep count. No change was saved.")
        let missing = Result("missing", "Look up the referenced set in history or ask which record to change.")
        guard offset >= 0, a.weight.map({ abs($0) <= 2000 }) ?? true else { return invalid }
        var date: Date?
        if let value = a.performedAt {
            guard let parsed = WorkoutDay.parse(value), WorkoutDay.string(parsed) == value, parsed <= Date.now else {
                return Result("invalid", "Use a valid calendar day up to today.")
            }
            date = parsed
        }
        func page(_ lines: [String], total: Int) -> String {
            let next = offset + lines.count
            return "total=\(total)" + (next < total ? " next_offset=\(next)" : "") + "\n" + lines.joined(separator: "\n")
        }
        let action: WorkoutChange
        switch tool {
        case .find:
            guard let query = a.query else { return invalid }
            let matches = training.exercises.filter { exercise in
                query.isEmpty || ([exercise.name] + exercise.aliases).contains { $0.localizedCaseInsensitiveContains(query) }
            }
            let rows = matches.dropFirst(offset).prefix(100).map { "\($0.id) \($0.name) bodyweight=\($0.factorsBodyweight)" }
            return Result("found", page(rows, total: matches.count))
        case .create:
            guard let name = a.name, let factors = a.factorsBodyweight else { return invalid }
            activity = "Waiting for exercise details…"
            let reply = await withCheckedContinuation { continuation in
                formReply = continuation
                waitingTurn = turn
                waitingFormID = append(.assistant, "", .form(name, factors), operation: turn)
            }
            try Task.checkCancellation()
            return reply.isEmpty ? Result("cancelled", "", stop: true) : Result("available", reply)
        case .history, .progress:
            guard let exercise else { return Result("missing", "Unknown exercise. Look up its ID.") }
            if tool == .progress {
                guard let range = ChartRange.allCases.first(where: { $0.title == a.range }) else { return invalid }
                let points = training.points(exercise.id, range: range)
                append(.assistant, "", .progress(exercise.id, range.title))
                guard let first = points.first, let last = points.last else { return Result("displayed", "No estimates in this period.") }
                return Result("displayed", "\(exercise.name), \(range.title): \(points.count) points, first estimated 1RM \(first.estimatedOneRepMax), latest \(last.estimatedOneRepMax) \(training.unit.label).")
            }
            guard a.presentation == "lookup" || a.presentation == "table" else { return invalid }
            let rows = training.history(exercise.id)
            let table = a.presentation == "table" && offset == 0
            if table { append(.assistant, "", .history(exercise.id, rows.map(\.id))) }
            let numbers = WorkoutDay.numbers(oldestFirst: rows.reversed(), date: \.performedAt)
            let lines = rows.dropFirst(offset).prefix(100).map { row in
                references[row.id] = row
                let number = numbers[row.id].map { " #\($0)" } ?? ""
                return "\(row.id) \(WorkoutDay.string(row.performedAt))\(number) \(row.weightText(in: training.unit)) × \(row.reps)"
            }
            return Result(table ? "displayed" : "found", page(lines, total: rows.count))
        case .log:
            guard let exercise, let weight = a.weight, let reps = a.reps else { return invalid }
            if created && !messages.contains(where: { $0.operationTurn == turn && $0.attachment == .exercise(exercise.id) }) {
                return Result("invalid", "Use the exercise approved in this turn.")
            }
            let snapshot = exercise.factorsBodyweight ? training.bodyweight.map { OneRepMax.convert($0.weight, from: $0.unit, to: unit) } : nil
            if exercise.factorsBodyweight && snapshot == nil { return Result("missing", "Set your bodyweight before logging this exercise.") }
            let command = LogCommand(exerciseID: exercise.id, name: exercise.name, aliases: exercise.aliases,
                                     weight: weight, reps: reps, unit: unit, bodyweightSnapshot: snapshot)
            action = training.prepareLog(command, operationID: turn, date: date ?? .now)
        case .update:
            guard let id = a.setId, let set = references[id] else { return missing }
            var updated = set
            if let weight = a.weight {
                updated = set.converted(to: unit)
                updated.weight = weight
            } else if let explicit = a.unit {
                updated = set.converted(to: explicit)
                updated.weight = set.weight
            }
            if let reps = a.reps { updated.reps = reps }
            if let date { updated.performedAt = date }
            updated = training.prepareEdit(updated)
            guard updated != set else { return Result("invalid", "No values changed. Ask what should be corrected.") }
            action = .edit(before: set, after: updated)
        case .delete, .group:
            let ids = tool == .group ? a.setIds ?? [] : [a.setId].compactMap { $0 }
            guard Set(ids).count == ids.count, ids.count >= (tool == .group ? 2 : 1) else {
                return Result("invalid", "Select distinct set IDs for the requested removal.")
            }
            let rows = ids.compactMap { references[$0] }
            guard rows.count == ids.count else { return missing }
            action = .delete(rows)
        case .bodyweight:
            guard let weight = a.weight, weight > 0, weight.isFinite else { return invalid }
            let ordered = WorkoutDay.appending(.now, after: training.bodyweightSamples.lazy.map(\.recordedAt))
            action = .bodyweight(BodyweightSample(id: turn, weight: weight, unit: unit, recordedAt: ordered),
                                 previous: training.bodyweightSamples.last)
        case .recent:
            let rows = Array(training.lifts.reversed().prefix(12))
            guard let latest = rows.first else { return Result("found", "No saved sets.") }
            let lines = rows.map { row in
                references[row.id] = row
                return "\(row.id) exercise_id \(row.exerciseID) \(row.exerciseName) \(WorkoutDay.string(row.performedAt)) \(row.weightText(in: row.unit)) × \(row.reps)"
            }
            return Result("found", "Most recent set ID: \(latest.id)\nSets in newest-first order:\n" + lines.joined(separator: "\n"))
        case .undo:
            guard let latest = messages.last(where: { $0.status == .committed && $0.attachment != nil }),
                  let saved = latest.action else {
                return Result("missing", "There’s no recent change I can undo.")
            }
            if case .exercise = saved {
                return Result("invalid", "Manage this exercise in Settings.")
            }
            guard saved.matches(training, applied: true) else {
                return Result("invalid", "The record changed. Check your log before undoing it.")
            }
            undoNoticeID = append(.assistant, "Review the Undo confirmation.", operation: turn)
            pendingUndo = latest
            return Result("proposed", "Waiting for confirmation.", stop: true)
        }
        guard action.after.allSatisfy(\.hasValidLoadAndReps) else { return invalid }
        try Task.checkCancellation()
        if tool == .log {
            try apply(action, turn: turn)
            return Result("committed", "Set logged.", stop: true)
        }
        try apply(action, turn: turn, preview: true)
        return Result("proposed", "Waiting for confirmation.", stop: true)
    }
}
