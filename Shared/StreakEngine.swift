import Foundation

/// Streak rules:
/// - Only consecutive `.complete` days count.
/// - `.incomplete`, `.lazyFellow`, or an unmarked past day breaks the streak.
/// - An unmarked today does not break the streak yet.
/// - Future days are ignored.
enum StreakEngine {
    static func currentStreak(
        marks: [String: DayMark],
        asOf now: Date = Date(),
        calendar: Calendar = .autoupdatingCurrent
    ) -> Int {
        let today = calendar.startOfDay(for: now)
        let todayMark = marks[StudyCalendar.dayKey(for: today, calendar: calendar)]

        if todayMark == .incomplete || todayMark == .lazyFellow {
            return 0
        }

        var cursor: Date
        if todayMark == .complete {
            cursor = today
        } else {
            guard let yesterday = calendar.date(byAdding: .day, value: -1, to: today) else { return 0 }
            cursor = yesterday
        }

        var streak = 0
        // Defensive bound so malformed data can never loop forever.
        for _ in 0..<100_000 {
            let key = StudyCalendar.dayKey(for: cursor, calendar: calendar)
            guard marks[key] == .complete else { break }
            streak += 1
            guard let previous = calendar.date(byAdding: .day, value: -1, to: cursor) else { break }
            cursor = previous
        }
        return streak
    }

    static func bestStreak(
        marks: [String: DayMark],
        asOf now: Date = Date(),
        calendar: Calendar = .autoupdatingCurrent
    ) -> Int {
        let today = calendar.startOfDay(for: now)
        var completeDates: [Date] = []

        for (key, mark) in marks where mark == .complete {
            guard let date = StudyCalendar.date(fromKey: key, calendar: calendar) else { continue }
            if date <= today {
                completeDates.append(date)
            }
        }

        let sorted = completeDates.sorted()
        var best = 0
        var run = 0
        var previous: Date?

        for date in sorted {
            if let previous,
               let expected = calendar.date(byAdding: .day, value: 1, to: previous),
               calendar.isDate(date, inSameDayAs: expected) {
                run += 1
            } else {
                run = 1
            }
            if run > best {
                best = run
            }
            previous = date
        }
        return best
    }
}
