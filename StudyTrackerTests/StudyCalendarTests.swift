import XCTest

final class StudyCalendarTests: XCTestCase {
    private let calendar = TestSupport.makeCalendar()

    private func date(_ year: Int, _ month: Int, _ day: Int) -> Date {
        TestSupport.date(year: year, month: month, day: day, calendar: calendar)
    }

    func testDecember2026StartsWithCorrectWeekdayWhenWeekStartsOnSunday() {
        let grid = StudyCalendar.monthGrid(
            for: date(2026, 12, 15),
            now: date(2026, 12, 16),
            calendar: calendar
        )

        XCTAssertEqual(grid.title, "December 2026")
        XCTAssertEqual(grid.leadingBlankCount, 2)
        XCTAssertEqual(grid.days.count, 31)
        XCTAssertEqual(grid.days.first?.id, "2026-12-01")
        XCTAssertEqual(grid.days.last?.id, "2026-12-31")
        XCTAssertEqual(grid.weekdaySymbols, ["S", "M", "T", "W", "T", "F", "S"])
    }

    func testWeekdaySymbolsAndLeadingBlanksRotateForMondayFirstWeek() {
        let mondayCalendar = TestSupport.makeCalendar(firstWeekday: 2)
        let grid = StudyCalendar.monthGrid(
            for: TestSupport.date(year: 2026, month: 12, day: 15, calendar: mondayCalendar),
            now: TestSupport.date(year: 2026, month: 12, day: 16, calendar: mondayCalendar),
            calendar: mondayCalendar
        )

        XCTAssertEqual(grid.leadingBlankCount, 1)
        XCTAssertEqual(grid.weekdaySymbols, ["M", "T", "W", "T", "F", "S", "S"])
    }

    func testLeapYearFebruaryHas29Days() {
        let grid = StudyCalendar.monthGrid(
            for: date(2024, 2, 10),
            now: date(2024, 2, 10),
            calendar: calendar
        )

        XCTAssertEqual(grid.days.count, 29)
        XCTAssertEqual(grid.days.first?.id, "2024-02-01")
        XCTAssertEqual(grid.days.last?.id, "2024-02-29")
        XCTAssertEqual(grid.days.last?.dayNumber, 29)
    }

    func testCommonYearFebruaryHas28Days() {
        let grid = StudyCalendar.monthGrid(
            for: date(2023, 2, 10),
            now: date(2023, 2, 10),
            calendar: calendar
        )

        XCTAssertEqual(grid.days.count, 28)
        XCTAssertEqual(grid.days.last?.id, "2023-02-28")
    }

    func testCenturyLeapYearRules() {
        let year2000 = StudyCalendar.monthGrid(
            for: date(2000, 2, 10),
            now: date(2000, 2, 10),
            calendar: calendar
        )
        let year2100 = StudyCalendar.monthGrid(
            for: date(2100, 2, 10),
            now: date(2100, 2, 10),
            calendar: calendar
        )

        XCTAssertEqual(year2000.days.count, 29)
        XCTAssertEqual(year2100.days.count, 28)
    }

    func testMonthNavigationLandsOnFirstDayOfAdjacentMonths() {
        let december = date(2026, 12, 31)
        let nextMonth = StudyCalendar.addingMonths(1, to: december, calendar: calendar)
        let previousMonth = StudyCalendar.addingMonths(-1, to: date(2027, 1, 31), calendar: calendar)

        XCTAssertEqual(StudyCalendar.dayKey(for: nextMonth, calendar: calendar), "2027-01-01")
        XCTAssertEqual(StudyCalendar.dayKey(for: previousMonth, calendar: calendar), "2026-12-01")
        XCTAssertEqual(
            StudyCalendar.dayKey(for: StudyCalendar.startOfMonth(for: date(2026, 12, 16), calendar: calendar), calendar: calendar),
            "2026-12-01"
        )
        XCTAssertTrue(StudyCalendar.isSameMonth(date(2026, 12, 1), date(2026, 12, 31), calendar: calendar))
        XCTAssertFalse(StudyCalendar.isSameMonth(date(2026, 12, 31), date(2027, 1, 1), calendar: calendar))
    }

    func testDateFromKeyAcceptsValidLeapDayAndRejectsInvalidDates() {
        let leapDay = StudyCalendar.date(fromKey: "2024-02-29", calendar: calendar)
        XCTAssertNotNil(leapDay)
        if let leapDay {
            XCTAssertEqual(StudyCalendar.dayKey(for: leapDay, calendar: calendar), "2024-02-29")
        }

        XCTAssertNil(StudyCalendar.date(fromKey: "2023-02-29", calendar: calendar))
        XCTAssertNil(StudyCalendar.date(fromKey: "2024-02-30", calendar: calendar))
        XCTAssertNil(StudyCalendar.date(fromKey: "2024-04-31", calendar: calendar))
        XCTAssertNil(StudyCalendar.date(fromKey: "2024-13-01", calendar: calendar))
        XCTAssertNil(StudyCalendar.date(fromKey: "2024-00-10", calendar: calendar))
        XCTAssertNil(StudyCalendar.date(fromKey: "not-a-date", calendar: calendar))
        XCTAssertNil(StudyCalendar.date(fromKey: "2024-02", calendar: calendar))
    }

    func testTodayAndFutureFlagsInMonthGrid() {
        let grid = StudyCalendar.monthGrid(
            for: date(2026, 12, 16),
            now: TestSupport.date(year: 2026, month: 12, day: 16, hour: 15, calendar: calendar),
            calendar: calendar
        )

        let pastDay = grid.days.first { $0.dayNumber == 15 }
        let today = grid.days.first { $0.dayNumber == 16 }
        let futureDay = grid.days.first { $0.dayNumber == 17 }

        XCTAssertEqual(pastDay?.isFuture, false)
        XCTAssertEqual(pastDay?.isToday, false)
        XCTAssertEqual(today?.isFuture, false)
        XCTAssertEqual(today?.isToday, true)
        XCTAssertEqual(futureDay?.isFuture, true)
        XCTAssertEqual(futureDay?.isToday, false)
    }

    func testMonthGridDaysAreContiguousAcrossMonthBoundary() {
        let grid = StudyCalendar.monthGrid(
            for: date(2027, 1, 1),
            now: date(2027, 1, 1),
            calendar: calendar
        )

        XCTAssertEqual(grid.days.count, 31)
        XCTAssertEqual(grid.days.first?.id, "2027-01-01")
        XCTAssertEqual(grid.days.last?.id, "2027-01-31")
        XCTAssertEqual(grid.days.map(\.dayNumber), Array(1...31))
    }
}
