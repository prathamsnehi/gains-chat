import CloudKit
import Combine
import CoreData
import Foundation
import GainsCore

enum SyncState: Equatable {
    case checking
    case available
    case noAccount
    case restricted
    case unavailable
}

@MainActor
final class TrainingStore: ObservableObject {
    @Published private(set) var exercises: [KnownExercise] = [] {
        didSet { cachedTrends = nil }
    }
    @Published private(set) var lifts: [LiftRecord] = [] {
        didSet {
            // Rebuild on writes, including backdated edits, undo and iCloud imports.
            histories = Dictionary(grouping: lifts, by: \.exerciseID).mapValues(newestFirst)
            liftOffsets = Dictionary(lifts.indices.map { (lifts[$0].id, $0) }, uniquingKeysWith: { first, _ in first })
            invalidateEstimates()
        }
    }
    private var histories: [String: [LiftRecord]] = [:]
    private var liftOffsets: [String: Int] = [:]
    private var cachedTrends: [ExerciseTrend]?
    private var cachedAnalyses: [String: SetAnalysis] = [:]

    private func invalidateEstimates() {
        cachedTrends = nil
        cachedAnalyses.removeAll()
    }

    func lift(id: String) -> LiftRecord? {
        liftOffsets[id].map { lifts[$0] }
    }

    @Published private(set) var bodyweight: BodyweightReading?
    @Published private(set) var bodyweightSamples: [BodyweightSample] = []
    @Published private(set) var syncState: SyncState = .checking
    @Published private(set) var syncRefreshing = false
    @Published private(set) var syncSummary = "Checking iCloud…"

    @Published var unit: WeightUnit {
        didSet {
            defaults.set(unit.rawValue, forKey: "displayUnit")
            invalidateEstimates()
        }
    }
    @Published var formula: MaxFormula {
        didSet {
            defaults.set(formula.rawValue, forKey: "maxFormula")
            invalidateEstimates()
        }
    }
    @Published private var visits: [String: Double]
    private func score(_ date: Date) -> Double {
        exp(-max(0, Date().timeIntervalSince(date)) / (86400 * 30))
    }

    func viewed(_ id: String) {
        // Decayed view counts are stored relative to a fixed reference date.
        visits[id, default: 0] += exp(Date().timeIntervalSinceReferenceDate / (86400 * 30))
        defaults.set(visits, forKey: "exerciseVisits")
    }

    var suggested: [KnownExercise] {
        var scores = visits.mapValues { $0 * exp(-Date().timeIntervalSinceReferenceDate / (86400 * 30)) }
        for set in lifts { scores[set.exerciseID, default: 0] += 3 * score(set.performedAt) }
        return Array(exercises.filter { scores[$0.id, default: 0] > 0 }
            .sorted { scores[$0.id, default: 0] > scores[$1.id, default: 0] }.prefix(3))
    }

    func history(_ id: String) -> [LiftRecord] {
        histories[id] ?? []
    }

    private func newestFirst(_ sets: [LiftRecord]) -> [LiftRecord] {
        sets.sorted {
            $0.performedAt == $1.performedAt ? $0.id > $1.id : $0.performedAt > $1.performedAt
        }
    }

    func points(_ id: String, range: ChartRange) -> [ChartPoint] {
        let now = Date.now
        let ordered = history(id).reversed().filter { range.contains($0.performedAt, now: now) }
        let numbers = WorkoutDay.numbers(oldestFirst: ordered, date: \.performedAt)
        return ordered.compactMap { set in
            var point = chartPoint(for: set)
            point?.dayNumber = numbers[set.id]
            return point
        }
    }

    func trends(matching query: String) -> [ExerciseTrend] {
        if cachedTrends == nil { cachedTrends = buildTrends() }
        let trends = cachedTrends ?? []
        let search = query.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !search.isEmpty else { return trends }
        return trends.filter { trend in
            trend.exercise.name.localizedCaseInsensitiveContains(search) ||
                trend.exercise.aliases.contains { $0.localizedCaseInsensitiveContains(search) }
        }
    }

    private func buildTrends() -> [ExerciseTrend] {
        exercises.compactMap { exercise -> ExerciseTrend? in
            let recent = history(exercise.id).prefix(ExerciseTrend.sessionLimit)
            guard let latest = recent.first else { return nil }
            let points = recent.reversed().compactMap { chartPoint(for: $0) }
            return ExerciseTrend(exercise: exercise, lastPerformed: latest.performedAt, points: points)
        }.sorted { lhs, rhs in
            if lhs.lastPerformed == rhs.lastPerformed {
                return lhs.exercise.name.localizedCaseInsensitiveCompare(rhs.exercise.name) == .orderedAscending
            }
            return lhs.lastPerformed > rhs.lastPerformed
        }
    }

    private func chartPoint(for set: LiftRecord) -> ChartPoint? {
        guard let value = set.estimate(unit: unit, formula: formula) else { return nil }
        return ChartPoint(id: set.id, performedAt: set.performedAt, estimatedOneRepMax: value, unit: unit)
    }

    private var remoteChanges: AnyCancellable?
    let persistence: PersistenceController
    let defaults: UserDefaults

    init(persistence: PersistenceController = PersistenceController(), defaults: UserDefaults = .standard) {
        self.persistence = persistence
        self.defaults = defaults
        unit = WeightUnit(rawValue: defaults.string(forKey: "displayUnit") ?? "") ?? .lb
        formula = MaxFormula(rawValue: defaults.string(forKey: "maxFormula") ?? "") ?? .epley
        visits = defaults.dictionary(forKey: "exerciseVisits") as? [String: Double] ?? [:]
        reload()
        if !persistence.localOnly {
            importLegacyIfNeeded()
            remoteChanges = NotificationCenter.default.publisher(for: NSPersistentCloudKitContainer.eventChangedNotification,
                                                                 object: persistence.container)
                .receive(on: DispatchQueue.main)
                .sink { [weak self] note in
                    guard let event = note.userInfo?[NSPersistentCloudKitContainer.eventNotificationUserInfoKey]
                        as? NSPersistentCloudKitContainer.Event, event.type == .import, event.succeeded else { return }
                    self?.reload()
                }
        }
        Task { await refreshSyncStatus() }
    }

    func reload() {
        let library = persistence.loadLibrary()
        exercises = library.exercises.sorted { $0.name.localizedCaseInsensitiveCompare($1.name) == .orderedAscending }
        lifts = newestFirst(library.lifts).reversed()
        bodyweight = persistence.loadBodyweight()
        bodyweightSamples = persistence.loadBodyweightSamples()
    }

    func importExercises(_ library: ImportedLibrary) throws -> (exercises: Int, lifts: Int) {
        let added = try persistence.insertMissing(library)
        reload()
        return added
    }

    func analysis(for set: LiftRecord) -> SetAnalysis {
        if let cached = cachedAnalyses[set.id], cached.records.last == set { return cached }
        let result = SetAnalysisBuilder.make(set: set, newestFirst: history(set.exerciseID), unit: unit, formula: formula)
        if lift(id: set.id) == set { cachedAnalyses[set.id] = result }
        return result
    }

    /// Latest estimate minus the one before it, in the display unit.
    func movement(for exerciseID: String) -> Double? {
        var latest: Double?
        for set in history(exerciseID) {
            guard let value = set.estimate(unit: unit, formula: formula) else { continue }
            if let latest { return latest - value }
            latest = value
        }
        return nil
    }

    func bestEstimate(for exerciseID: String) -> (id: String, value: Double)? {
        var best: (id: String, value: Double)?
        for set in history(exerciseID) {
            guard let value = set.estimate(unit: unit, formula: formula) else { continue }
            if best == nil || value > best!.value {
                best = (set.id, value)
            }
        }
        return best
    }

    var formattedBodyweight: String {
        guard let reading = bodyweight else { return "Not set" }
        let value = OneRepMax.convert(reading.weight, from: reading.unit, to: unit)
        return value.formatted(.number.precision(.fractionLength(0...1))) + " " + unit.label
    }

    var lastBodyweightDate: Date? {
        bodyweightSamples.last?.recordedAt
    }

    func apply(_ command: LogCommand, operationID: String = UUID().uuidString, date: Date = .now) throws -> LiftRecord {
        if let saved = lifts.first(where: { $0.id == operationID }) { return saved }
        let change = prepareLog(command, operationID: operationID, date: date)
        guard case .log(let lift, let exercise, _) = change else { throw StoreError.unreadableValue }
        try persistence.save(lift: lift, exercise: exercise)
        exercises.removeAll { $0.id == exercise.id }
        exercises.append(exercise)
        exercises.sort { $0.name.localizedCaseInsensitiveCompare($1.name) == .orderedAscending }
        lifts.append(lift)
        return lift
    }

    func prepareLog(_ command: LogCommand, operationID: String, date: Date = .now) -> WorkoutChange {
        let exerciseID = command.exerciseID ?? UUID().uuidString
        let previous = exercises.first { $0.id == exerciseID }
        let exercise = KnownExercise(
            id: exerciseID,
            name: command.name,
            aliases: command.aliases,
            factorsBodyweight: previous?.factorsBodyweight ?? false
        )
        let lift = LiftRecord(
            id: operationID,
            exerciseID: exerciseID,
            exerciseName: command.name,
            weight: command.weight,
            reps: command.reps,
            unit: command.unit,
            performedAt: WorkoutDay.appending(date, after: lifts.lazy.map(\.performedAt)),
            bodyweightSnapshot: command.bodyweightSnapshot
        )
        return .log(lift, exercise: exercise, previous: previous)
    }

    func commit(_ change: WorkoutChange, undo: Bool = false) throws {
        try persistence.commit(change, undo: undo)
        reload()
    }

    func save(bodyweight reading: BodyweightReading, at date: Date = .now) throws {
        let orderedDate = WorkoutDay.appending(date, after: bodyweightSamples.lazy.map(\.recordedAt))
        try persistence.save(bodyweight: reading, recordedAt: orderedDate)
        bodyweight = reading
        bodyweightSamples = persistence.loadBodyweightSamples()
    }

    func updateBodyweightSample(_ sample: BodyweightSample) throws {
        var updated = sample
        if let previous = bodyweightSamples.first(where: { $0.id == sample.id }) {
            updated.recordedAt = Calendar.current.isDate(previous.recordedAt, inSameDayAs: sample.recordedAt)
                ? previous.recordedAt
                : WorkoutDay.appending(sample.recordedAt, after: bodyweightSamples.lazy.filter { $0.id != sample.id }.map(\.recordedAt))
        }
        try persistence.updateBodyweightSample(updated)
        try reloadBodyweightFromSamples()
    }

    func deleteBodyweightSample(id: String) throws {
        try persistence.deleteBodyweightSample(id: id)
        try reloadBodyweightFromSamples()
    }

    private func reloadBodyweightFromSamples() throws {
        let samples = persistence.loadBodyweightSamples()
        let latest = samples.last.map { BodyweightReading(weight: $0.weight, unit: $0.unit) }
        try persistence.syncAthleteBodyweight(to: latest)
        bodyweightSamples = samples
        bodyweight = latest
    }

    func addExercise(name: String, factorsBodyweight: Bool) throws {
        let trimmed = name.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return }
        if let existing = exercises.first(where: { $0.name.caseInsensitiveCompare(trimmed) == .orderedSame }) {
            var updated = existing
            updated.factorsBodyweight = factorsBodyweight
            try persistence.save(exercise: updated)
            exercises = exercises.map { $0.id == updated.id ? updated : $0 }
            return
        }
        let exercise = KnownExercise(
            id: UUID().uuidString,
            name: trimmed,
            aliases: [trimmed.lowercased()],
            factorsBodyweight: factorsBodyweight
        )
        try persistence.save(exercise: exercise)
        exercises.append(exercise)
        exercises.sort { $0.name.localizedCaseInsensitiveCompare($1.name) == .orderedAscending }
    }

    func setFactorsBodyweight(_ factors: Bool, exerciseID: String) throws {
        guard var exercise = exercises.first(where: { $0.id == exerciseID }) else { return }
        exercise.factorsBodyweight = factors
        try persistence.save(exercise: exercise)
        exercises = exercises.map { $0.id == exerciseID ? exercise : $0 }
    }

    func updateExercise(id: String, name: String, aliases: [String], factorsBodyweight: Bool) throws {
        guard let existing = exercises.first(where: { $0.id == id }) else { return }
        let trimmed = name.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return }
        var seen = Set<String>()
        let normalizedAliases = aliases.compactMap { raw -> String? in
            let cleaned = raw.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
            guard !cleaned.isEmpty, seen.insert(cleaned).inserted else { return nil }
            return cleaned
        }
        let updated = KnownExercise(
            id: id,
            name: trimmed,
            aliases: normalizedAliases,
            factorsBodyweight: factorsBodyweight
        )
        try persistence.save(exercise: updated)
        if existing.name != trimmed {
            var updatedLifts = lifts
            for index in updatedLifts.indices where updatedLifts[index].exerciseID == id {
                updatedLifts[index].exerciseName = trimmed
                try persistence.save(lift: updatedLifts[index])
            }
            lifts = updatedLifts
        }
        exercises = exercises
            .map { $0.id == id ? updated : $0 }
            .sorted { $0.name.localizedCaseInsensitiveCompare($1.name) == .orderedAscending }
    }

    func deleteExercise(id: String) throws {
        for lift in lifts where lift.exerciseID == id {
            try persistence.deleteLift(id: lift.id)
        }
        try persistence.deleteExercise(id: id)
        lifts.removeAll { $0.exerciseID == id }
        exercises.removeAll { $0.id == id }
    }

    func deleteAll() throws {
        try persistence.deleteAll()
        exercises = []
        lifts = []
        bodyweight = nil
        bodyweightSamples = []
        visits = [:]
        defaults.removeObject(forKey: "exerciseVisits")
    }

    @discardableResult
    func edit(_ lift: LiftRecord) throws -> LiftRecord {
        let edited = prepareEdit(lift)
        try update(edited)
        return edited
    }

    func prepareEdit(_ lift: LiftRecord) -> LiftRecord {
        var edited = lift
        if let previous = lifts.first(where: { $0.id == lift.id }) {
            edited.performedAt = Calendar.current.isDate(previous.performedAt, inSameDayAs: lift.performedAt)
                ? previous.performedAt
                : WorkoutDay.appending(lift.performedAt, after: lifts.lazy.map(\.performedAt))
        }
        return edited
    }

    func update(_ lift: LiftRecord) throws {
        try persistence.save(lift: lift)
        if let index = lifts.firstIndex(where: { $0.id == lift.id }) { lifts[index] = lift } else { lifts.append(lift) }
    }

    func delete(_ lift: LiftRecord) throws {
        try persistence.deleteLift(id: lift.id)
        lifts.removeAll { $0.id == lift.id }
    }

    func refreshSyncStatus() async {
        syncRefreshing = true
        defer { syncRefreshing = false }
        let identifier = PersistenceController.cloudContainerIdentifier
        let status = (try? await CKContainer(identifier: identifier).accountStatus()) ?? .couldNotDetermine
        syncState = Self.state(for: status)
        syncSummary = Self.summary(for: status)
    }

    private static func state(for status: CKAccountStatus) -> SyncState {
        switch status {
        case .available: .available
        case .noAccount: .noAccount
        case .restricted: .restricted
        case .couldNotDetermine, .temporarilyUnavailable: .unavailable
        @unknown default: .unavailable
        }
    }

    private static func summary(for status: CKAccountStatus) -> String {
        switch status {
        case .available:
            "iCloud is available. Lifts and exercises sync in your private database."
        case .noAccount:
            "No iCloud account is signed in. Sets stay on this iPhone."
        case .restricted:
            "iCloud is restricted on this iPhone."
        case .couldNotDetermine, .temporarilyUnavailable:
            "iCloud status could not be determined."
        @unknown default:
            "iCloud status could not be determined."
        }
    }

    private func importLegacyIfNeeded() {
        let key = "didImportLegacyCloudRecords"
        guard !defaults.bool(forKey: key) else { return }
        let imported = LegacyImporter.importRecords(LegacyCloudReader.records())
        guard !imported.exercises.isEmpty || !imported.lifts.isEmpty else {
            defaults.set(true, forKey: key)
            return
        }
        do {
            for exercise in imported.exercises where !exercises.contains(where: { $0.id == exercise.id }) {
                try persistence.save(exercise: exercise)
            }
            for lift in imported.lifts where !lifts.contains(where: { $0.id == lift.id }) {
                try persistence.save(lift: lift)
            }
        } catch {
            return
        }
        defaults.set(true, forKey: key)
        reload()
    }
}
