import XCTest
import Darwin

final class DataReliabilityTests: XCTestCase {
    private let calendar = TestSupport.makeCalendar()
    private let fileManager = FileManager.default

    private func date(_ year: Int, _ month: Int, _ day: Int, hour: Int = 12) -> Date {
        TestSupport.date(year: year, month: month, day: day, hour: hour, calendar: calendar)
    }

    private func dayKey(_ year: Int, _ month: Int, _ day: Int) -> String {
        TestSupport.dayKey(year: year, month: month, day: day, calendar: calendar)
    }

    // MARK: - First-launch defaults

    func testFirstLaunchSeedsDefaultsOnlyWhenFileIsMissing() throws {
        let url = TestSupport.makeTemporaryStoreURL()
        defer { TestSupport.removeTemporaryStore(at: url) }

        XCTAssertFalse(fileManager.fileExists(atPath: url.path))

        guard let initial = storeSuccess(
            StudyStore.loadOrCreateInitialFile(at: url, fileManager: fileManager)
        ) else { return }

        XCTAssertEqual(
            initial.subjects.map(\.name),
            ["UPSC Class", "Python Learning", "Project Work", "UPSC Notes", "Exam Study"]
        )
        XCTAssertEqual(Set(initial.subjects.map(\.id)).count, 5)
        XCTAssertEqual(initial.selectedSubjectID, initial.subjects.first?.id)
        XCTAssertTrue(initial.subjects.allSatisfy { $0.marks.isEmpty })
        XCTAssertTrue(fileManager.fileExists(atPath: url.path))

        guard let loaded = loadedStoreDocument(at: url, fileManager: fileManager) else { return }
        XCTAssertEqual(loaded, initial)

        let rawBefore = try Data(contentsOf: url)
        guard let secondLoad = storeSuccess(
            StudyStore.loadOrCreateInitialFile(at: url, fileManager: fileManager)
        ) else { return }
        XCTAssertEqual(secondLoad, initial)
        XCTAssertEqual(try Data(contentsOf: url), rawBefore)
    }

    func testValidEmptyDocumentIsNeverReseeded() throws {
        let url = TestSupport.makeTemporaryStoreURL()
        defer { TestSupport.removeTemporaryStore(at: url) }

        guard let seeded = storeSuccess(
            StudyStore.loadOrCreateInitialFile(at: url, fileManager: fileManager)
        ) else { return }

        for subject in seeded.subjects {
            guard let afterDelete = storeSuccess(
                StudyStore.deleteSubject(id: subject.id, at: url, fileManager: fileManager)
            ) else { return }
            XCTAssertFalse(afterDelete.subjects.contains { $0.id == subject.id })
        }

        guard let emptied = loadedStoreDocument(at: url, fileManager: fileManager) else { return }
        XCTAssertTrue(emptied.subjects.isEmpty)
        XCTAssertNil(emptied.selectedSubjectID)

        let rawEmpty = try Data(contentsOf: url)

        // Simulate a relaunch after deleting every subject.
        guard let afterRelaunch = storeSuccess(
            StudyStore.loadOrCreateInitialFile(at: url, fileManager: fileManager)
        ) else { return }
        XCTAssertEqual(afterRelaunch.subjects.count, 0)
        XCTAssertNil(afterRelaunch.selectedSubjectID)
        XCTAssertEqual(try Data(contentsOf: url), rawEmpty)

        guard let afterSecondRelaunch = storeSuccess(
            StudyStore.loadOrCreateInitialFile(at: url, fileManager: fileManager)
        ) else { return }
        XCTAssertEqual(afterSecondRelaunch.subjects.count, 0)
        XCTAssertNil(afterSecondRelaunch.selectedSubjectID)
        XCTAssertEqual(try Data(contentsOf: url), rawEmpty)
    }

    func testValidEmptyDocumentOnDiskIsLoadedWithoutSeeding() throws {
        let url = TestSupport.makeTemporaryStoreURL()
        defer { TestSupport.removeTemporaryStore(at: url) }

        let emptyDocument = StudyDocument(updatedAt: Date(timeIntervalSince1970: 1_800_000_000))
        let emptyData = try StudyStore.encode(emptyDocument)
        try TestSupport.writeRawFile(emptyData, to: url)

        guard let loaded = storeSuccess(
            StudyStore.loadOrCreateInitialFile(at: url, fileManager: fileManager)
        ) else { return }

        XCTAssertTrue(loaded.subjects.isEmpty)
        XCTAssertNil(loaded.selectedSubjectID)
        XCTAssertEqual(try Data(contentsOf: url), emptyData)
    }

    func testConcurrentInitialLoadsSeedDefaultsExactlyOnce() {
        let url = TestSupport.makeTemporaryStoreURL()
        defer { TestSupport.removeTemporaryStore(at: url) }

        let workerCount = 10
        let queue = DispatchQueue(label: "StudyTrackerTests.concurrent.seed", attributes: .concurrent)
        let group = DispatchGroup()
        let results = ProtectedValue<[Result<StudyDocument, StudyStoreError>]>([])

        for _ in 0..<workerCount {
            group.enter()
            queue.async {
                defer { group.leave() }
                let result = StudyStore.loadOrCreateInitialFile(at: url, fileManager: .default)
                results.withLock { $0.append(result) }
            }
        }

        XCTAssertEqual(group.wait(timeout: .now() + 20), .success)

        let captured = results.withLock { $0 }
        XCTAssertEqual(captured.count, workerCount)

        guard let finalDocument = loadedStoreDocument(at: url, fileManager: fileManager) else { return }
        XCTAssertEqual(finalDocument.subjects.map(\.name), StudyStore.defaultSubjectNames)
        XCTAssertEqual(Set(finalDocument.subjects.map(\.id)).count, StudyStore.defaultSubjectNames.count)

        var successCount = 0
        for result in captured {
            switch result {
            case .success(let document):
                successCount += 1
                XCTAssertEqual(document, finalDocument, "Every concurrent caller should observe the same seeded file.")
            case .failure(let error):
                XCTFail("Concurrent initial load failed: \(error)")
            }
        }
        XCTAssertEqual(successCount, workerCount)
    }

    // MARK: - Concurrency and lost updates

    func testConcurrentSubjectAddsDoNotLoseUpdates() {
        let url = TestSupport.makeTemporaryStoreURL()
        defer { TestSupport.removeTemporaryStore(at: url) }

        let workerCount = 30
        let queue = DispatchQueue(label: "StudyTrackerTests.concurrent.adds", attributes: .concurrent)
        let group = DispatchGroup()
        let failures = ProtectedValue<[String]>([])
        let successCount = ProtectedValue<Int>(0)

        for index in 0..<workerCount {
            let name = String(format: "Subject %02d", index)
            group.enter()
            queue.async {
                defer { group.leave() }
                switch StudyStore.addSubject(named: name, at: url, fileManager: .default) {
                case .success:
                    successCount.withLock { $0 += 1 }
                case .failure(let error):
                    failures.withLock { $0.append("\(name): \(error)") }
                }
            }
        }

        XCTAssertEqual(group.wait(timeout: .now() + 30), .success)
        XCTAssertEqual(failures.withLock { $0 }, [])
        XCTAssertEqual(successCount.withLock { $0 }, workerCount)

        guard let loaded = loadedStoreDocument(at: url, fileManager: fileManager) else { return }
        let expectedNames = Set((0..<workerCount).map { String(format: "Subject %02d", $0) })
        XCTAssertEqual(loaded.subjects.count, workerCount)
        XCTAssertEqual(Set(loaded.subjects.map(\.name)), expectedNames)
        XCTAssertNotNil(loaded.selectedSubjectID)
        XCTAssertTrue(loaded.subjects.contains { $0.id == loaded.selectedSubjectID })
    }

    func testSimultaneousWidgetStyleMutationsPreserveMarksAndSelection() {
        let url = TestSupport.makeTemporaryStoreURL()
        defer { TestSupport.removeTemporaryStore(at: url) }

        guard let withA = storeSuccess(StudyStore.addSubject(named: "UPSC Class", at: url, fileManager: fileManager)),
              let subjectA = withA.subjects.first,
              let withB = storeSuccess(StudyStore.addSubject(named: "Python Learning", at: url, fileManager: fileManager)),
              let subjectB = withB.subjects.last,
              storeSuccess(StudyStore.addSubject(named: "Project Work", at: url, fileManager: fileManager)) != nil else {
            return
        }
        XCTAssertEqual(withB.selectedSubjectID, subjectA.id)

        let now = date(2026, 12, 16, hour: 15)
        let markDays = (1...20).map { date(2026, 11, $0) }
        let cycleCount = 10

        let queue = DispatchQueue(label: "StudyTrackerTests.concurrent.widget-writes", attributes: .concurrent)
        let group = DispatchGroup()
        let failures = ProtectedValue<[String]>([])
        let successCount = ProtectedValue<Int>(0)

        for (index, day) in markDays.enumerated() {
            group.enter()
            queue.async {
                defer { group.leave() }
                let result = StudyStore.setMark(
                    subjectID: subjectA.id,
                    day: day,
                    mark: .complete,
                    now: now,
                    calendar: self.calendar,
                    at: url,
                    fileManager: .default
                )
                switch result {
                case .success:
                    successCount.withLock { $0 += 1 }
                case .failure(let error):
                    failures.withLock { $0.append("mark \(index): \(error)") }
                }
            }
        }

        for index in 0..<cycleCount {
            group.enter()
            queue.async {
                defer { group.leave() }
                switch StudyStore.cycleSelectedSubject(step: 1, at: url, fileManager: .default) {
                case .success:
                    successCount.withLock { $0 += 1 }
                case .failure(let error):
                    failures.withLock { $0.append("cycle \(index): \(error)") }
                }
            }
        }

        XCTAssertEqual(group.wait(timeout: .now() + 30), .success)
        XCTAssertEqual(failures.withLock { $0 }, [])
        XCTAssertEqual(successCount.withLock { $0 }, markDays.count + cycleCount)

        guard let loaded = loadedStoreDocument(at: url, fileManager: fileManager) else { return }

        guard let markedSubject = loaded.subject(withID: subjectA.id) else {
            XCTFail("Expected the marked subject to exist.")
            return
        }
        let expectedKeys = Set((1...20).map { dayKey(2026, 11, $0) })
        XCTAssertEqual(Set(markedSubject.marks.keys), expectedKeys)
        XCTAssertTrue(markedSubject.marks.values.allSatisfy { $0 == .complete })

        // 10 forward cycles across 3 subjects from index 0 land on index 1.
        XCTAssertEqual(loaded.selectedSubjectID, subjectB.id)
        XCTAssertEqual(loaded.subjects.count, 3)
    }

    func testConcurrentReadsNeverObservePartialWrites() {
        let url = TestSupport.makeTemporaryStoreURL()
        defer { TestSupport.removeTemporaryStore(at: url) }

        guard storeSuccess(StudyStore.addSubject(named: "Seed", at: url, fileManager: fileManager)) != nil else {
            return
        }

        let writeCount = 25
        let readCount = 60
        let queue = DispatchQueue(label: "StudyTrackerTests.concurrent.read-write", attributes: .concurrent)
        let group = DispatchGroup()
        let failures = ProtectedValue<[String]>([])

        for index in 0..<writeCount {
            let name = String(format: "Writer %02d", index)
            group.enter()
            queue.async {
                defer { group.leave() }
                if case .failure(let error) = StudyStore.addSubject(named: name, at: url, fileManager: .default) {
                    failures.withLock { $0.append("write \(name): \(error)") }
                }
            }
        }

        for index in 0..<readCount {
            group.enter()
            queue.async {
                defer { group.leave() }
                if case .failed(let message) = StudyStore.read(from: url, fileManager: .default) {
                    failures.withLock { $0.append("read \(index): \(message)") }
                }
            }
        }

        XCTAssertEqual(group.wait(timeout: .now() + 30), .success)
        XCTAssertEqual(failures.withLock { $0 }, [])

        guard let loaded = loadedStoreDocument(at: url, fileManager: fileManager) else { return }
        XCTAssertEqual(loaded.subjects.count, writeCount + 1)
    }

    func testExternalLockBlocksMutationUntilReleased() {
        let url = TestSupport.makeTemporaryStoreURL()
        defer { TestSupport.removeTemporaryStore(at: url) }

        guard storeSuccess(StudyStore.addSubject(named: "Initial", at: url, fileManager: fileManager)) != nil else {
            return
        }

        let lockURL = StudyStore.lockFileURL(for: url)
        let descriptor = open(lockURL.path, O_RDWR | O_CREAT, S_IRUSR | S_IWUSR)
        XCTAssertGreaterThanOrEqual(descriptor, 0)
        guard descriptor >= 0 else { return }

        var lockIsOpen = true
        defer {
            if lockIsOpen {
                _ = flock(descriptor, LOCK_UN)
                close(descriptor)
            }
        }

        XCTAssertEqual(flock(descriptor, LOCK_EX), 0)

        let started = DispatchSemaphore(value: 0)
        let finished = DispatchSemaphore(value: 0)
        let resultBox = ProtectedValue<Result<StudyDocument, StudyStoreError>?>(nil)

        DispatchQueue.global(qos: .userInitiated).async {
            started.signal()
            let result = StudyStore.addSubject(named: "After Lock", at: url, fileManager: .default)
            resultBox.withLock { $0 = result }
            finished.signal()
        }

        XCTAssertEqual(started.wait(timeout: .now() + 2), .success)
        XCTAssertEqual(
            finished.wait(timeout: .now() + 0.3),
            .timedOut,
            "Mutation completed while another process-style lock holder was active."
        )

        XCTAssertEqual(flock(descriptor, LOCK_UN), 0)
        close(descriptor)
        lockIsOpen = false

        XCTAssertEqual(finished.wait(timeout: .now() + 5), .success)
        guard let result = resultBox.withLock({ $0 }) else {
            XCTFail("Expected a mutation result.")
            return
        }
        _ = storeSuccess(result)

        guard let loaded = loadedStoreDocument(at: url, fileManager: fileManager) else { return }
        XCTAssertTrue(loaded.subjects.contains { $0.name == "After Lock" })
    }

    // MARK: - Persistence precision and failed writes

    func testReturnedDocumentMatchesPersistedDocumentExactly() {
        let url = TestSupport.makeTemporaryStoreURL()
        defer { TestSupport.removeTemporaryStore(at: url) }

        guard let afterAdd = storeSuccess(
            StudyStore.addSubject(named: "UPSC Class", at: url, fileManager: fileManager)
        ), let subject = afterAdd.subjects.first else { return }

        XCTAssertEqual(
            afterAdd.subjects.first?.createdAt.timeIntervalSince1970,
            afterAdd.subjects.first?.createdAt.timeIntervalSince1970.rounded(.down)
        )
        XCTAssertEqual(loadedStoreDocument(at: url, fileManager: fileManager), afterAdd)

        let now = Date()
        guard let afterMark = storeSuccess(
            StudyStore.setMark(
                subjectID: subject.id,
                day: now,
                mark: .complete,
                now: now,
                calendar: calendar,
                at: url,
                fileManager: fileManager
            )
        ) else { return }

        XCTAssertEqual(afterMark.updatedAt.timeIntervalSince1970, afterMark.updatedAt.timeIntervalSince1970.rounded(.down))
        XCTAssertEqual(loadedStoreDocument(at: url, fileManager: fileManager), afterMark)
    }

    func testFractionalSecondDatesNormalizeBeforeRoundTrip() throws {
        let fractionalDate = Date(timeIntervalSince1970: 1_800_000_000.875)
        let subjectID = UUID()
        let document = StudyDocument(
            subjects: [Subject(id: subjectID, name: "UPSC Class", createdAt: fractionalDate)],
            selectedSubjectID: subjectID,
            updatedAt: fractionalDate
        )

        let data = try StudyStore.encode(document)
        let decoded = try StudyStore.decode(data)
        let expectedDate = Date(timeIntervalSince1970: 1_800_000_000)

        XCTAssertEqual(decoded.updatedAt, expectedDate)
        XCTAssertEqual(decoded.subjects.first?.createdAt, expectedDate)
        XCTAssertEqual(decoded, document.normalizedForPersistence())
    }

    func testReadOnlyDirectoryCausesWriteFailureAndLeavesFileUntouched() throws {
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

        let now = date(2026, 12, 16, hour: 15)
        let result = StudyStore.setMark(
            subjectID: subject.id,
            day: now,
            mark: .complete,
            now: now,
            calendar: calendar,
            at: url,
            fileManager: fileManager
        )

        switch result {
        case .success:
            XCTFail("Expected a write failure in a read-only directory.")
        case .failure(let error):
            guard case .writeFailed(let detail) = error else {
                XCTFail("Expected writeFailed, got \(error)")
                return
            }
            XCTAssertFalse(detail.isEmpty)
        }

        XCTAssertEqual(try Data(contentsOf: url), before)
    }
}
