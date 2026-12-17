import WidgetKit
import Foundation

struct WidgetSnapshot: Equatable {
    let subjectID: UUID
    let subjectName: String
    let isFixed: Bool
    let canSwitch: Bool
    let position: Int
    let totalSubjects: Int
    let monthGrid: MonthGrid
    let marks: [String: DayMark]
    let todayKey: String
    let todayMark: DayMark?
    let currentStreak: Int
    let bestStreak: Int
    let weekDays: [DayCell]
    let showsMarkPanel: Bool

    static var sample: WidgetSnapshot {
        let now = Date()
        let calendar = Calendar.autoupdatingCurrent
        let grid = StudyCalendar.monthGrid(for: now, now: now, calendar: calendar)
        let todayKey = StudyCalendar.dayKey(for: now, calendar: calendar)
        var marks: [String: DayMark] = [:]
        for cell in grid.days where !cell.isFuture {
            if cell.isToday {
                marks[cell.id] = .complete
            } else if cell.dayNumber % 7 == 0 {
                marks[cell.id] = .lazyFellow
            } else if cell.dayNumber % 5 == 0 {
                marks[cell.id] = .incomplete
            } else {
                marks[cell.id] = .complete
            }
        }
        return WidgetSnapshot(
            subjectID: UUID(uuidString: "00000000-0000-0000-0000-000000000001") ?? UUID(),
            subjectName: "UPSC Class",
            isFixed: false,
            canSwitch: true,
            position: 1,
            totalSubjects: 4,
            monthGrid: grid,
            marks: marks,
            todayKey: todayKey,
            todayMark: marks[todayKey],
            currentStreak: StreakEngine.currentStreak(marks: marks, asOf: now, calendar: calendar),
            bestStreak: StreakEngine.bestStreak(marks: marks, asOf: now, calendar: calendar),
            weekDays: makeWeekDays(containing: now, calendar: calendar),
            showsMarkPanel: false
        )
    }
}

struct StudyWidgetEntry: TimelineEntry {
    enum Content: Equatable {
        case ready(WidgetSnapshot)
        case empty
        case failed(String)
        case missingPinned(name: String)
    }

    let date: Date
    let content: Content

    static let sample = StudyWidgetEntry(date: Date(), content: .ready(.sample))
}

struct StudyWidgetProvider: AppIntentTimelineProvider {
    typealias Entry = StudyWidgetEntry
    typealias Intent = StudyWidgetConfigurationIntent

    func placeholder(in context: Context) -> StudyWidgetEntry {
        .sample
    }

    func snapshot(for configuration: StudyWidgetConfigurationIntent, in context: Context) async -> StudyWidgetEntry {
        if context.isPreview {
            return .sample
        }
        return makeEntry(for: configuration, at: Date())
    }

    func timeline(for configuration: StudyWidgetConfigurationIntent, in context: Context) async -> Timeline<StudyWidgetEntry> {
        let now = Date()
        let calendar = Calendar.autoupdatingCurrent
        let tomorrow = calendar.date(byAdding: .day, value: 1, to: calendar.startOfDay(for: now))
            ?? now.addingTimeInterval(12 * 3600)
        let entries = [
            makeEntry(for: configuration, at: now),
            makeEntry(for: configuration, at: tomorrow)
        ]
        return Timeline(entries: entries, policy: .after(tomorrow))
    }

    private func makeEntry(for configuration: StudyWidgetConfigurationIntent, at date: Date) -> StudyWidgetEntry {
        switch StudyStore.read() {
        case .failed(let message):
            return StudyWidgetEntry(date: date, content: .failed(message))
        case .missing:
            return StudyWidgetEntry(date: date, content: .empty)
        case .loaded(let document):
            let selection = document.widgetSubjectSelection(
                requestedID: configuration.subject?.id ?? StudyWidgetChoice.automaticID,
                requestedName: configuration.subject?.name ?? ""
            )

            let subject: Subject
            let isFixed: Bool
            let index: Int
            let totalSubjects: Int

            switch selection {
            case .empty:
                return StudyWidgetEntry(date: date, content: .empty)
            case .missingPinned(let name):
                return StudyWidgetEntry(date: date, content: .missingPinned(name: name))
            case .current(let selected, let selectedIndex, let total):
                subject = selected
                isFixed = false
                index = selectedIndex
                totalSubjects = total
            case .pinned(let pinned, let pinnedIndex, let total):
                subject = pinned
                isFixed = true
                index = pinnedIndex
                totalSubjects = total
            }

            let calendar = Calendar.autoupdatingCurrent
            let todayKey = StudyCalendar.dayKey(for: date, calendar: calendar)
            let showsMarkPanel = StudyWidgetPanelPreference.isOpen(
                defaults: StudyWidgetPanelPreference.defaults()
            )
            let snapshot = WidgetSnapshot(
                subjectID: subject.id,
                subjectName: subject.name,
                isFixed: isFixed,
                canSwitch: !isFixed && totalSubjects > 1,
                position: index + 1,
                totalSubjects: totalSubjects,
                monthGrid: StudyCalendar.monthGrid(for: date, now: date, calendar: calendar),
                marks: subject.marks,
                todayKey: todayKey,
                todayMark: subject.marks[todayKey],
                currentStreak: StreakEngine.currentStreak(marks: subject.marks, asOf: date, calendar: calendar),
                bestStreak: StreakEngine.bestStreak(marks: subject.marks, asOf: date, calendar: calendar),
                weekDays: makeWeekDays(containing: date, calendar: calendar),
                showsMarkPanel: showsMarkPanel
            )
            return StudyWidgetEntry(date: date, content: .ready(snapshot))
        }
    }
}


/// Seven local calendar days containing `date`, used by the compact medium widget.
private func makeWeekDays(containing date: Date, calendar: Calendar) -> [DayCell] {
    let today = calendar.startOfDay(for: date)
    let weekday = calendar.component(.weekday, from: today)
    let offset = (weekday - calendar.firstWeekday + 7) % 7
    guard let weekStart = calendar.date(byAdding: .day, value: -offset, to: today) else { return [] }
    return (0..<7).compactMap { index in
        guard let raw = calendar.date(byAdding: .day, value: index, to: weekStart) else { return nil }
        let day = calendar.startOfDay(for: raw)
        return DayCell(
            id: StudyCalendar.dayKey(for: day, calendar: calendar),
            date: day,
            dayNumber: calendar.component(.day, from: day),
            isFuture: day > today,
            isToday: calendar.isDate(day, inSameDayAs: today)
        )
    }
}
