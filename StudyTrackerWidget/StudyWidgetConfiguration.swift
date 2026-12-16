import AppIntents
import WidgetKit
import Foundation

/// A subject choice for the widget configuration picker.
/// The special `.automatic` choice follows the shared selected subject and enables ◀ ▶.
struct SubjectChoiceEntity: AppEntity {
    static let autoID = StudyWidgetChoice.automaticID

    static var typeDisplayRepresentation: TypeDisplayRepresentation = "Subject"
    static var defaultQuery = SubjectChoiceQuery()

    var id: String
    var name: String

    var displayRepresentation: DisplayRepresentation {
        DisplayRepresentation(title: "\(name)")
    }

    static let automatic = SubjectChoiceEntity(id: autoID, name: StudyWidgetChoice.automaticName)
}

struct SubjectChoiceQuery: EntityQuery {
    func entities(for identifiers: [String]) async throws -> [SubjectChoiceEntity] {
        let subjects = StudyStore.subjectsForPicker()
        var result: [SubjectChoiceEntity] = []
        for identifier in identifiers {
            if identifier == SubjectChoiceEntity.autoID {
                result.append(.automatic)
            } else if let match = subjects.first(where: { $0.id.uuidString == identifier }) {
                result.append(SubjectChoiceEntity(id: identifier, name: match.name))
            } else {
                // Keep the stored pin alive long enough for the provider to show an
                // explicit "pinned subject unavailable" state instead of silently
                // falling back to the default/current subject.
                result.append(SubjectChoiceEntity(id: identifier, name: StudyWidgetChoice.unavailableName))
            }
        }
        return result
    }

    func suggestedEntities() async throws -> [SubjectChoiceEntity] {
        [.automatic] + StudyStore.subjectsForPicker().map {
            SubjectChoiceEntity(id: $0.id.uuidString, name: $0.name)
        }
    }

    func defaultResult() async -> SubjectChoiceEntity? {
        .automatic
    }
}

struct StudyWidgetConfigurationIntent: WidgetConfigurationIntent {
    static var title: LocalizedStringResource = "StudyTracker"
    static var description = IntentDescription("Choose the subject this widget shows. Pick one to pin it, or keep the current subject and switch with the arrows.")

    @Parameter(title: "Subject", default: .automatic)
    var subject: SubjectChoiceEntity

    init() {}

    init(subject: SubjectChoiceEntity) {
        self.subject = subject
    }
}
