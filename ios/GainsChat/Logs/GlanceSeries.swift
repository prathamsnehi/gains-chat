import Foundation
import GainsCore

enum GlanceSeries {
    static func buckets(
        lifts: [LiftRecord],
        range: ChartRange,
        unit: WeightUnit,
        now: Date = .now,
        calendar: Calendar = .current
    ) -> [GlanceBucket] {
        let filtered = lifts.filter { range.contains($0.performedAt, now: now, calendar: calendar) }
        if range == .oneWeek {
            return weekDays(filtered, unit: unit, now: now, calendar: calendar)
        }
        let component: Calendar.Component = range == .oneMonth ? .day : .weekOfYear
        let grouped = Dictionary(grouping: filtered) { start(of: component, for: $0.performedAt, calendar: calendar) }
        return grouped.keys.sorted().compactMap { day in
            guard let sets = grouped[day] else { return nil }
            let amount = volume(sets, unit: unit)
            guard amount > 0 else { return nil }
            return GlanceBucket(
                id: identifier(day),
                start: day,
                axisLabel: component == .weekOfYear
                    ? day.formatted(.dateTime.month(.abbreviated).day())
                    : day.formatted(.dateTime.day()),
                volume: amount,
                spansWeek: component == .weekOfYear
            )
        }
    }

    static func session(
        from lifts: [LiftRecord],
        unit: WeightUnit,
        now: Date = .now,
        calendar: Calendar = .current
    ) -> GlanceSession? {
        guard let latest = lifts.max(by: { $0.performedAt < $1.performedAt }) else { return nil }
        let sets = lifts.filter { calendar.isDate($0.performedAt, inSameDayAs: latest.performedAt) }
        let reps = sets.reduce(0) { $0 + $1.reps }
        let amount = volume(sets, unit: unit)
        let converted = latest.converted(to: unit)
        let load = converted.weight.formatted(.number.precision(.fractionLength(0...1)))
        let repText = converted.reps.formatted(.number.precision(.fractionLength(0...1)))
        return GlanceSession(
            timestamp: timestamp(latest.performedAt, now: now, calendar: calendar),
            sets: sets.count.formatted(),
            reps: reps.formatted(.number.precision(.fractionLength(0...1))),
            volume: "\(short(amount)) \(unit.label)",
            last: "\(load) × \(repText)"
        )
    }

    static func window(
        range: ChartRange,
        buckets: [GlanceBucket],
        now: Date = .now,
        calendar: Calendar = .current
    ) -> String {
        if let start = range.startDate(from: now, calendar: calendar) {
            return "\(day(start)) – \(day(now))"
        }
        guard let first = buckets.first?.start, let last = buckets.last?.start else { return "All time" }
        return "\(day(first)) – \(day(last))"
    }

    static func short(_ value: Double) -> String {
        if value == 0 || abs(value) >= 100 {
            return value.formatted(.number.precision(.fractionLength(0)))
        }
        return value.formatted(.number.precision(.fractionLength(0...1)))
    }

    static func detail(for bucket: GlanceBucket) -> String {
        let date = bucket.start.formatted(.dateTime.weekday(.abbreviated).month(.abbreviated).day().year())
        return bucket.spansWeek ? "Week of \(date)" : date
    }

    private static func weekDays(
        _ lifts: [LiftRecord],
        unit: WeightUnit,
        now: Date,
        calendar: Calendar
    ) -> [GlanceBucket] {
        let today = calendar.startOfDay(for: now)
        guard let start = calendar.date(byAdding: .day, value: -6, to: today) else { return [] }
        return (0..<7).compactMap { offset in
            guard let day = calendar.date(byAdding: .day, value: offset, to: start) else { return nil }
            let sets = lifts.filter { calendar.isDate($0.performedAt, inSameDayAs: day) }
            return GlanceBucket(
                id: identifier(day),
                start: day,
                axisLabel: day.formatted(.dateTime.weekday(.narrow)),
                volume: volume(sets, unit: unit),
                spansWeek: false
            )
        }
    }

    private static func volume(_ sets: [LiftRecord], unit: WeightUnit) -> Double {
        sets.reduce(0) { partial, set in
            let converted = set.converted(to: unit)
            return partial + max(0, converted.weight) * max(0, converted.reps)
        }
    }

    private static func start(of component: Calendar.Component, for date: Date, calendar: Calendar) -> Date {
        if component == .weekOfYear {
            return calendar.dateInterval(of: .weekOfYear, for: date)?.start ?? calendar.startOfDay(for: date)
        }
        return calendar.startOfDay(for: date)
    }

    private static func identifier(_ date: Date) -> String {
        date.formatted(.iso8601.year().month().day())
    }

    private static func day(_ date: Date) -> String {
        date.formatted(.dateTime.month(.abbreviated).day().year())
    }

    private static func timestamp(_ date: Date, now: Date, calendar: Calendar) -> String {
        let time = date.formatted(date: .omitted, time: .shortened)
        if calendar.isDate(date, inSameDayAs: now) { return "Today at \(time)" }
        if let yesterday = calendar.date(byAdding: .day, value: -1, to: now), calendar.isDate(date, inSameDayAs: yesterday) {
            return "Yesterday at \(time)"
        }
        let day = date.formatted(.dateTime.month(.abbreviated).day())
        return "\(day) at \(time)"
    }
}
