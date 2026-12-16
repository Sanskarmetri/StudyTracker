import AppIntents
import WidgetKit
import Foundation

/// Switches the shared selected subject by one step (used by the widget's ◀ ▶ buttons).
struct SwitchWidgetSubjectIntent: AppIntent {
    static var title: LocalizedStringResource = "Switch Subject"
    static var description = IntentDescription("Show the previous or next subject in the StudyTracker widget.")

    @Parameter(title: "Step")
    var step: Int

    init() {}

    init(step: Int) {
        self.step = step
    }

    func perform() async throws -> some IntentResult {
        _ = StudyStore.cycleSelectedSubject(step: step)
        WidgetCenter.shared.reloadAllTimelines()
        return .result()
    }
}

/// Marks today for a subject (used by the widget's three mark buttons).
struct MarkTodayIntent: AppIntent {
    static var title: LocalizedStringResource = "Mark Today"
    static var description = IntentDescription("Mark today's study day for a subject in StudyTracker.")

    @Parameter(title: "Subject")
    var subjectID: String

    @Parameter(title: "Mark")
    var mark: String

    init() {}

    init(subjectID: String, mark: DayMark) {
        self.subjectID = subjectID
        self.mark = mark.rawValue
    }

    func perform() async throws -> some IntentResult {
        if let id = UUID(uuidString: subjectID), let dayMark = DayMark(rawValue: mark) {
            _ = StudyStore.setMark(subjectID: id, day: Date(), mark: dayMark)
        }
        WidgetCenter.shared.reloadAllTimelines()
        return .result()
    }
}
