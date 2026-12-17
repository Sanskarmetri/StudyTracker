import Foundation
import WidgetKit
import os

/// iOS app model. All data lives in the shared `study-data.json` file inside the
/// iOS App Group, so the app and widget stay in sync and updates never reset it.
@MainActor
final class IOSStudyViewModel: ObservableObject {
    @Published private(set) var document: StudyDocument = StudyDocument()
    @Published private(set) var isLoaded = false
    @Published var errorMessage: String?
    @Published var displayedMonth: Date = StudyCalendar.startOfMonth(for: Date())

    private let logger = Logger(subsystem: "com.sanskarmetri.studytracker", category: "ios-store")

    init() {
        loadInitial()
    }

    // MARK: - Loading

    private func loadInitial() {
        #if DEBUG
        print("[StudyTracker] dataFileURL=\(StudyStore.dataFileURL()?.path ?? "nil")")
        #endif
        switch StudyStore.loadOrCreateInitialFile() {
        case .success(let document):
            self.document = document
            errorMessage = nil
            logger.info("Initial load OK: subjects=\(document.subjects.count, privacy: .public), selected=\(document.effectiveSelectedSubject?.name ?? "none", privacy: .public)")
            #if DEBUG
            print("[StudyTracker] initial load OK: subjects=\(document.subjects.count), selected=\(document.effectiveSelectedSubject?.name ?? "none"), marks=\(document.subjects.map { "\($0.name)=\($0.marks.count)" }.joined(separator: ", "))")
            #endif
        case .failure(let error):
            errorMessage = error.localizedDescription
            logger.error("Initial load failed: \(error.localizedDescription, privacy: .public)")
            #if DEBUG
            print("[StudyTracker] initial load FAILED: \(error.localizedDescription)")
            #endif
        }
        isLoaded = true
        // Keeps a widget that was added before first launch in sync with the seeded file
        // (or with the error state if an existing file could not be read).
        WidgetCenter.shared.reloadAllTimelines()
    }

    func reloadFromDisk() {
        switch StudyStore.read() {
        case .loaded(let fresh):
            if fresh != document {
                document = fresh
                logger.info("Applied external change: subjects=\(fresh.subjects.count, privacy: .public), selected=\(fresh.effectiveSelectedSubject?.name ?? "none", privacy: .public)")
            }
            errorMessage = nil
        case .missing:
            if document != StudyDocument() {
                document = StudyDocument()
            }
            errorMessage = nil
        case .failed(let message):
            errorMessage = message
            logger.error("Reload failed: \(message, privacy: .public)")
        }
    }

    // MARK: - Mutation plumbing

    @discardableResult
    private func apply(_ result: Result<StudyDocument, StudyStoreError>) -> String? {
        switch result {
        case .success(let document):
            self.document = document
            errorMessage = nil
            WidgetCenter.shared.reloadAllTimelines()
            return nil
        case .failure(let error):
            switch error {
            case .unreadableData, .writeFailed, .containerUnavailable:
                errorMessage = error.localizedDescription
                logger.error("Store failure: \(error.localizedDescription, privacy: .public)")
            case .emptyName, .nameTooLong, .duplicateName, .subjectNotFound, .futureDateNotAllowed:
                break
            }
            return error.localizedDescription
        }
    }

    func dismissError() {
        errorMessage = nil
    }

    // MARK: - Subjects

    @discardableResult
    func addSubject(named name: String) -> String? {
        apply(StudyStore.addSubject(named: name))
    }

    @discardableResult
    func renameSubject(id: UUID, to name: String) -> String? {
        apply(StudyStore.renameSubject(id: id, to: name))
    }

    @discardableResult
    func deleteSubject(id: UUID) -> String? {
        apply(StudyStore.deleteSubject(id: id))
    }

    // MARK: - Selection

    func selectSubject(_ id: UUID) {
        guard document.effectiveSelectedSubjectID != id else { return }
        _ = apply(StudyStore.selectSubject(id: id))
    }

    func cycleSubject(step: Int) {
        guard document.subjects.count > 1 else { return }
        _ = apply(StudyStore.cycleSelectedSubject(step: step))
    }

    // MARK: - Marks

    @discardableResult
    func setMark(subjectID: UUID, day: Date, mark: DayMark?) -> String? {
        apply(StudyStore.setMark(subjectID: subjectID, day: day, mark: mark))
    }

    // MARK: - Month navigation

    func goToPreviousMonth() {
        displayedMonth = StudyCalendar.addingMonths(-1, to: displayedMonth)
    }

    func goToNextMonth() {
        displayedMonth = StudyCalendar.addingMonths(1, to: displayedMonth)
    }

    func goToCurrentMonth() {
        displayedMonth = StudyCalendar.startOfMonth(for: Date())
    }
}
