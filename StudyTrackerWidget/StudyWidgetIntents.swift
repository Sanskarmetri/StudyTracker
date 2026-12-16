import AppIntents
import WidgetKit
import Foundation
import os

private let widgetIntentLogger = Logger(subsystem: "com.sanskarmetri.studytracker", category: "widget-intents")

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
        let result = StudyWidgetActions.switchSubject(step: step)
        // Refresh even after a failure so an unreadable/corrupt file shows the widget's error state.
        WidgetCenter.shared.reloadAllTimelines()

        switch result {
        case .success:
            return .result()
        case .failure(let error):
            widgetIntentLogger.error("Switch subject failed: \(error.localizedDescription, privacy: .public)")
            throw error
        }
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
        let result = StudyWidgetActions.markToday(subjectID: subjectID, mark: mark)
        // Choosing a mark always hides the expanded options afterwards.
        StudyWidgetPanelPreference.setOpen(false, defaults: StudyWidgetPanelPreference.defaults())
        // Refresh even after a failure so an unreadable/corrupt file shows the widget's error state.
        WidgetCenter.shared.reloadAllTimelines()

        switch result {
        case .success:
            return .result()
        case .failure(let error):
            widgetIntentLogger.error("Mark today failed: \(error.localizedDescription, privacy: .public)")
            throw error
        }
    }
}

/// Clears today's mark for a subject (the widget's Clear option).
struct ClearTodayIntent: AppIntent {
    static var title: LocalizedStringResource = "Clear Today's Mark"
    static var description = IntentDescription("Remove today's study mark for a subject in StudyTracker.")

    @Parameter(title: "Subject")
    var subjectID: String

    init() {}

    init(subjectID: String) {
        self.subjectID = subjectID
    }

    func perform() async throws -> some IntentResult {
        let result = StudyWidgetActions.clearToday(subjectID: subjectID)
        // Choosing Clear also closes the expanded mark options.
        StudyWidgetPanelPreference.setOpen(false, defaults: StudyWidgetPanelPreference.defaults())
        WidgetCenter.shared.reloadAllTimelines()

        switch result {
        case .success:
            return .result()
        case .failure(let error):
            widgetIntentLogger.error("Clear today failed: \(error.localizedDescription, privacy: .public)")
            throw error
        }
    }
}

/// Opens or closes the widget's mark options without touching study data.
struct SetWidgetMarkPanelIntent: AppIntent {
    static var title: LocalizedStringResource = "Toggle Mark Options"
    static var description = IntentDescription("Show or hide the mark buttons in the StudyTracker widget.")

    @Parameter(title: "Open")
    var isOpen: Bool

    init() {}

    init(isOpen: Bool) {
        self.isOpen = isOpen
    }

    func perform() async throws -> some IntentResult {
        StudyWidgetPanelPreference.setOpen(isOpen, defaults: StudyWidgetPanelPreference.defaults())
        WidgetCenter.shared.reloadAllTimelines()
        return .result()
    }
}
