import Foundation
import Darwin

enum StudyStoreError: LocalizedError, Equatable {
    case containerUnavailable
    case unreadableData(String)
    case writeFailed(String)
    case emptyName
    case nameTooLong
    case duplicateName
    case subjectNotFound
    case futureDateNotAllowed

    var errorDescription: String? {
        switch self {
        case .containerUnavailable:
            return "The shared StudyTracker storage isn't available. Check the App Group entitlement."
        case .unreadableData(let detail):
            return "StudyTracker couldn't read its data file, so the file was left untouched. \(detail)"
        case .writeFailed(let detail):
            return "StudyTracker couldn't save your changes. \(detail)"
        case .emptyName:
            return "Enter a subject name."
        case .nameTooLong:
            return "Subject names can be up to \(StudyStore.maximumNameLength) characters."
        case .duplicateName:
            return "A subject with that name already exists."
        case .subjectNotFound:
            return "That subject no longer exists."
        case .futureDateNotAllowed:
            return "Future dates can't be marked."
        }
    }
}

enum StudyReadResult: Equatable {
    case loaded(StudyDocument)
    case missing
    case failed(String)
}

/// File-based store backed by one JSON file inside the shared App Group container.
///
/// Safety rules:
/// - If the file exists but cannot be read or decoded, no write is ever attempted.
/// - Reads and writes are synchronous and small; callers run them on the main thread
///   in the app, and from App Intent `perform()` in the widget.
enum StudyStore {
#if os(iOS)
    static let appGroupIdentifier = "group.com.sanskarmetri.studytracker"
#else
    static let appGroupIdentifier = "WXM6M3SVSD.com.sanskarmetri.studytracker"
#endif
    static let fileName = "study-data.json"
    static let maximumNameLength = 40

    /// Seeded only when the data file does not exist yet (first launch).
    static let defaultSubjectNames: [String] = [
        "UPSC Class",
        "Python Learning",
        "Project Work",
        "UPSC Notes",
        "Exam Study"
    ]

    // MARK: - Locations

    static func containerURL(fileManager: FileManager = .default) -> URL? {
        fileManager.containerURL(forSecurityApplicationGroupIdentifier: appGroupIdentifier)
    }

    static func dataFileURL(fileManager: FileManager = .default) -> URL? {
        containerURL(fileManager: fileManager)?.appendingPathComponent(fileName, isDirectory: false)
    }

    /// Sidecar file used solely with `flock(2)` to serialize app/widget mutations.
    /// The user data remains in the single `study-data.json` file.
    static func lockFileURL(for dataFileURL: URL) -> URL {
        dataFileURL
            .deletingLastPathComponent()
            .appendingPathComponent(".\(dataFileURL.lastPathComponent).lock", isDirectory: false)
    }

    // MARK: - Codec

    private static func makeDecoder() -> JSONDecoder {
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        return decoder
    }

    private static func makeEncoder() -> JSONEncoder {
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys, .withoutEscapingSlashes]
        encoder.dateEncodingStrategy = .iso8601
        return encoder
    }

    static func encode(_ document: StudyDocument) throws -> Data {
        try makeEncoder().encode(document.normalizedForPersistence())
    }

    static func decode(_ data: Data) throws -> StudyDocument {
        let document = try makeDecoder().decode(StudyDocument.self, from: data)
        guard document.schemaVersion <= StudyDocument.currentSchemaVersion else {
            throw StudyStoreError.unreadableData("The file uses a newer schema version (\(document.schemaVersion)).")
        }
        guard document.schemaVersion >= 1 else {
            throw StudyStoreError.unreadableData("The file uses an unsupported schema version (\(document.schemaVersion)).")
        }
        return document
    }

    // MARK: - Locking

    /// Runs `body` while holding an exclusive advisory lock on a sidecar file.
    /// The lock is held across the complete read → modify → atomic write cycle so
    /// the app and widget cannot lose each other's updates. `flock(2)` locks are
    /// kernel-managed and work across both threads and processes.
    private static func withExclusiveLock<T>(
        at dataFileURL: URL,
        fileManager: FileManager,
        _ body: () -> Result<T, StudyStoreError>
    ) -> Result<T, StudyStoreError> {
        let directory = dataFileURL.deletingLastPathComponent()
        if !fileManager.fileExists(atPath: directory.path) {
            do {
                try fileManager.createDirectory(at: directory, withIntermediateDirectories: true)
            } catch {
                return .failure(.writeFailed("Couldn't create the data directory. \(error.localizedDescription)"))
            }
        }

        let lockURL = lockFileURL(for: dataFileURL)
        let descriptor = open(lockURL.path, O_CREAT | O_RDWR | O_CLOEXEC, S_IRUSR | S_IWUSR)
        guard descriptor >= 0 else {
            return .failure(.writeFailed("Couldn't open the data lock. \(posixErrorDescription())"))
        }

        guard acquireExclusiveLock(descriptor) else {
            let detail = posixErrorDescription()
            close(descriptor)
            return .failure(.writeFailed("Couldn't acquire the data lock. \(detail)"))
        }

        defer {
            _ = flock(descriptor, LOCK_UN)
            close(descriptor)
        }

        return body()
    }

    private static func acquireExclusiveLock(_ descriptor: Int32) -> Bool {
        while true {
            if flock(descriptor, LOCK_EX) == 0 {
                return true
            }
            if errno == EINTR {
                continue
            }
            return false
        }
    }

    private static func posixErrorDescription() -> String {
        String(cString: strerror(errno))
    }

    // MARK: - Reading

    static func read(
        from url: URL? = StudyStore.dataFileURL(),
        fileManager: FileManager = .default
    ) -> StudyReadResult {
        guard let url else {
            return .failed(StudyStoreError.containerUnavailable.localizedDescription)
        }
        if !fileManager.fileExists(atPath: url.path) {
            return .missing
        }
        do {
            let data = try Data(contentsOf: url)
            if data.isEmpty {
                return .failed("The data file is empty.")
            }
            return .loaded(try decode(data))
        } catch {
            return .failed(error.localizedDescription)
        }
    }

    // MARK: - Writing

    private static func write(
        _ document: StudyDocument,
        to url: URL,
        fileManager: FileManager
    ) -> Result<Void, StudyStoreError> {
        // Refuse to overwrite an existing file that cannot be read or decoded.
        if fileManager.fileExists(atPath: url.path) {
            switch read(from: url, fileManager: fileManager) {
            case .failed(let message):
                return .failure(.unreadableData(message))
            case .loaded, .missing:
                break
            }
        }
        do {
            let directory = url.deletingLastPathComponent()
            if !fileManager.fileExists(atPath: directory.path) {
                try fileManager.createDirectory(at: directory, withIntermediateDirectories: true)
            }
            let data = try encode(document)
            try data.write(to: url, options: [.atomic])
            return .success(())
        } catch {
            return .failure(.writeFailed(error.localizedDescription))
        }
    }

    /// Reads the latest file from disk, applies `change`, and writes the result atomically.
    /// The complete read → modify → write cycle runs under an exclusive interprocess lock,
    /// so simultaneous app and widget mutations cannot discard each other's changes.
    /// Returns the persisted (timestamp-normalized) document on success.
    private static func mutate(
        at url: URL? = StudyStore.dataFileURL(),
        fileManager: FileManager = .default,
        _ change: (inout StudyDocument) -> StudyStoreError?
    ) -> Result<StudyDocument, StudyStoreError> {
        guard let url else { return .failure(.containerUnavailable) }

        return withExclusiveLock(at: url, fileManager: fileManager) {
            mutateWhileLocked(at: url, fileManager: fileManager, change)
        }
    }

    private static func mutateWhileLocked(
        at url: URL,
        fileManager: FileManager,
        _ change: (inout StudyDocument) -> StudyStoreError?
    ) -> Result<StudyDocument, StudyStoreError> {
        switch read(from: url, fileManager: fileManager) {
        case .failed(let message):
            return .failure(.unreadableData(message))
        case .loaded(var document):
            if let error = change(&document) {
                return .failure(error)
            }
            document.updatedAt = Date()
            return persist(document, to: url, fileManager: fileManager)
        case .missing:
            var document = StudyDocument()
            if let error = change(&document) {
                return .failure(error)
            }
            document.updatedAt = Date()
            return persist(document, to: url, fileManager: fileManager)
        }
    }

    private static func persist(
        _ document: StudyDocument,
        to url: URL,
        fileManager: FileManager
    ) -> Result<StudyDocument, StudyStoreError> {
        let normalized = document.normalizedForPersistence()
        switch write(normalized, to: url, fileManager: fileManager) {
        case .success:
            return .success(normalized)
        case .failure(let error):
            return .failure(error)
        }
    }

    // MARK: - Initialization

    static func makeInitialDocument(now: Date = Date()) -> StudyDocument {
        let subjects = defaultSubjectNames.map { Subject(name: $0, createdAt: now) }
        return StudyDocument(
            subjects: subjects,
            selectedSubjectID: subjects.first?.id,
            updatedAt: now
        ).normalizedForPersistence()
    }

    /// Loads the existing data file or, only when it genuinely does not exist, creates
    /// a first-launch file containing the default subjects. An existing empty document
    /// is left empty; an existing unreadable/corrupt file is never replaced.
    static func loadOrCreateInitialFile(
        at url: URL? = StudyStore.dataFileURL(),
        fileManager: FileManager = .default
    ) -> Result<StudyDocument, StudyStoreError> {
        guard let url else { return .failure(.containerUnavailable) }

        return withExclusiveLock(at: url, fileManager: fileManager) {
            switch read(from: url, fileManager: fileManager) {
            case .loaded(let document):
                return .success(document)
            case .failed(let message):
                return .failure(.unreadableData(message))
            case .missing:
                return persist(makeInitialDocument(), to: url, fileManager: fileManager)
            }
        }
    }

    // MARK: - Subject operations

    private static func validatedName(
        _ raw: String,
        excluding excludedID: UUID?,
        in subjects: [Subject]
    ) -> Result<String, StudyStoreError> {
        let trimmed = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        if trimmed.isEmpty {
            return .failure(.emptyName)
        }
        if trimmed.count > maximumNameLength {
            return .failure(.nameTooLong)
        }
        let isDuplicate = subjects.contains { subject in
            guard subject.id != excludedID else { return false }
            return subject.name.compare(trimmed, options: [.caseInsensitive, .diacriticInsensitive]) == .orderedSame
        }
        if isDuplicate {
            return .failure(.duplicateName)
        }
        return .success(trimmed)
    }

    @discardableResult
    static func addSubject(
        named name: String,
        at url: URL? = StudyStore.dataFileURL(),
        fileManager: FileManager = .default
    ) -> Result<StudyDocument, StudyStoreError> {
        mutate(at: url, fileManager: fileManager) { document in
            switch validatedName(name, excluding: nil, in: document.subjects) {
            case .failure(let error):
                return error
            case .success(let cleanName):
                let subject = Subject(name: cleanName)
                document.subjects.append(subject)
                if document.selectedSubjectID == nil {
                    document.selectedSubjectID = subject.id
                }
                return nil
            }
        }
    }

    @discardableResult
    static func renameSubject(
        id: UUID,
        to name: String,
        at url: URL? = StudyStore.dataFileURL(),
        fileManager: FileManager = .default
    ) -> Result<StudyDocument, StudyStoreError> {
        mutate(at: url, fileManager: fileManager) { document in
            guard let index = document.index(of: id) else {
                return .subjectNotFound
            }
            switch validatedName(name, excluding: id, in: document.subjects) {
            case .failure(let error):
                return error
            case .success(let cleanName):
                document.subjects[index].name = cleanName
                return nil
            }
        }
    }

    @discardableResult
    static func deleteSubject(
        id: UUID,
        at url: URL? = StudyStore.dataFileURL(),
        fileManager: FileManager = .default
    ) -> Result<StudyDocument, StudyStoreError> {
        mutate(at: url, fileManager: fileManager) { document in
            guard let index = document.index(of: id) else {
                return .subjectNotFound
            }
            document.subjects.remove(at: index)
            if document.selectedSubjectID == id {
                document.selectedSubjectID = document.subjects.first?.id
            } else if let selected = document.selectedSubjectID,
                      !document.subjects.contains(where: { $0.id == selected }) {
                document.selectedSubjectID = document.subjects.first?.id
            }
            return nil
        }
    }

    // MARK: - Marking

    @discardableResult
    static func setMark(
        subjectID: UUID,
        day: Date,
        mark: DayMark?,
        now: Date = Date(),
        calendar: Calendar = .autoupdatingCurrent,
        at url: URL? = StudyStore.dataFileURL(),
        fileManager: FileManager = .default
    ) -> Result<StudyDocument, StudyStoreError> {
        let today = calendar.startOfDay(for: now)
        let dayStart = calendar.startOfDay(for: day)
        guard dayStart <= today else {
            return .failure(.futureDateNotAllowed)
        }
        let key = StudyCalendar.dayKey(for: dayStart, calendar: calendar)

        return mutate(at: url, fileManager: fileManager) { document in
            guard let index = document.index(of: subjectID) else {
                return .subjectNotFound
            }
            if let mark {
                document.subjects[index].marks[key] = mark
            } else {
                document.subjects[index].marks.removeValue(forKey: key)
            }
            return nil
        }
    }

    // MARK: - Selection

    @discardableResult
    static func selectSubject(
        id: UUID,
        at url: URL? = StudyStore.dataFileURL(),
        fileManager: FileManager = .default
    ) -> Result<StudyDocument, StudyStoreError> {
        mutate(at: url, fileManager: fileManager) { document in
            guard document.subjects.contains(where: { $0.id == id }) else {
                return .subjectNotFound
            }
            document.selectedSubjectID = id
            return nil
        }
    }

    @discardableResult
    static func cycleSelectedSubject(
        step: Int,
        at url: URL? = StudyStore.dataFileURL(),
        fileManager: FileManager = .default
    ) -> Result<StudyDocument, StudyStoreError> {
        mutate(at: url, fileManager: fileManager) { document in
            let count = document.subjects.count
            guard count > 0 else { return nil }
            let current = document.effectiveSelectedIndex ?? 0
            let next = ((current + step) % count + count) % count
            document.selectedSubjectID = document.subjects[next].id
            return nil
        }
    }

    // MARK: - Convenience reads

    /// Subjects for the widget configuration picker. Returns an empty list when unreadable.
    static func subjectsForPicker(
        at url: URL? = StudyStore.dataFileURL(),
        fileManager: FileManager = .default
    ) -> [Subject] {
        switch read(from: url, fileManager: fileManager) {
        case .loaded(let document):
            return document.subjects
        case .missing, .failed:
            return []
        }
    }
}
