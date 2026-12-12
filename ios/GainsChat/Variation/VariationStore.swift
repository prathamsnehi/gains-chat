import Foundation

@MainActor
final class VariationStore: ObservableObject {
    @Published private(set) var sessions: [WorkoutSession]
    @Published private(set) var coach: CoachSuggestion

    init() {
        let seeded = Self.seed()
        sessions = seeded
        coach = Self.openingCoach()
    }

    func selectCoachOption(_ id: String) {
        guard coach.phase == .choosing, coach.options.contains(where: { $0.id == id }) else { return }
        coach.selectedID = id
    }

    func confirmCoach() {
        guard coach.phase == .choosing,
              let id = coach.selectedID,
              let option = coach.options.first(where: { $0.id == id }) else { return }
        switch option.kind {
        case .addSet(let exercise, let weight, let reps):
            addSet(exercise: exercise, weight: weight, reps: reps)
            coach.confirmation = "\(TrendComparison.pounds(weight)) × \(reps) is on the Push session."
        case .leave:
            coach.confirmation = "The Push session stays as it is."
        }
        coach.phase = .confirmed
    }

    func addSet(exercise: String, weight: Double, reps: Int) {
        guard weight > 0, reps > 0, let index = sessions.firstIndex(where: \.isOpen) else { return }
        var session = sessions[index]
        let count = session.sets.filter { $0.exercise == exercise }.count + 1
        session.sets.append(SessionSet(id: "\(session.id)-\(exercise)-\(count)", exercise: exercise, weight: weight, reps: reps))
        session.durationMinutes += 2
        sessions[index] = session
    }

    func comparison(exercise: String, window: TrendWindow) -> TrendComparison {
        TrendComparison.make(exercise: exercise, window: window, samples: samples)
    }

    func points(exercise: String, window: TrendWindow) -> [TrendPoint] {
        TrendComparison.points(exercise: exercise, window: window, samples: samples)
    }

    func days(matching query: String) -> [SessionDay] {
        let trimmed = query.trimmingCharacters(in: .whitespacesAndNewlines)
        let matched = sessions.filter { session in
            guard !trimmed.isEmpty else { return true }
            if session.title.localizedCaseInsensitiveContains(trimmed) || session.tag.localizedCaseInsensitiveContains(trimmed) {
                return true
            }
            return session.sets.contains { $0.exercise.localizedCaseInsensitiveContains(trimmed) }
        }
        let calendar = Calendar.current
        let grouped = Dictionary(grouping: matched) { calendar.startOfDay(for: $0.startedAt) }
        return grouped.keys.sorted(by: >).map { start in
            let title = calendar.isDateInToday(start)
                ? "Today"
                : start.formatted(.dateTime.weekday(.wide).month(.wide).day())
            let daySessions = (grouped[start] ?? []).sorted { $0.startedAt > $1.startedAt }
            return SessionDay(start: start, title: title, sessions: daySessions)
        }
    }

    func session(_ id: String) -> WorkoutSession? {
        sessions.first { $0.id == id }
    }

    var openSession: WorkoutSession? {
        sessions.first { $0.isOpen }
    }

    func previousWeight(before setID: String) -> Double? {
        let ordered = sessions.sorted { $0.startedAt < $1.startedAt }.flatMap(\.sets)
        guard let index = ordered.firstIndex(where: { $0.id == setID }) else { return nil }
        let exercise = ordered[index].exercise
        return ordered[..<index].last { $0.exercise == exercise }?.weight
    }

    func effortPercent(for set: SessionSet) -> Int? {
        guard let previous = previousWeight(before: set.id), previous > 0 else { return nil }
        return Int((set.weight / previous * 100).rounded())
    }

    private var samples: [TrendSample] {
        sessions.flatMap { session in
            session.sets.map {
                TrendSample(exercise: $0.exercise, weight: $0.weight, performedAt: session.startedAt)
            }
        }
    }

    private static func openingCoach() -> CoachSuggestion {
        CoachSuggestion(
            prompt: "Want to add one set of bench press at 190 lb for 3?",
            options: [
                CoachSuggestion.Option(
                    id: "log-190",
                    title: "Log 190 lb × 3",
                    kind: .addSet(exercise: "Bench Press", weight: 190, reps: 3)
                ),
                CoachSuggestion.Option(
                    id: "add-rep",
                    title: "Keep 185 lb and add a rep",
                    kind: .addSet(exercise: "Bench Press", weight: 185, reps: 6)
                ),
                CoachSuggestion.Option(id: "leave", title: "Leave this session as it is", kind: .leave),
            ],
            selectedID: nil,
            phase: .choosing,
            confirmation: nil
        )
    }

    private static func seed() -> [WorkoutSession] {
        [
            WorkoutSession(
                id: "push-today",
                title: "Push",
                tag: "PRESS",
                startedAt: daysAgo(0),
                durationMinutes: 32,
                isOpen: true,
                sets: [
                    SessionSet(id: "push-bench-1", exercise: "Bench Press", weight: 185, reps: 5),
                    SessionSet(id: "push-bench-2", exercise: "Bench Press", weight: 185, reps: 5),
                    SessionSet(id: "push-bench-3", exercise: "Bench Press", weight: 175, reps: 6),
                    SessionSet(id: "push-ohp-1", exercise: "Overhead Press", weight: 95, reps: 8),
                ]
            ),
            WorkoutSession(
                id: "press-prior",
                title: "Press",
                tag: "PRESS",
                startedAt: daysAgo(10),
                durationMinutes: 29,
                isOpen: false,
                sets: [
                    SessionSet(id: "press-bench-1", exercise: "Bench Press", weight: 180, reps: 5),
                    SessionSet(id: "press-bench-2", exercise: "Bench Press", weight: 170, reps: 8),
                ]
            ),
            WorkoutSession(
                id: "squat-prior",
                title: "Squat",
                tag: "SQUAT",
                startedAt: daysAgo(11),
                durationMinutes: 35,
                isOpen: false,
                sets: [
                    SessionSet(id: "squat-1", exercise: "Squat", weight: 275, reps: 5),
                    SessionSet(id: "squat-2", exercise: "Squat", weight: 315, reps: 3),
                ]
            ),
            WorkoutSession(
                id: "press-earlier",
                title: "Early Press",
                tag: "PRESS",
                startedAt: daysAgo(40),
                durationMinutes: 28,
                isOpen: false,
                sets: [
                    SessionSet(id: "early-bench-1", exercise: "Bench Press", weight: 160, reps: 5),
                ]
            ),
        ]
    }

    private static func daysAgo(_ days: Int) -> Date {
        let calendar = Calendar.current
        let start = calendar.startOfDay(for: Date())
        let day = calendar.date(byAdding: .day, value: -days, to: start) ?? start
        return calendar.date(bySettingHour: 9, minute: 0, second: 0, of: day) ?? day
    }
}
