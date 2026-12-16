import Foundation
import AppKit
import WidgetKit
import os

@MainActor
final class StudyViewModel: ObservableObject {
    @Published private(set) var document: StudyDocument = StudyDocument()
    @Published private(set) var isLoaded = false
    @Published var errorMessage: String?
    @Published var displayedMonth: Date = StudyCalendar.startOfMonth(for: Date())

    // Sheet / alert presentation state
    @Published var isAddingSubject = false
    @Published var subjectToRename: Subject?
    @Published var subjectPendingDeletion: Subject?

    private var directoryWatcher: DirectoryWatcher?
    private var pendingReload: DispatchWorkItem?
    private let logger = Logger(subsystem: "com.sanskarmetri.studytracker", category: "store")

    init() {
        loadInitial()
        startWatching()
    }

    // MARK: - Loading

    private func loadInitial() {
        switch StudyStore.loadOrCreateInitialFile() {
        case .success(let document):
            self.document = document
            errorMessage = nil
            logger.info("Initial load OK: subjects=\(document.subjects.count, privacy: .public), selected=\(document.effectiveSelectedSubject?.name ?? "none", privacy: .public)")
        case .failure(let error):
            errorMessage = error.localizedDescription
            logger.error("Initial load failed: \(error.localizedDescription, privacy: .public)")
        }
        isLoaded = true
        // Keeps a widget that was added before first launch in sync with the seeded file
        // (or with the error state if the existing file could not be read).
        WidgetCenter.shared.reloadAllTimelines()
    }

    func reloadFromDisk() {
        switch StudyStore.read() {
        case .loaded(let fresh):
            if fresh != document {
                document = fresh
                let todayMark = fresh.effectiveSelectedSubject?.marks[StudyCalendar.dayKey(for: Date())]?.rawValue ?? "unmarked"
                logger.info("Applied external change: subjects=\(fresh.subjects.count, privacy: .public), selected=\(fresh.effectiveSelectedSubject?.name ?? "none", privacy: .public), today=\(todayMark, privacy: .public)")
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

    private func startWatching() {
        guard let container = StudyStore.containerURL() else {
            logger.error("App Group container unavailable; file watching disabled")
            return
        }
        if !FileManager.default.fileExists(atPath: container.path) {
            try? FileManager.default.createDirectory(at: container, withIntermediateDirectories: true)
        }
        directoryWatcher = DirectoryWatcher(directoryURL: container) { [weak self] in
            Task { @MainActor [weak self] in
                self?.scheduleReload()
            }
        }
    }

    private func scheduleReload() {
        pendingReload?.cancel()
        let work = DispatchWorkItem { [weak self] in
            Task { @MainActor [weak self] in
                self?.reloadFromDisk()
            }
        }
        pendingReload = work
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.08, execute: work)
    }

    // MARK: - Mutation plumbing

    @discardableResult
    private func apply(_ result: Result<StudyDocument, StudyStoreError>, reloadWidget: Bool = true) -> String? {
        switch result {
        case .success(let document):
            self.document = document
            errorMessage = nil
            if reloadWidget {
                WidgetCenter.shared.reloadAllTimelines()
            }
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
        let error = apply(StudyStore.addSubject(named: name))
        if error == nil {
            isAddingSubject = false
        }
        return error
    }

    @discardableResult
    func renameSubject(id: UUID, to name: String) -> String? {
        let error = apply(StudyStore.renameSubject(id: id, to: name))
        if error == nil {
            subjectToRename = nil
        }
        return error
    }

    @discardableResult
    func deleteSubject(id: UUID) -> String? {
        let error = apply(StudyStore.deleteSubject(id: id))
        if error == nil {
            subjectPendingDeletion = nil
        }
        return error
    }

    func confirmDeletePendingSubject() {
        guard let pending = subjectPendingDeletion else { return }
        _ = deleteSubject(id: pending.id)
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

    func markTodayForSelectedSubject(_ mark: DayMark?) {
        guard let subjectID = document.effectiveSelectedSubjectID else { return }
        _ = setMark(subjectID: subjectID, day: Date(), mark: mark)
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
