import Foundation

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
    static let appGroupIdentifier = "WXM6M3SVSD.com.sanskarmetri.studytracker"
    static let fileName = "study-data.json"
    static let maximumNameLength = 40

    // MARK: - Locations

    static func containerURL(fileManager: FileManager = .default) -> URL? {
        fileManager.containerURL(forSecurityApplicationGroupIdentifier: appGroupIdentifier)
    }

    static func dataFileURL(fileManager: FileManager = .default) -> URL? {
        containerURL(fileManager: fileManager)?.appendingPathComponent(fileName, isDirectory: false)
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
        try makeEncoder().encode(document)
    }

    static func decode(_ data: Data) throws -> StudyDocument {
        let document = try makeDecoder().decode(StudyDocument.self, from: data)
        guard document.schemaVersion <= StudyDocument.currentSchemaVersion else {
            throw StudyStoreError.unreadableData("The file uses a newer schema version (\(document.schemaVersion)).")
        }
        return document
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
    /// Returns the updated document on success.
    private static func mutate(
        at url: URL? = StudyStore.dataFileURL(),
        fileManager: FileManager = .default,
        _ change: (inout StudyDocument) -> StudyStoreError?
    ) -> Result<StudyDocument, StudyStoreError> {
        guard let url else { return .failure(.containerUnavailable) }

        switch read(from: url, fileManager: fileManager) {
        case .failed(let message):
            return .failure(.unreadableData(message))
        case .loaded(var document):
            if let error = change(&document) {
                return .failure(error)
            }
            document.updatedAt = Date()
            switch write(document, to: url, fileManager: fileManager) {
            case .success:
                return .success(document)
            case .failure(let error):
                return .failure(error)
            }
        case .missing:
            var document = StudyDocument()
            if let error = change(&document) {
                return .failure(error)
            }
            document.updatedAt = Date()
            switch write(document, to: url, fileManager: fileManager) {
            case .success:
                return .success(document)
            case .failure(let error):
                return .failure(error)
            }
        }
    }

    // MARK: - Initialization

    /// Creates an empty data file when none exists. An existing but unreadable file is never replaced.
    static func loadOrCreateInitialFile(
        at url: URL? = StudyStore.dataFileURL(),
        fileManager: FileManager = .default
    ) -> Result<StudyDocument, StudyStoreError> {
        guard let url else { return .failure(.containerUnavailable) }

        switch read(from: url, fileManager: fileManager) {
        case .loaded(let document):
            return .success(document)
        case .failed(let message):
            return .failure(.unreadableData(message))
        case .missing:
            let document = StudyDocument()
            switch write(document, to: url, fileManager: fileManager) {
            case .success:
                return .success(document)
            case .failure(let error):
                return .failure(error)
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
