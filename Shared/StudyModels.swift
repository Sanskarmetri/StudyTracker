import Foundation

/// The three ways a study day can be marked.
enum DayMark: String, Codable, CaseIterable, Identifiable, Sendable {
    case complete
    case incomplete
    case lazyFellow

    var id: String { rawValue }

    var title: String {
        switch self {
        case .complete:
            return "Complete"
        case .incomplete:
            return "Incomplete"
        case .lazyFellow:
            return "Lazy Fellow"
        }
    }

    var glyph: String {
        switch self {
        case .complete:
            return "🏔️"
        case .incomplete:
            return "👀"
        case .lazyFellow:
            return "😴"
        }
    }
}

/// A subject the user is tracking, with one mark per calendar day.
struct Subject: Codable, Identifiable, Equatable, Sendable {
    var id: UUID
    var name: String
    var createdAt: Date
    /// Keyed by local day key, e.g. "2026-12-16".
    var marks: [String: DayMark]

    init(id: UUID = UUID(), name: String, createdAt: Date = Date(), marks: [String: DayMark] = [:]) {
        self.id = id
        self.name = name
        self.createdAt = createdAt
        self.marks = marks
    }

    func mark(on dayKey: String) -> DayMark? {
        marks[dayKey]
    }
}

/// Root document persisted to the single JSON file shared by the app and widget.
struct StudyDocument: Codable, Equatable, Sendable {
    static let currentSchemaVersion = 1

    var schemaVersion: Int
    var subjects: [Subject]
    var selectedSubjectID: UUID?
    var updatedAt: Date

    init(
        schemaVersion: Int = StudyDocument.currentSchemaVersion,
        subjects: [Subject] = [],
        selectedSubjectID: UUID? = nil,
        updatedAt: Date = Date()
    ) {
        self.schemaVersion = schemaVersion
        self.subjects = subjects
        self.selectedSubjectID = selectedSubjectID
        self.updatedAt = updatedAt
    }

    func subject(withID id: UUID) -> Subject? {
        subjects.first { $0.id == id }
    }

    func index(of id: UUID) -> Int? {
        subjects.firstIndex { $0.id == id }
    }

    /// Falls back to the first subject when nothing (or a stale ID) is selected.
    var effectiveSelectedSubjectID: UUID? {
        if let selectedSubjectID, subjects.contains(where: { $0.id == selectedSubjectID }) {
            return selectedSubjectID
        }
        return subjects.first?.id
    }

    var effectiveSelectedIndex: Int? {
        guard let id = effectiveSelectedSubjectID else { return nil }
        return index(of: id)
    }

    var effectiveSelectedSubject: Subject? {
        guard let id = effectiveSelectedSubjectID else { return nil }
        return subject(withID: id)
    }

    /// ISO-8601 encoding persisted by `StudyStore` has whole-second precision.
    /// Normalize in-memory timestamps to the same precision so the document a
    /// mutation returns is exactly the document a later read will decode.
    func normalizedForPersistence() -> StudyDocument {
        var normalized = self
        normalized.updatedAt = normalized.updatedAt.wholeSeconds
        for index in normalized.subjects.indices {
            normalized.subjects[index].createdAt = normalized.subjects[index].createdAt.wholeSeconds
        }
        return normalized
    }
}

private extension Date {
    var wholeSeconds: Date {
        Date(timeIntervalSince1970: timeIntervalSince1970.rounded(.down))
    }
}

enum StudyWidgetKind {
    static let identifier = "StudyTrackerWidget"
}
