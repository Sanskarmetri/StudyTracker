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
            bestStreak: StreakEngine.bestStreak(marks: marks, asOf: now, calendar: calendar)
        )
    }
}

struct StudyWidgetEntry: TimelineEntry {
    enum Content: Equatable {
        case ready(WidgetSnapshot)
        case empty
        case failed(String)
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
            guard !document.subjects.isEmpty else {
                return StudyWidgetEntry(date: date, content: .empty)
            }

            let requestedID = configuration.subject.id
            let fixedSubject: Subject? = requestedID == SubjectChoiceEntity.autoID
                ? nil
                : document.subjects.first { $0.id.uuidString == requestedID }
            let isFixed = fixedSubject != nil

            guard let subject = fixedSubject ?? document.effectiveSelectedSubject else {
                return StudyWidgetEntry(date: date, content: .empty)
            }

            let calendar = Calendar.autoupdatingCurrent
            let index = document.index(of: subject.id) ?? 0
            let todayKey = StudyCalendar.dayKey(for: date, calendar: calendar)
            let snapshot = WidgetSnapshot(
                subjectID: subject.id,
                subjectName: subject.name,
                isFixed: isFixed,
                canSwitch: !isFixed && document.subjects.count > 1,
                position: index + 1,
                totalSubjects: document.subjects.count,
                monthGrid: StudyCalendar.monthGrid(for: date, now: date, calendar: calendar),
                marks: subject.marks,
                todayKey: todayKey,
                todayMark: subject.marks[todayKey],
                currentStreak: StreakEngine.currentStreak(marks: subject.marks, asOf: date, calendar: calendar),
                bestStreak: StreakEngine.bestStreak(marks: subject.marks, asOf: date, calendar: calendar)
            )
            return StudyWidgetEntry(date: date, content: .ready(snapshot))
        }
    }
}
