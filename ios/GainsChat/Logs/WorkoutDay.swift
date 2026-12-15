import Foundation
import GainsCore

enum WorkoutDay {
    // History is displayed newest first. Number entries in the opposite direction.
    static func numbers<Record: Identifiable>(
        oldestFirst records: some Sequence<Record>, date: KeyPath<Record, Date>
    ) -> [Record.ID: Int] {
        let calendar = Calendar.current
        let days = Dictionary(grouping: records) { calendar.startOfDay(for: $0[keyPath: date]) }
        var result: [Record.ID: Int] = [:]
        for entries in days.values where entries.count > 1 {
            for (index, entry) in entries.enumerated() {
                result[entry.id] = index + 1
            }
        }
        return result
    }

    static func label(_ date: Date, number: Int?, year: Bool = false) -> String {
        let style = Date.FormatStyle.dateTime.month(.abbreviated).day()
        let day = date.formatted(year ? style.year() : style)
        return number.map { "\(day) · #\($0)" } ?? day
    }

    // Keep the existing store's chronological sort key. Backdated entries go after
    // the last record on that day, even when both arrived as date-only values.
    static func appending(_ date: Date, after dates: some Sequence<Date>) -> Date {
        guard let day = Calendar.current.dateInterval(of: .day, for: date),
              let last = dates.filter({ $0 >= date && $0 < day.end }).max() else { return date }
        return last.addingTimeInterval(min(0.001, day.end.timeIntervalSince(last) / 2))
    }

    private static var isoDay: Date.ISO8601FormatStyle {
        Date.ISO8601FormatStyle(timeZone: .current).year().month().day()
    }

    static func string(_ date: Date) -> String {
        date.formatted(isoDay)
    }

    static func parse(_ value: String) -> Date? {
        // Older servers may still include a time after the supplied calendar day.
        let day = String(value.prefix { $0 != "T" })
        guard let result = try? isoDay.parse(day), string(result) == day else { return nil }
        return result
    }
}

extension ChartPoint {
    var dateLabel: String {
        WorkoutDay.label(performedAt, number: dayNumber, year: true)
    }

    var callout: String {
        let amount = estimatedOneRepMax.formatted(.number.precision(.fractionLength(0...1)))
        return "\(dateLabel) · \(amount) \(unit.label)"
    }
}
