import Foundation

/// Stable identifiers used by the widget configuration App Entity.
enum StudyWidgetChoice {
    static let automaticID = "__auto__"
    static let automaticName = "Current Subject (use ◀ ▶)"
    static let fallbackPinnedName = "Pinned subject"
    /// Display name used when a stored pinned identifier no longer matches a subject.
    static let unavailableName = "Unavailable subject"
}

/// How the widget should resolve the subject for its current configuration.
/// Kept in shared code so stale/deleted pinned subjects are explicit and testable.
enum StudyWidgetSubjectSelection: Equatable, Sendable {
    case current(Subject, index: Int, total: Int)
    case pinned(Subject, index: Int, total: Int)
    case empty
    case missingPinned(name: String)
}

extension StudyDocument {
    func widgetSubjectSelection(
        requestedID: String,
        requestedName: String
    ) -> StudyWidgetSubjectSelection {
        if requestedID != StudyWidgetChoice.automaticID {
            if let id = UUID(uuidString: requestedID),
               let subject = subject(withID: id),
               let index = index(of: id) {
                return .pinned(subject, index: index, total: subjects.count)
            }
            let trimmedName = requestedName.trimmingCharacters(in: .whitespacesAndNewlines)
            return .missingPinned(name: trimmedName.isEmpty ? StudyWidgetChoice.fallbackPinnedName : trimmedName)
        }

        guard !subjects.isEmpty,
              let subject = effectiveSelectedSubject,
              let index = index(of: subject.id) else {
            return .empty
        }
        return .current(subject, index: index, total: subjects.count)
    }
}

/// UI-only preference for whether the widget's mark options are expanded.
/// Stored in App Group defaults, separate from the study data JSON file, so
/// widget interactions can show/hide the controls across timeline reloads.
enum StudyWidgetPanelPreference {
    static let defaultsKey = "widget.markPanelOpen"

    static func defaults() -> UserDefaults {
        UserDefaults(suiteName: StudyStore.appGroupIdentifier) ?? .standard
    }

    static func isOpen(defaults: UserDefaults) -> Bool {
        defaults.bool(forKey: defaultsKey)
    }

    static func setOpen(_ isOpen: Bool, defaults: UserDefaults) {
        defaults.set(isOpen, forKey: defaultsKey)
    }
}

/// Explicit errors surfaced by interactive widget intents. Intents throw these
/// instead of discarding store failures, and refresh timelines so the widget can
/// display empty/error states instead of silently keeping stale content.
enum StudyWidgetActionError: LocalizedError, Equatable, Sendable {
    case invalidSubjectIdentifier
    case invalidMark(String)
    case store(StudyStoreError)

    var errorDescription: String? {
        switch self {
        case .invalidSubjectIdentifier:
            return "The widget couldn't identify that subject. Refresh the widget and try again."
        case .invalidMark(let rawValue):
            return "The widget doesn't recognize the mark “\(rawValue)”. Refresh the widget and try again."
        case .store(let error):
            return error.localizedDescription
        }
    }
}

/// Shared implementation of widget button actions. It performs the same locked
/// store mutations as the app and returns explicit failures for invalid payloads
/// or failed writes so the intents never silently drop an error.
enum StudyWidgetActions {
    @discardableResult
    static func switchSubject(
        step: Int,
        at url: URL? = StudyStore.dataFileURL(),
        fileManager: FileManager = .default
    ) -> Result<StudyDocument, StudyWidgetActionError> {
        StudyStore.cycleSelectedSubject(step: step, at: url, fileManager: fileManager)
            .mapError { .store($0) }
    }

    @discardableResult
    static func markToday(
        subjectID: String,
        mark: String,
        now: Date = Date(),
        calendar: Calendar = .autoupdatingCurrent,
        at url: URL? = StudyStore.dataFileURL(),
        fileManager: FileManager = .default
    ) -> Result<StudyDocument, StudyWidgetActionError> {
        guard let id = UUID(uuidString: subjectID) else {
            return .failure(.invalidSubjectIdentifier)
        }
        guard let dayMark = DayMark(rawValue: mark) else {
            return .failure(.invalidMark(mark))
        }
        return StudyStore.setMark(
            subjectID: id,
            day: now,
            mark: dayMark,
            now: now,
            calendar: calendar,
            at: url,
            fileManager: fileManager
        ).mapError { .store($0) }
    }

    @discardableResult
    static func clearToday(
        subjectID: String,
        now: Date = Date(),
        calendar: Calendar = .autoupdatingCurrent,
        at url: URL? = StudyStore.dataFileURL(),
        fileManager: FileManager = .default
    ) -> Result<StudyDocument, StudyWidgetActionError> {
        guard let id = UUID(uuidString: subjectID) else {
            return .failure(.invalidSubjectIdentifier)
        }
        return StudyStore.setMark(
            subjectID: id,
            day: now,
            mark: nil,
            now: now,
            calendar: calendar,
            at: url,
            fileManager: fileManager
        ).mapError { .store($0) }
    }
}
