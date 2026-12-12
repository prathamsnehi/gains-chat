import Foundation

struct TrendComparison: Equatable {
    enum Direction: Equatable {
        case up
        case down
        case flat
        case missing
    }

    var exercise: String
    var window: TrendWindow
    var current: Double?
    var prior: Double?
    var unit: String

    var direction: Direction {
        switch (current, prior) {
        case let (current?, prior?):
            if current - prior > 0.05 { return .up }
            if prior - current > 0.05 { return .down }
            return .flat
        case (_?, nil):
            return .up
        case (nil, _?):
            return .down
        case (nil, nil):
            return .missing
        }
    }

    var badge: String {
        switch direction {
        case .up:
            guard let current, let prior else { return "New vs \(window.priorName)" }
            return "+\(Self.number(current - prior)) \(unit) vs \(window.priorName)"
        case .down:
            guard let current, let prior else { return "Below the \(window.priorName)" }
            return "−\(Self.number(prior - current)) \(unit) vs \(window.priorName)"
        case .flat:
            return "Same as \(window.priorName)"
        case .missing:
            return "No sets"
        }
    }

    var sentence: String {
        let name = exercise.localizedLowercase
        switch (current, prior) {
        case let (current?, prior?):
            let now = Self.pounds(current, unit)
            let gap = abs(current - prior)
            if gap <= 0.05 {
                return "\(window.currentName), \(name) is \(now), matching the \(window.priorName)."
            }
            let word = current > prior ? "above" : "below"
            return "\(window.currentName), \(name) is \(now), \(Self.pounds(gap, unit)) \(word) the \(window.priorName)."
        case let (current?, nil):
            return "\(window.currentName), \(name) is \(Self.pounds(current, unit)), with none in the \(window.priorName)."
        case let (nil, prior?):
            return "No \(name) \(window.currentPhrase), below the \(window.priorName) at \(Self.pounds(prior, unit))."
        case (nil, nil):
            return "No \(name) \(window.currentPhrase) or the \(window.priorName)."
        }
    }

    static func make(exercise: String, window: TrendWindow, samples: [TrendSample], now: Date = Date(), unit: String = "lb") -> TrendComparison {
        let range = bounds(window: window, now: now)
        return TrendComparison(
            exercise: exercise,
            window: window,
            current: best(exercise: exercise, in: range.current, samples: samples),
            prior: best(exercise: exercise, in: range.prior, samples: samples),
            unit: unit
        )
    }

    static func points(exercise: String, window: TrendWindow, samples: [TrendSample], now: Date = Date()) -> [TrendPoint] {
        let calendar = Calendar.current
        let end = windowEnd(now: now, calendar: calendar)
        var points: [TrendPoint] = []
        for index in (0..<window.bucketCount).reversed() {
            guard let bucketEnd = calendar.date(byAdding: .day, value: -(window.dayCount * index), to: end),
                  let bucketStart = calendar.date(byAdding: .day, value: -window.dayCount, to: bucketEnd),
                  let best = best(exercise: exercise, in: bucketStart..<bucketEnd, samples: samples) else { continue }
            let date = calendar.date(byAdding: .day, value: -1, to: bucketEnd) ?? bucketStart
            points.append(TrendPoint(id: "\(exercise)-\(window.rawValue)-\(index)", date: date, weight: best))
        }
        return points
    }

    static func pounds(_ value: Double, _ unit: String = "lb") -> String {
        "\(number(value)) \(unit)"
    }

    private static func bounds(window: TrendWindow, now: Date) -> (current: Range<Date>, prior: Range<Date>) {
        let calendar = Calendar.current
        let end = windowEnd(now: now, calendar: calendar)
        let currentStart = calendar.date(byAdding: .day, value: -window.dayCount, to: end) ?? end
        let priorStart = calendar.date(byAdding: .day, value: -window.dayCount, to: currentStart) ?? currentStart
        return (currentStart..<end, priorStart..<currentStart)
    }

    private static func windowEnd(now: Date, calendar: Calendar) -> Date {
        let start = calendar.startOfDay(for: now)
        return calendar.date(byAdding: .day, value: 1, to: start) ?? now
    }

    private static func best(exercise: String, in range: Range<Date>, samples: [TrendSample]) -> Double? {
        samples.filter { $0.exercise == exercise && range.contains($0.performedAt) }.map(\.weight).max()
    }

    private static func number(_ value: Double) -> String {
        value.formatted(.number.precision(.fractionLength(0...1)))
    }
}
