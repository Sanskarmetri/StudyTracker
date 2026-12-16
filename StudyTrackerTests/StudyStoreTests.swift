import XCTest

final class StudyStoreTests: XCTestCase {
    private let calendar = TestSupport.makeCalendar()
    private let fileManager = FileManager.default

    private func date(_ year: Int, _ month: Int, _ day: Int, hour: Int = 12) -> Date {
        TestSupport.date(year: year, month: month, day: day, hour: hour, calendar: calendar)
    }

    private func dayKey(_ year: Int, _ month: Int, _ day: Int) -> String {
        TestSupport.dayKey(year: year, month: month, day: day, calendar: calendar)
    }

    private func loadedDocument(at url: URL) -> StudyDocument? {
        switch StudyStore.read(from: url, fileManager: fileManager) {
        case .loaded(let document):
            return document
        case .missing:
            XCTFail("Expected a data file at \(url.path), but it is missing.")
            return nil
        case .failed(let message):
            XCTFail("Expected a readable data file, got: \(message)")
            return nil
        }
    }

    // MARK: - Initial file

    func testMissingFileCreatesInitialDocument() {
        let url = TestSupport.makeTemporaryStoreURL()
        defer { TestSupport.removeTemporaryStore(at: url) }

        XCTAssertFalse(fileManager.fileExists(atPath: url.path))

        guard let created = storeSuccess(StudyStore.loadOrCreateInitialFile(at: url, fileManager: fileManager)) else {
            return
        }

        XCTAssertEqual(created.schemaVersion, StudyDocument.currentSchemaVersion)
        XCTAssertEqual(
            created.subjects.map(\.name),
            ["UPSC Class", "Python Learning", "Project Work", "UPSC Notes", "Exam Study"]
        )
        XCTAssertEqual(created.selectedSubjectID, created.subjects.first?.id)
        XCTAssertTrue(created.subjects.allSatisfy { $0.marks.isEmpty })
        XCTAssertTrue(fileManager.fileExists(atPath: url.path))

        guard let loaded = loadedDocument(at: url) else { return }
        XCTAssertEqual(loaded, created)
    }

    func testLoadOrCreateDoesNotRewriteExistingValidFile() throws {
        let url = TestSupport.makeTemporaryStoreURL()
        defer { TestSupport.removeTemporaryStore(at: url) }

        _ = storeSuccess(StudyStore.addSubject(named: "UPSC Class", at: url, fileManager: fileManager))
        let before = try Data(contentsOf: url)

        guard let existing = storeSuccess(StudyStore.loadOrCreateInitialFile(at: url, fileManager: fileManager)) else {
            return
        }
        let after = try Data(contentsOf: url)

        XCTAssertEqual(existing.subjects.map(\.name), ["UPSC Class"])
        XCTAssertEqual(before, after)
    }

    // MARK: - Subject creation and validation

    func testAddSubjectTrimsNameSelectsFirstSubjectAndPersists() {
        let url = TestSupport.makeTemporaryStoreURL()
        defer { TestSupport.removeTemporaryStore(at: url) }

        guard let first = storeSuccess(
            StudyStore.addSubject(named: "  UPSC Class  ", at: url, fileManager: fileManager)
        ) else { return }

        XCTAssertEqual(first.subjects.count, 1)
        XCTAssertEqual(first.subjects.first?.name, "UPSC Class")
        XCTAssertEqual(first.selectedSubjectID, first.subjects.first?.id)
        XCTAssertEqual(first.subjects.first?.marks.isEmpty, true)

        guard let second = storeSuccess(
            StudyStore.addSubject(named: "Python Learning", at: url, fileManager: fileManager)
        ) else { return }

        XCTAssertEqual(second.subjects.map(\.name), ["UPSC Class", "Python Learning"])
        XCTAssertEqual(second.selectedSubjectID, first.subjects.first?.id)

        guard let loaded = loadedDocument(at: url) else { return }
        XCTAssertEqual(loaded.subjects.map(\.id), second.subjects.map(\.id))
        XCTAssertEqual(loaded.subjects.map(\.name), ["UPSC Class", "Python Learning"])
        XCTAssertEqual(loaded.selectedSubjectID, second.selectedSubjectID)
    }

    func testDuplicateNamesAreRejectedCaseAndDiacriticInsensitively() throws {
        let url = TestSupport.makeTemporaryStoreURL()
        defer { TestSupport.removeTemporaryStore(at: url) }

        _ = storeSuccess(StudyStore.addSubject(named: "Café Notes", at: url, fileManager: fileManager))
        let before = try Data(contentsOf: url)

        assertStoreFailure(
            StudyStore.addSubject(named: "  CAFE NOTES  ", at: url, fileManager: fileManager),
            .duplicateName
        )

        let after = try Data(contentsOf: url)
        XCTAssertEqual(before, after)
        XCTAssertEqual(loadedDocument(at: url)?.subjects.count, 1)
    }

    func testEmptyAndOverlongNamesAreRejectedWithoutCreatingAFile() {
        let url = TestSupport.makeTemporaryStoreURL()
        defer { TestSupport.removeTemporaryStore(at: url) }

        assertStoreFailure(
            StudyStore.addSubject(named: "   \n ", at: url, fileManager: fileManager),
            .emptyName
        )
        assertStoreFailure(
            StudyStore.addSubject(named: String(repeating: "a", count: StudyStore.maximumNameLength + 1), at: url, fileManager: fileManager),
            .nameTooLong
        )

        XCTAssertFalse(fileManager.fileExists(atPath: url.path))
        XCTAssertEqual(StudyStore.read(from: url, fileManager: fileManager), .missing)
    }

    func testMaximumLengthNameIsAccepted() {
        let url = TestSupport.makeTemporaryStoreURL()
        defer { TestSupport.removeTemporaryStore(at: url) }

        let name = String(repeating: "a", count: StudyStore.maximumNameLength)
        guard let document = storeSuccess(
            StudyStore.addSubject(named: name, at: url, fileManager: fileManager)
        ) else { return }

        XCTAssertEqual(document.subjects.first?.name, name)
    }

    // MARK: - Rename and delete

    func testRenameSubjectPreservesMarksAndRejectsDuplicateOrMissingSubjects() {
        let url = TestSupport.makeTemporaryStoreURL()
        defer { TestSupport.removeTemporaryStore(at: url) }

        guard let created = storeSuccess(
            StudyStore.addSubject(named: "UPSC Class", at: url, fileManager: fileManager)
        ), let subject = created.subjects.first else { return }

        _ = storeSuccess(
            StudyStore.setMark(
                subjectID: subject.id,
                day: date(2026, 12, 15),
                mark: .complete,
                now: date(2026, 12, 16),
                calendar: calendar,
                at: url,
                fileManager: fileManager
            )
        )

        guard let renamed = storeSuccess(
            StudyStore.renameSubject(id: subject.id, to: "  UPSC Notes  ", at: url, fileManager: fileManager)
        ) else { return }

        XCTAssertEqual(renamed.subjects.first?.name, "UPSC Notes")
        XCTAssertEqual(renamed.subjects.first?.marks[dayKey(2026, 12, 15)], .complete)
        XCTAssertEqual(renamed.selectedSubjectID, subject.id)

        assertStoreFailure(
            StudyStore.renameSubject(id: UUID(), to: "Another Name", at: url, fileManager: fileManager),
            .subjectNotFound
        )

        _ = storeSuccess(StudyStore.addSubject(named: "Python Learning", at: url, fileManager: fileManager))
        assertStoreFailure(
            StudyStore.renameSubject(id: subject.id, to: "  python learning  ", at: url, fileManager: fileManager),
            .duplicateName
        )

        XCTAssertEqual(loadedDocument(at: url)?.subjects.first?.name, "UPSC Notes")
    }

    func testRenameAllowsKeepingTheSameNameAndTrimsWhitespace() {
        let url = TestSupport.makeTemporaryStoreURL()
        defer { TestSupport.removeTemporaryStore(at: url) }

        guard let created = storeSuccess(
            StudyStore.addSubject(named: "UPSC Class", at: url, fileManager: fileManager)
        ), let subject = created.subjects.first else { return }

        guard let renamed = storeSuccess(
            StudyStore.renameSubject(id: subject.id, to: "  UPSC Class  ", at: url, fileManager: fileManager)
        ) else { return }

        XCTAssertEqual(renamed.subjects.first?.name, "UPSC Class")
    }

    func testDeleteSubjectUpdatesSelectionAndRemovesHistory() {
        let url = TestSupport.makeTemporaryStoreURL()
        defer { TestSupport.removeTemporaryStore(at: url) }

        guard let withFirst = storeSuccess(
            StudyStore.addSubject(named: "UPSC Class", at: url, fileManager: fileManager)
        ), let first = withFirst.subjects.first else { return }
        guard let withSecond = storeSuccess(
            StudyStore.addSubject(named: "Python Learning", at: url, fileManager: fileManager)
        ), withSecond.subjects.count == 2 else { return }
        let second = withSecond.subjects[1]

        _ = storeSuccess(
            StudyStore.setMark(
                subjectID: first.id,
                day: date(2026, 12, 15),
                mark: .complete,
                now: date(2026, 12, 16),
                calendar: calendar,
                at: url,
                fileManager: fileManager
            )
        )

        guard let afterFirstDelete = storeSuccess(
            StudyStore.deleteSubject(id: first.id, at: url, fileManager: fileManager)
        ) else { return }

        XCTAssertEqual(afterFirstDelete.subjects.map(\.id), [second.id])
        XCTAssertEqual(afterFirstDelete.selectedSubjectID, second.id)

        assertStoreFailure(
            StudyStore.deleteSubject(id: UUID(), at: url, fileManager: fileManager),
            .subjectNotFound
        )

        guard let afterLastDelete = storeSuccess(
            StudyStore.deleteSubject(id: second.id, at: url, fileManager: fileManager)
        ) else { return }

        XCTAssertTrue(afterLastDelete.subjects.isEmpty)
        XCTAssertNil(afterLastDelete.selectedSubjectID)
        XCTAssertEqual(loadedDocument(at: url)?.subjects.isEmpty, true)
    }

    // MARK: - Selection

    func testSelectAndCycleSubjectsKeepsValidSelection() {
        let url = TestSupport.makeTemporaryStoreURL()
        defer { TestSupport.removeTemporaryStore(at: url) }

        guard let a = storeSuccess(StudyStore.addSubject(named: "A", at: url, fileManager: fileManager))?.subjects.first,
              let b = storeSuccess(StudyStore.addSubject(named: "B", at: url, fileManager: fileManager))?.subjects.last,
              let c = storeSuccess(StudyStore.addSubject(named: "C", at: url, fileManager: fileManager))?.subjects.last else {
            return
        }

        XCTAssertEqual(StudyStore.cycleSelectedSubject(step: 1, at: url, fileManager: fileManager).value?.selectedSubjectID, b.id)
        XCTAssertEqual(StudyStore.cycleSelectedSubject(step: 1, at: url, fileManager: fileManager).value?.selectedSubjectID, c.id)
        XCTAssertEqual(StudyStore.cycleSelectedSubject(step: 1, at: url, fileManager: fileManager).value?.selectedSubjectID, a.id)
        XCTAssertEqual(StudyStore.cycleSelectedSubject(step: -1, at: url, fileManager: fileManager).value?.selectedSubjectID, c.id)
        XCTAssertEqual(StudyStore.selectSubject(id: b.id, at: url, fileManager: fileManager).value?.selectedSubjectID, b.id)

        assertStoreFailure(
            StudyStore.selectSubject(id: UUID(), at: url, fileManager: fileManager),
            .subjectNotFound
        )
        XCTAssertEqual(loadedDocument(at: url)?.selectedSubjectID, b.id)
    }

    // MARK: - Marks and persistence

    func testSetMarkPersistsAllStatusesAndClearRemovesMark() {
        let url = TestSupport.makeTemporaryStoreURL()
        defer { TestSupport.removeTemporaryStore(at: url) }

        guard let created = storeSuccess(
            StudyStore.addSubject(named: "UPSC Class", at: url, fileManager: fileManager)
        ), let subject = created.subjects.first else { return }

        let now = date(2026, 12, 16, hour: 15)
        _ = storeSuccess(
            StudyStore.setMark(subjectID: subject.id, day: date(2026, 12, 16, hour: 23), mark: .complete, now: date(2026, 12, 16, hour: 1), calendar: calendar, at: url, fileManager: fileManager)
        )
        _ = storeSuccess(
            StudyStore.setMark(subjectID: subject.id, day: date(2026, 12, 15), mark: .lazyFellow, now: now, calendar: calendar, at: url, fileManager: fileManager)
        )
        _ = storeSuccess(
            StudyStore.setMark(subjectID: subject.id, day: date(2026, 12, 14), mark: .incomplete, now: now, calendar: calendar, at: url, fileManager: fileManager)
        )

        guard let marked = loadedDocument(at: url)?.subject(withID: subject.id) else {
            XCTFail("Expected the marked subject to be persisted.")
            return
        }
        XCTAssertEqual(marked.marks[dayKey(2026, 12, 16)], .complete)
        XCTAssertEqual(marked.marks[dayKey(2026, 12, 15)], .lazyFellow)
        XCTAssertEqual(marked.marks[dayKey(2026, 12, 14)], .incomplete)
        XCTAssertEqual(marked.marks.count, 3)

        _ = storeSuccess(
            StudyStore.setMark(subjectID: subject.id, day: date(2026, 12, 15), mark: nil, now: now, calendar: calendar, at: url, fileManager: fileManager)
        )

        guard let cleared = loadedDocument(at: url)?.subject(withID: subject.id) else {
            XCTFail("Expected the subject to remain after clearing a mark.")
            return
        }
        XCTAssertNil(cleared.marks[dayKey(2026, 12, 15)])
        XCTAssertEqual(cleared.marks.count, 2)
    }

    func testSetMarkRejectsFutureDatesWithoutTouchingTheFile() throws {
        let url = TestSupport.makeTemporaryStoreURL()
        defer { TestSupport.removeTemporaryStore(at: url) }

        guard let created = storeSuccess(
            StudyStore.addSubject(named: "UPSC Class", at: url, fileManager: fileManager)
        ), let subject = created.subjects.first else { return }

        let now = date(2026, 12, 16, hour: 23)
        _ = storeSuccess(
            StudyStore.setMark(subjectID: subject.id, day: date(2026, 12, 16), mark: .complete, now: now, calendar: calendar, at: url, fileManager: fileManager)
        )
        let before = try Data(contentsOf: url)

        assertStoreFailure(
            StudyStore.setMark(subjectID: subject.id, day: date(2026, 12, 17), mark: .complete, now: now, calendar: calendar, at: url, fileManager: fileManager),
            .futureDateNotAllowed
        )

        let after = try Data(contentsOf: url)
        XCTAssertEqual(before, after)
        guard let loaded = loadedDocument(at: url)?.subject(withID: subject.id) else { return }
        XCTAssertEqual(loaded.marks.count, 1)
        XCTAssertNil(loaded.marks[dayKey(2026, 12, 17)])
    }

    func testSetMarkRejectsUnknownSubject() {
        let url = TestSupport.makeTemporaryStoreURL()
        defer { TestSupport.removeTemporaryStore(at: url) }

        _ = storeSuccess(StudyStore.addSubject(named: "UPSC Class", at: url, fileManager: fileManager))
        assertStoreFailure(
            StudyStore.setMark(
                subjectID: UUID(),
                day: date(2026, 12, 16),
                mark: .complete,
                now: date(2026, 12, 16),
                calendar: calendar,
                at: url,
                fileManager: fileManager
            ),
            .subjectNotFound
        )
    }

    func testJSONRoundTripPreservesTheDocument() throws {
        let subjectID = UUID()
        let createdAt = Date(timeIntervalSince1970: 1_800_000_000)
        let updatedAt = Date(timeIntervalSince1970: 1_800_003_600)
        let subject = Subject(
            id: subjectID,
            name: "UPSC Class",
            createdAt: createdAt,
            marks: [
                "2024-02-29": .complete,
                "2024-03-01": .lazyFellow,
                "2024-03-02": .incomplete
            ]
        )
        let document = StudyDocument(
            subjects: [subject],
            selectedSubjectID: subjectID,
            updatedAt: updatedAt
        )

        let data = try StudyStore.encode(document)
        let decoded = try StudyStore.decode(data)

        XCTAssertEqual(decoded, document)
        XCTAssertEqual(decoded.subjects.first?.marks["2024-02-29"], .complete)

        let rawObject = try JSONSerialization.jsonObject(with: data)
        guard let dictionary = rawObject as? [String: Any] else {
            XCTFail("Expected the top-level JSON object to be a dictionary.")
            return
        }
        XCTAssertEqual(dictionary["schemaVersion"] as? Int, StudyDocument.currentSchemaVersion)
        XCTAssertNotNil(dictionary["subjects"])
        XCTAssertEqual(dictionary["selectedSubjectID"] as? String, subjectID.uuidString)
        XCTAssertNotNil(dictionary["updatedAt"])
    }

    // MARK: - Corruption, empty files, and unsupported schemas

    func testEmptyFileIsProtectedFromAllWrites() throws {
        let url = TestSupport.makeTemporaryStoreURL()
        defer { TestSupport.removeTemporaryStore(at: url) }

        try TestSupport.writeRawFile(Data(), to: url)

        guard case .failed(let readMessage) = StudyStore.read(from: url, fileManager: fileManager) else {
            XCTFail("Expected reading an empty file to fail.")
            return
        }
        XCTAssertTrue(readMessage.contains("empty"), "Unexpected error: \(readMessage)")

        assertStoreFailure(StudyStore.loadOrCreateInitialFile(at: url, fileManager: fileManager)) {
            $0.contains("empty")
        }
        assertStoreFailure(StudyStore.addSubject(named: "UPSC Class", at: url, fileManager: fileManager)) {
            $0.contains("empty")
        }

        XCTAssertEqual(try Data(contentsOf: url), Data())
    }

    func testCorruptJSONIsNeverOverwritten() throws {
        let url = TestSupport.makeTemporaryStoreURL()
        defer { TestSupport.removeTemporaryStore(at: url) }

        let corruptData = Data("{ \"schemaVersion\": 1, \"subjects\": [".utf8)
        try TestSupport.writeRawFile(corruptData, to: url)

        guard case .failed = StudyStore.read(from: url, fileManager: fileManager) else {
            XCTFail("Expected reading corrupt JSON to fail.")
            return
        }

        assertStoreFailure(StudyStore.loadOrCreateInitialFile(at: url, fileManager: fileManager)) { message in
            !message.isEmpty
        }
        assertStoreFailure(StudyStore.addSubject(named: "UPSC Class", at: url, fileManager: fileManager)) { message in
            !message.isEmpty
        }
        assertStoreFailure(StudyStore.selectSubject(id: UUID(), at: url, fileManager: fileManager)) { message in
            !message.isEmpty
        }
        assertStoreFailure(
            StudyStore.setMark(
                subjectID: UUID(),
                day: date(2026, 12, 16),
                mark: .complete,
                now: date(2026, 12, 16),
                calendar: calendar,
                at: url,
                fileManager: fileManager
            )
        ) { message in
            !message.isEmpty
        }

        XCTAssertEqual(try Data(contentsOf: url), corruptData)
    }

    func testUnsupportedNewerSchemaIsRejectedAndPreserved() throws {
        let url = TestSupport.makeTemporaryStoreURL()
        defer { TestSupport.removeTemporaryStore(at: url) }

        let newerSchemaData = Data("""
        {
          "schemaVersion": 2,
          "subjects": [],
          "updatedAt": "2026-12-16T13:00:00Z"
        }
        """.utf8)
        try TestSupport.writeRawFile(newerSchemaData, to: url)

        guard case .failed(let readMessage) = StudyStore.read(from: url, fileManager: fileManager) else {
            XCTFail("Expected a newer schema version to fail reading.")
            return
        }
        XCTAssertTrue(readMessage.contains("newer schema version (2)"), "Unexpected error: \(readMessage)")

        assertStoreFailure(StudyStore.loadOrCreateInitialFile(at: url, fileManager: fileManager)) { message in
            message.contains("newer schema version (2)")
        }
        assertStoreFailure(StudyStore.addSubject(named: "UPSC Class", at: url, fileManager: fileManager)) { message in
            message.contains("newer schema version (2)")
        }

        XCTAssertThrowsError(try StudyStore.decode(newerSchemaData)) { error in
            XCTAssertTrue(
                error.localizedDescription.contains("newer schema version (2)"),
                "Unexpected decode error: \(error.localizedDescription)"
            )
        }
        XCTAssertEqual(try Data(contentsOf: url), newerSchemaData)
    }

    func testUnsupportedOlderSchemaIsRejectedAndPreserved() throws {
        let url = TestSupport.makeTemporaryStoreURL()
        defer { TestSupport.removeTemporaryStore(at: url) }

        let olderSchemaData = Data("""
        {
          "schemaVersion": 0,
          "subjects": [],
          "updatedAt": "2026-12-16T13:00:00Z"
        }
        """.utf8)
        try TestSupport.writeRawFile(olderSchemaData, to: url)

        guard case .failed(let readMessage) = StudyStore.read(from: url, fileManager: fileManager) else {
            XCTFail("Expected an unsupported schema version to fail reading.")
            return
        }
        XCTAssertTrue(readMessage.contains("unsupported schema version (0)"), "Unexpected error: \(readMessage)")

        assertStoreFailure(StudyStore.loadOrCreateInitialFile(at: url, fileManager: fileManager)) { message in
            message.contains("unsupported schema version (0)")
        }
        assertStoreFailure(StudyStore.addSubject(named: "UPSC Class", at: url, fileManager: fileManager)) { message in
            message.contains("unsupported schema version (0)")
        }
        XCTAssertThrowsError(try StudyStore.decode(olderSchemaData))
        XCTAssertEqual(try Data(contentsOf: url), olderSchemaData)
    }

    func testDecodeRejectsEmptyAndMalformedData() {
        XCTAssertThrowsError(try StudyStore.decode(Data()))
        XCTAssertThrowsError(try StudyStore.decode(Data("not json".utf8)))
        XCTAssertThrowsError(try StudyStore.decode(Data("{}".utf8)))
    }

    func testReadMissingFileReportsMissingWithoutCreatingIt() {
        let url = TestSupport.makeTemporaryStoreURL()
        defer { TestSupport.removeTemporaryStore(at: url) }

        XCTAssertEqual(StudyStore.read(from: url, fileManager: fileManager), .missing)
        XCTAssertFalse(fileManager.fileExists(atPath: url.path))
    }

    func testSubjectsForPickerReturnsSubjectsOrEmptyOnFailure() throws {
        let url = TestSupport.makeTemporaryStoreURL()
        defer { TestSupport.removeTemporaryStore(at: url) }

        XCTAssertTrue(StudyStore.subjectsForPicker(at: url, fileManager: fileManager).isEmpty)

        _ = storeSuccess(StudyStore.addSubject(named: "UPSC Class", at: url, fileManager: fileManager))
        _ = storeSuccess(StudyStore.addSubject(named: "Python Learning", at: url, fileManager: fileManager))
        XCTAssertEqual(
            StudyStore.subjectsForPicker(at: url, fileManager: fileManager).map(\.name),
            ["UPSC Class", "Python Learning"]
        )

        try TestSupport.writeRawFile(Data("{ broken".utf8), to: url)
        XCTAssertTrue(StudyStore.subjectsForPicker(at: url, fileManager: fileManager).isEmpty)
    }
}

private extension Result {
    var value: Success? {
        if case .success(let value) = self {
            return value
        }
        return nil
    }
}
