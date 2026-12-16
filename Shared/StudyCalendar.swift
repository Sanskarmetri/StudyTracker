import Foundation

/// A single day cell in a month grid.
struct DayCell: Identifiable, Equatable, Sendable {
    let id: String
    let date: Date
    let dayNumber: Int
    let isFuture: Bool
    let isToday: Bool
}

/// Layout data for one calendar month.
struct MonthGrid: Equatable, Sendable {
    let monthStart: Date
    let title: String
    let leadingBlankCount: Int
    let weekdaySymbols: [String]
    let days: [DayCell]

    static let empty = MonthGrid(
        monthStart: Date(timeIntervalSince1970: 0),
        title: "",
        leadingBlankCount: 0,
        weekdaySymbols: [],
        days: []
    )
}

/// Pure, calendar-aware date helpers shared by the app and the widget.
enum StudyCalendar {
    static func dayKey(for date: Date, calendar: Calendar = .autoupdatingCurrent) -> String {
        let parts = calendar.dateComponents([.year, .month, .day], from: date)
        let year = parts.year ?? 0
        let month = parts.month ?? 0
        let day = parts.day ?? 0
        return String(format: "%04d-%02d-%02d", year, month, day)
    }

    static func date(fromKey key: String, calendar: Calendar = .autoupdatingCurrent) -> Date? {
        let parts = key.split(separator: "-")
        guard parts.count == 3,
              let year = Int(parts[0]),
              let month = Int(parts[1]),
              let day = Int(parts[2]) else {
            return nil
        }
        var components = DateComponents()
        components.year = year
        components.month = month
        components.day = day
        guard let date = calendar.date(from: components) else { return nil }
        let check = calendar.dateComponents([.year, .month, .day], from: date)
        guard check.year == year, check.month == month, check.day == day else { return nil }
        return calendar.startOfDay(for: date)
    }

    static func startOfMonth(for date: Date, calendar: Calendar = .autoupdatingCurrent) -> Date {
        let components = calendar.dateComponents([.year, .month], from: date)
        if let first = calendar.date(from: components) {
            return calendar.startOfDay(for: first)
        }
        return calendar.startOfDay(for: date)
    }

    static func addingMonths(_ value: Int, to date: Date, calendar: Calendar = .autoupdatingCurrent) -> Date {
        let base = startOfMonth(for: date, calendar: calendar)
        if let shifted = calendar.date(byAdding: .month, value: value, to: base) {
            return startOfMonth(for: shifted, calendar: calendar)
        }
        return base
    }

    static func isSameMonth(_ lhs: Date, _ rhs: Date, calendar: Calendar = .autoupdatingCurrent) -> Bool {
        calendar.isDate(lhs, equalTo: rhs, toGranularity: .month)
    }

    static func isFuture(_ date: Date, relativeTo now: Date = Date(), calendar: Calendar = .autoupdatingCurrent) -> Bool {
        calendar.startOfDay(for: date) > calendar.startOfDay(for: now)
    }

    static func monthTitle(for date: Date, calendar: Calendar = .autoupdatingCurrent) -> String {
        let components = calendar.dateComponents([.year, .month], from: date)
        let year = components.year ?? 0
        let month = components.month ?? 1
        return "\(monthName(month, calendar: calendar)) \(year)"
    }

    static func monthName(_ month: Int, calendar: Calendar = .autoupdatingCurrent) -> String {
        var components = DateComponents()
        components.year = 2000
        components.month = month
        components.day = 1
        guard let date = calendar.date(from: components) else { return "" }
        let formatter = DateFormatter()
        formatter.calendar = calendar
        formatter.locale = calendar.locale ?? Locale.current
        formatter.dateFormat = "MMMM"
        return formatter.string(from: date)
    }

    static func dayTitle(for date: Date, calendar: Calendar = .autoupdatingCurrent) -> String {
        let formatter = DateFormatter()
        formatter.calendar = calendar
        formatter.locale = calendar.locale ?? Locale.current
        formatter.dateFormat = "EEEE, MMM d"
        return formatter.string(from: date)
    }

    static func weekdaySymbols(calendar: Calendar = .autoupdatingCurrent) -> [String] {
        let symbols = calendar.veryShortStandaloneWeekdaySymbols
        guard symbols.count == 7 else { return symbols }
        let start = max(0, min(6, calendar.firstWeekday - 1))
        let rotated = Array(symbols[start...]) + Array(symbols[..<start])
        return rotated
    }

    static func monthGrid(
        for month: Date,
        now: Date = Date(),
        calendar: Calendar = .autoupdatingCurrent
    ) -> MonthGrid {
        let monthStart = startOfMonth(for: month, calendar: calendar)
        let today = calendar.startOfDay(for: now)
        let dayCount = calendar.range(of: .day, in: .month, for: monthStart)?.count ?? 0
        let firstWeekday = calendar.component(.weekday, from: monthStart)
        let leading = (firstWeekday - calendar.firstWeekday + 7) % 7

        var days: [DayCell] = []
        days.reserveCapacity(dayCount)
        for offset in 0..<dayCount {
            guard let rawDate = calendar.date(byAdding: .day, value: offset, to: monthStart) else { continue }
            let date = calendar.startOfDay(for: rawDate)
            let dayNumber = calendar.component(.day, from: date)
            days.append(
                DayCell(
                    id: dayKey(for: date, calendar: calendar),
                    date: date,
                    dayNumber: dayNumber,
                    isFuture: date > today,
                    isToday: calendar.isDate(date, inSameDayAs: today)
                )
            )
        }

        return MonthGrid(
            monthStart: monthStart,
            title: monthTitle(for: monthStart, calendar: calendar),
            leadingBlankCount: leading,
            weekdaySymbols: weekdaySymbols(calendar: calendar),
            days: days
        )
    }
}
