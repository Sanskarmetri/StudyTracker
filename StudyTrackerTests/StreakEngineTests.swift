import XCTest

final class StreakEngineTests: XCTestCase {
    private let calendar = TestSupport.makeCalendar()

    private func key(_ year: Int, _ month: Int, _ day: Int) -> String {
        TestSupport.dayKey(year: year, month: month, day: day, calendar: calendar)
    }

    private func date(_ year: Int, _ month: Int, _ day: Int) -> Date {
        TestSupport.date(year: year, month: month, day: day, calendar: calendar)
    }

    func testEmptyMarksReturnZeroStreaks() {
        let now = date(2026, 9, 14)
        XCTAssertEqual(StreakEngine.currentStreak(marks: [:], asOf: now, calendar: calendar), 0)
        XCTAssertEqual(StreakEngine.bestStreak(marks: [:], asOf: now, calendar: calendar), 0)
    }

    func testConsecutiveCompleteDaysIncludingToday() {
        let marks: [String: DayMark] = [
            key(2026, 9, 12): .complete,
            key(2026, 9, 13): .complete,
            key(2026, 9, 14): .complete
        ]
        let now = date(2026, 9, 14)

        XCTAssertEqual(StreakEngine.currentStreak(marks: marks, asOf: now, calendar: calendar), 3)
        XCTAssertEqual(StreakEngine.bestStreak(marks: marks, asOf: now, calendar: calendar), 3)
    }

    func testUnmarkedTodayKeepsStreakThroughYesterday() {
        let marks: [String: DayMark] = [
            key(2026, 9, 11): .complete,
            key(2026, 9, 12): .complete,
            key(2026, 9, 13): .complete
        ]
        let now = date(2026, 9, 14)

        XCTAssertEqual(StreakEngine.currentStreak(marks: marks, asOf: now, calendar: calendar), 3)
        XCTAssertEqual(StreakEngine.bestStreak(marks: marks, asOf: now, calendar: calendar), 3)
    }

    func testUnmarkedTodayDoesNotCountAsACompletedDay() {
        let marks: [String: DayMark] = [
            key(2026, 9, 12): .complete,
            key(2026, 9, 13): .complete
        ]
        let now = date(2026, 9, 14)

        XCTAssertEqual(StreakEngine.currentStreak(marks: marks, asOf: now, calendar: calendar), 2)
    }

    func testMissedPastDayBreaksTheStreak() {
        let marks: [String: DayMark] = [
            key(2026, 9, 11): .complete,
            key(2026, 9, 13): .complete,
            key(2026, 9, 14): .complete
        ]
        let now = date(2026, 9, 14)

        XCTAssertEqual(StreakEngine.currentStreak(marks: marks, asOf: now, calendar: calendar), 2)
        XCTAssertEqual(StreakEngine.bestStreak(marks: marks, asOf: now, calendar: calendar), 2)
    }

    func testMissedYesterdayBreaksTheStreakEvenWhenTodayIsComplete() {
        let marks: [String: DayMark] = [
            key(2026, 9, 12): .complete,
            key(2026, 9, 14): .complete
        ]
        let now = date(2026, 9, 14)

        XCTAssertEqual(StreakEngine.currentStreak(marks: marks, asOf: now, calendar: calendar), 1)
        XCTAssertEqual(StreakEngine.bestStreak(marks: marks, asOf: now, calendar: calendar), 1)
    }

    func testIncompleteTodayBreaksTheCurrentStreak() {
        let marks: [String: DayMark] = [
            key(2026, 9, 12): .complete,
            key(2026, 9, 13): .complete,
            key(2026, 9, 14): .complete,
            key(2026, 9, 15): .incomplete
        ]
        let now = date(2026, 9, 15)

        XCTAssertEqual(StreakEngine.currentStreak(marks: marks, asOf: now, calendar: calendar), 0)
        XCTAssertEqual(StreakEngine.bestStreak(marks: marks, asOf: now, calendar: calendar), 3)
    }

    func testLazyFellowTodayBreaksTheCurrentStreak() {
        let marks: [String: DayMark] = [
            key(2026, 9, 12): .complete,
            key(2026, 9, 13): .complete,
            key(2026, 9, 14): .complete,
            key(2026, 9, 15): .lazyFellow
        ]
        let now = date(2026, 9, 15)

        XCTAssertEqual(StreakEngine.currentStreak(marks: marks, asOf: now, calendar: calendar), 0)
        XCTAssertEqual(StreakEngine.bestStreak(marks: marks, asOf: now, calendar: calendar), 3)
    }

    func testIncompletePastDayBreaksACompletedRun() {
        let marks: [String: DayMark] = [
            key(2026, 9, 11): .complete,
            key(2026, 9, 12): .complete,
            key(2026, 9, 13): .incomplete,
            key(2026, 9, 14): .complete,
            key(2026, 9, 15): .complete
        ]
        let now = date(2026, 9, 15)

        XCTAssertEqual(StreakEngine.currentStreak(marks: marks, asOf: now, calendar: calendar), 2)
        XCTAssertEqual(StreakEngine.bestStreak(marks: marks, asOf: now, calendar: calendar), 2)
    }

    func testLazyFellowPastDayBreaksACompletedRun() {
        let marks: [String: DayMark] = [
            key(2026, 9, 12): .complete,
            key(2026, 9, 13): .complete,
            key(2026, 9, 14): .complete,
            key(2026, 9, 15): .lazyFellow,
            key(2026, 9, 16): .complete
        ]
        let now = date(2026, 9, 16)

        XCTAssertEqual(StreakEngine.currentStreak(marks: marks, asOf: now, calendar: calendar), 1)
        XCTAssertEqual(StreakEngine.bestStreak(marks: marks, asOf: now, calendar: calendar), 3)
    }

    func testBestStreakRemainsHistoricallyAccurateAfterABreak() {
        let marks: [String: DayMark] = [
            key(2026, 9, 1): .complete,
            key(2026, 9, 2): .complete,
            key(2026, 9, 3): .complete,
            key(2026, 9, 4): .complete,
            key(2026, 9, 5): .lazyFellow,
            key(2026, 9, 6): .complete,
            key(2026, 9, 7): .complete
        ]
        let now = date(2026, 9, 8)

        XCTAssertEqual(StreakEngine.currentStreak(marks: marks, asOf: now, calendar: calendar), 2)
        XCTAssertEqual(StreakEngine.bestStreak(marks: marks, asOf: now, calendar: calendar), 4)
    }

    func testStreaksContinueAcrossMonthAndYearBoundaries() {
        let marks: [String: DayMark] = [
            key(2026, 12, 30): .complete,
            key(2026, 12, 31): .complete,
            key(2027, 1, 1): .complete
        ]
        let now = date(2027, 1, 1)

        XCTAssertEqual(StreakEngine.currentStreak(marks: marks, asOf: now, calendar: calendar), 3)
        XCTAssertEqual(StreakEngine.bestStreak(marks: marks, asOf: now, calendar: calendar), 3)
    }

    func testStreaksContinueAcrossLeapDay() {
        let marks: [String: DayMark] = [
            key(2024, 2, 28): .complete,
            key(2024, 2, 29): .complete,
            key(2024, 3, 1): .complete
        ]
        let now = date(2024, 3, 1)

        XCTAssertEqual(StreakEngine.currentStreak(marks: marks, asOf: now, calendar: calendar), 3)
        XCTAssertEqual(StreakEngine.bestStreak(marks: marks, asOf: now, calendar: calendar), 3)
    }

    func testFutureCompleteMarksAreIgnored() {
        let marks: [String: DayMark] = [
            key(2026, 9, 14): .complete,
            key(2026, 9, 15): .complete,
            key(2026, 9, 16): .complete
        ]
        let now = date(2026, 9, 14)

        XCTAssertEqual(StreakEngine.currentStreak(marks: marks, asOf: now, calendar: calendar), 1)
        XCTAssertEqual(StreakEngine.bestStreak(marks: marks, asOf: now, calendar: calendar), 1)
    }
}
