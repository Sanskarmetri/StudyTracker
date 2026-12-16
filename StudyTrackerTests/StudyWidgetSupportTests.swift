import XCTest
import Darwin

final class StudyWidgetSupportTests: XCTestCase {
    private let calendar = TestSupport.makeCalendar()
    private let fileManager = FileManager.default

    private func date(_ year: Int, _ month: Int, _ day: Int, hour: Int = 12) -> Date {
        TestSupport.date(year: year, month: month, day: day, hour: hour, calendar: calendar)
    }

    private func dayKey(_ year: Int, _ month: Int, _ day: Int) -> String {
        TestSupport.dayKey(year: year, month: month, day: day, calendar: calendar)
    }

    private func assertWidgetFailure(
        _ result: Result<StudyDocument, StudyWidgetActionError>,
        _ expected: StudyWidgetActionError,
        file: StaticString = #filePath,
        line: UInt = #line
    ) {
        switch result {
        case .success:
            XCTFail("Expected \(expected), but the action succeeded.", file: file, line: line)
        case .failure(let error):
            XCTAssertEqual(error, expected, file: file, line: line)
        }
    }

    // MARK: - Subject resolution

    func testAutoSelectionUsesSharedSelectedSubject() {
        let first = Subject(name: "UPSC Class")
        let second = Subject(name: "Python Learning")
        let third = Subject(name: "Project Work")

        let selectedSecond = StudyDocument(
            subjects: [first, second, third],
            selectedSubjectID: second.id
        )
        XCTAssertEqual(
            selectedSecond.widgetSubjectSelection(
                requestedID: StudyWidgetChoice.automaticID,
                requestedName: StudyWidgetChoice.automaticName
            ),
            .current(second, index: 1, total: 3)
        )

        let selectedThird = StudyDocument(
            subjects: [first, second, third],
            selectedSubjectID: third.id
        )
        XCTAssertEqual(
            selectedThird.widgetSubjectSelection(
                requestedID: StudyWidgetChoice.automaticID,
                requestedName: StudyWidgetChoice.automaticName
            ),
            .current(third, index: 2, total: 3)
        )
    }

    func testAutoSelectionFallsBackToFirstSubjectForStaleSelection() {
        let first = Subject(name: "UPSC Class")
        let second = Subject(name: "Python Learning")
        let document = StudyDocument(subjects: [first, second], selectedSubjectID: UUID())

        XCTAssertEqual(
            document.widgetSubjectSelection(
                requestedID: StudyWidgetChoice.automaticID,
                requestedName: StudyWidgetChoice.automaticName
            ),
            .current(first, index: 0, total: 2)
        )
    }

    func testAutoSelectionWithNoSubjectsIsEmpty() {
        let document = StudyDocument()

        XCTAssertEqual(
            document.widgetSubjectSelection(
                requestedID: StudyWidgetChoice.automaticID,
                requestedName: StudyWidgetChoice.automaticName
            ),
            .empty
        )
    }

    func testPinnedSelectionUsesFixedSubjectAndIgnoresSharedSelection() {
        let first = Subject(name: "UPSC Class")
        let second = Subject(name: "Python Learning")
        let third = Subject(name: "Project Work")
        let document = StudyDocument(
            subjects: [first, second, third],
            selectedSubjectID: third.id
        )

        XCTAssertEqual(
            document.widgetSubjectSelection(requestedID: second.id.uuidString, requestedName: "Python Learning"),
            .pinned(second, index: 1, total: 3)
        )
    }

    func testDeletedPinnedSubjectReportsMissingPinnedInsteadOfFallingBack() {
        let url = TestSupport.makeTemporaryStoreURL()
        defer { TestSupport.removeTemporaryStore(at: url) }

        guard let withFirst = storeSuccess(
            StudyStore.addSubject(named: "UPSC Class", at: url, fileManager: fileManager)
        ), let first = withFirst.subjects.first,
              let withSecond = storeSuccess(
            StudyStore.addSubject(named: "Python Learning", at: url, fileManager: fileManager)
        ), let second = withSecond.subjects.last,
              storeSuccess(StudyStore.deleteSubject(id: second.id, at: url, fileManager: fileManager)) != nil,
              let afterDelete = loadedStoreDocument(at: url, fileManager: fileManager) else {
            return
        }

        // The shared selection is still valid (first subject), but the pinned subject is gone.
        XCTAssertEqual(afterDelete.selectedSubjectID, first.id)
        XCTAssertEqual(
            afterDelete.widgetSubjectSelection(requestedID: second.id.uuidString, requestedName: "Python Learning"),
            .missingPinned(name: "Python Learning")
        )

        // Even after every subject is deleted, a pinned widget reports the stale pin explicitly.
        guard let emptied = storeSuccess(
            StudyStore.deleteSubject(id: first.id, at: url, fileManager: fileManager)
        ) else { return }

        XCTAssertEqual(
            emptied.widgetSubjectSelection(requestedID: second.id.uuidString, requestedName: "Python Learning"),
            .missingPinned(name: "Python Learning")
        )
    }

    func testMalformedPinnedIdentifierAndBlankNameUseExplicitMissingState() {
        let document = StudyDocument(subjects: [Subject(name: "UPSC Class")])

        XCTAssertEqual(
            document.widgetSubjectSelection(requestedID: "not-a-uuid", requestedName: "  Python Learning  "),
            .missingPinned(name: "Python Learning")
        )
        XCTAssertEqual(
            document.widgetSubjectSelection(requestedID: "not-a-uuid", requestedName: "   "),
            .missingPinned(name: "Pinned subject")
        )
        XCTAssertEqual(
            document.widgetSubjectSelection(
                requestedID: UUID().uuidString,
                requestedName: StudyWidgetChoice.unavailableName
            ),
            .missingPinned(name: "Unavailable subject")
        )
    }

    // MARK: - Widget actions

    func testWidgetMarkTodayMarksTodayAndPersists() {
        let url = TestSupport.makeTemporaryStoreURL()
        defer { TestSupport.removeTemporaryStore(at: url) }

        guard let created = storeSuccess(
            StudyStore.addSubject(named: "UPSC Class", at: url, fileManager: fileManager)
        ), let subject = created.subjects.first else { return }

        let now = date(2026, 12, 16, hour: 15)
        guard let updated = successValue(
            StudyWidgetActions.markToday(
                subjectID: subject.id.uuidString,
                mark: DayMark.complete.rawValue,
                now: now,
                calendar: calendar,
                at: url,
                fileManager: fileManager
            )
        ) else { return }

        XCTAssertEqual(updated.subject(withID: subject.id)?.marks[dayKey(2026, 12, 16)], .complete)
        guard let loaded = loadedStoreDocument(at: url, fileManager: fileManager) else { return }
        XCTAssertEqual(loaded, updated)
    }

    func testWidgetMarkTodayRejectsMalformedPayloadWithoutWriting() throws {
        let url = TestSupport.makeTemporaryStoreURL()
        defer { TestSupport.removeTemporaryStore(at: url) }

        guard let created = storeSuccess(
            StudyStore.addSubject(named: "UPSC Class", at: url, fileManager: fileManager)
        ), let subject = created.subjects.first else { return }

        let now = date(2026, 12, 16, hour: 15)
        let before = try Data(contentsOf: url)

        assertWidgetFailure(
            StudyWidgetActions.markToday(
                subjectID: "not-a-uuid",
                mark: DayMark.complete.rawValue,
                now: now,
                calendar: calendar,
                at: url,
                fileManager: fileManager
            ),
            .invalidSubjectIdentifier
        )
        assertWidgetFailure(
            StudyWidgetActions.markToday(
                subjectID: subject.id.uuidString,
                mark: "unknown-mark",
                now: now,
                calendar: calendar,
                at: url,
                fileManager: fileManager
            ),
            .invalidMark("unknown-mark")
        )

        XCTAssertEqual(try Data(contentsOf: url), before)
        XCTAssertNotNil(StudyWidgetActionError.invalidSubjectIdentifier.errorDescription)
        XCTAssertNotNil(StudyWidgetActionError.invalidMark("unknown-mark").errorDescription)
    }

    func testWidgetMarkTodayRejectsUnknownSubjectWithoutWriting() throws {
        let url = TestSupport.makeTemporaryStoreURL()
        defer { TestSupport.removeTemporaryStore(at: url) }

        guard storeSuccess(StudyStore.addSubject(named: "UPSC Class", at: url, fileManager: fileManager)) != nil else {
            return
        }
        let before = try Data(contentsOf: url)
        let result = StudyWidgetActions.markToday(
            subjectID: UUID().uuidString,
            mark: DayMark.complete.rawValue,
            now: date(2026, 12, 16),
            calendar: calendar,
            at: url,
            fileManager: fileManager
        )

        assertWidgetFailure(result, .store(.subjectNotFound))
        XCTAssertEqual(try Data(contentsOf: url), before)
        if case .failure(let error) = result {
            XCTAssertTrue(
                (error.errorDescription ?? "").contains("no longer exists"),
                "Unexpected message: \(error.localizedDescription)"
            )
        }
    }

    func testWidgetMarkTodayReportsCorruptFileFailureAndPreservesFile() throws {
        let url = TestSupport.makeTemporaryStoreURL()
        defer { TestSupport.removeTemporaryStore(at: url) }

        let corruptData = Data("{ \"schemaVersion\": 1, \"subjects\": [".utf8)
        try TestSupport.writeRawFile(corruptData, to: url)

        let result = StudyWidgetActions.markToday(
            subjectID: UUID().uuidString,
            mark: DayMark.complete.rawValue,
            now: date(2026, 12, 16),
            calendar: calendar,
            at: url,
            fileManager: fileManager
        )

        switch result {
        case .success:
            XCTFail("Expected a corrupt file to fail the widget action.")
        case .failure(.store(.unreadableData(let detail))):
            XCTAssertFalse(detail.isEmpty)
            XCTAssertTrue((StudyWidgetActionError.store(.unreadableData(detail)).errorDescription ?? "").contains("couldn't read"))
        case .failure(let error):
            XCTFail("Expected store unreadableData failure, got \(error)")
        }

        XCTAssertEqual(try Data(contentsOf: url), corruptData)
    }

    func testWidgetMarkTodayReportsWriteFailureWithoutMutatingFile() throws {
        let url = TestSupport.makeTemporaryStoreURL()
        let directory = url.deletingLastPathComponent()
        defer {
            _ = chmod(directory.path, 0o755)
            TestSupport.removeTemporaryStore(at: url)
        }

        guard let created = storeSuccess(
            StudyStore.addSubject(named: "UPSC Class", at: url, fileManager: fileManager)
        ), let subject = created.subjects.first else { return }

        let before = try Data(contentsOf: url)
        XCTAssertEqual(chmod(directory.path, 0o555), 0)

        let result = StudyWidgetActions.markToday(
            subjectID: subject.id.uuidString,
            mark: DayMark.complete.rawValue,
            now: date(2026, 12, 16, hour: 15),
            calendar: calendar,
            at: url,
            fileManager: fileManager
        )

        switch result {
        case .success:
            XCTFail("Expected a write failure in a read-only directory.")
        case .failure(.store(.writeFailed(let detail))):
            XCTAssertFalse(detail.isEmpty)
            let message = StudyWidgetActionError.store(.writeFailed(detail)).localizedDescription
            XCTAssertTrue(message.contains("couldn't save"), "Unexpected message: \(message)")
        case .failure(let error):
            XCTFail("Expected store writeFailed failure, got \(error)")
        }

        XCTAssertEqual(try Data(contentsOf: url), before)

        XCTAssertEqual(chmod(directory.path, 0o755), 0)
        guard let loaded = loadedStoreDocument(at: url, fileManager: fileManager) else { return }
        XCTAssertTrue(loaded.subject(withID: subject.id)?.marks.isEmpty ?? false)
    }

    func testDayMarkGlyphsUseClayEmojiWithoutChangingStoredRawValues() {
        XCTAssertEqual(DayMark.complete.glyph, "🏔️")
        XCTAssertEqual(DayMark.incomplete.glyph, "👀")
        XCTAssertEqual(DayMark.lazyFellow.glyph, "😴")

        // The JSON schema keeps the original raw values so saved data stays valid.
        XCTAssertEqual(DayMark.complete.rawValue, "complete")
        XCTAssertEqual(DayMark.incomplete.rawValue, "incomplete")
        XCTAssertEqual(DayMark.lazyFellow.rawValue, "lazyFellow")
    }

    func testWidgetClearTodayRemovesMarkAndPersists() {
        let url = TestSupport.makeTemporaryStoreURL()
        defer { TestSupport.removeTemporaryStore(at: url) }

        guard let created = storeSuccess(
            StudyStore.addSubject(named: "UPSC Class", at: url, fileManager: fileManager)
        ), let subject = created.subjects.first else { return }

        let now = date(2026, 12, 16, hour: 15)
        guard let marked = successValue(
            StudyWidgetActions.markToday(
                subjectID: subject.id.uuidString,
                mark: DayMark.complete.rawValue,
                now: now,
                calendar: calendar,
                at: url,
                fileManager: fileManager
            )
        ) else { return }
        XCTAssertEqual(marked.subject(withID: subject.id)?.marks[dayKey(2026, 12, 16)], .complete)

        guard let cleared = successValue(
            StudyWidgetActions.clearToday(
                subjectID: subject.id.uuidString,
                now: now,
                calendar: calendar,
                at: url,
                fileManager: fileManager
            )
        ) else { return }

        XCTAssertNil(cleared.subject(withID: subject.id)?.marks[dayKey(2026, 12, 16)])
        guard let loaded = loadedStoreDocument(at: url, fileManager: fileManager) else { return }
        XCTAssertEqual(loaded, cleared)
        XCTAssertNil(loaded.subject(withID: subject.id)?.marks[dayKey(2026, 12, 16)])
    }

    func testWidgetClearTodayRejectsMalformedIdentifierWithoutWriting() throws {
        let url = TestSupport.makeTemporaryStoreURL()
        defer { TestSupport.removeTemporaryStore(at: url) }

        guard storeSuccess(StudyStore.addSubject(named: "UPSC Class", at: url, fileManager: fileManager)) != nil else {
            return
        }
        let before = try Data(contentsOf: url)

        assertWidgetFailure(
            StudyWidgetActions.clearToday(
                subjectID: "not-a-uuid",
                now: date(2026, 12, 16),
                calendar: calendar,
                at: url,
                fileManager: fileManager
            ),
            .invalidSubjectIdentifier
        )
        XCTAssertEqual(try Data(contentsOf: url), before)
    }

    func testWidgetClearTodayReportsCorruptFileFailureAndPreservesFile() throws {
        let url = TestSupport.makeTemporaryStoreURL()
        defer { TestSupport.removeTemporaryStore(at: url) }

        let corruptData = Data("{ \"schemaVersion\": 1, \"subjects\": [".utf8)
        try TestSupport.writeRawFile(corruptData, to: url)

        let result = StudyWidgetActions.clearToday(
            subjectID: UUID().uuidString,
            now: date(2026, 12, 16),
            calendar: calendar,
            at: url,
            fileManager: fileManager
        )

        switch result {
        case .success:
            XCTFail("Expected a corrupt file to fail the clear action.")
        case .failure(.store(.unreadableData(let detail))):
            XCTAssertFalse(detail.isEmpty)
        case .failure(let error):
            XCTFail("Expected store unreadableData failure, got \(error)")
        }

        XCTAssertEqual(try Data(contentsOf: url), corruptData)
    }

    func testWidgetPanelPreferenceDefaultsClosedAndPersists() {
        let suiteName = "StudyTrackerTests.panel.\(UUID().uuidString)"
        guard let defaults = UserDefaults(suiteName: suiteName) else {
            XCTFail("Could not create isolated UserDefaults suite.")
            return
        }
        defer { defaults.removePersistentDomain(forName: suiteName) }

        XCTAssertFalse(StudyWidgetPanelPreference.isOpen(defaults: defaults))
        StudyWidgetPanelPreference.setOpen(true, defaults: defaults)
        XCTAssertTrue(StudyWidgetPanelPreference.isOpen(defaults: defaults))
        StudyWidgetPanelPreference.setOpen(false, defaults: defaults)
        XCTAssertFalse(StudyWidgetPanelPreference.isOpen(defaults: defaults))
    }

    func testWidgetSwitchSubjectCyclesAndReportsStoreFailure() throws {
        let url = TestSupport.makeTemporaryStoreURL()
        defer { TestSupport.removeTemporaryStore(at: url) }

        guard let withFirst = storeSuccess(
            StudyStore.addSubject(named: "UPSC Class", at: url, fileManager: fileManager)
        ), let first = withFirst.subjects.first,
              let withSecond = storeSuccess(
            StudyStore.addSubject(named: "Python Learning", at: url, fileManager: fileManager)
        ), let second = withSecond.subjects.last else {
            return
        }
        XCTAssertEqual(withSecond.selectedSubjectID, first.id)

        guard let switched = successValue(
            StudyWidgetActions.switchSubject(step: 1, at: url, fileManager: fileManager)
        ) else { return }
        XCTAssertEqual(switched.selectedSubjectID, second.id)

        let corruptData = Data("not json".utf8)
        try TestSupport.writeRawFile(corruptData, to: url)

        let result = StudyWidgetActions.switchSubject(step: 1, at: url, fileManager: fileManager)
        switch result {
        case .success:
            XCTFail("Expected switching on a corrupt file to fail.")
        case .failure(.store(.unreadableData)):
            break
        case .failure(let error):
            XCTFail("Expected store unreadableData failure, got \(error)")
        }
        XCTAssertEqual(try Data(contentsOf: url), corruptData)
    }
}
