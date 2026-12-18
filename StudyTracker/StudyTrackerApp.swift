import SwiftUI
import AppKit
import Security
import os

private enum AppGroupEntitlementGuard {
    private static let entitlementKey = "com.apple.security.application-groups" as CFString
    private static let logger = Logger(subsystem: "com.sanskarmetri.studytracker", category: "startup")

    static func requireAppGroupEntitlement() {
        let requiredGroup = StudyStore.appGroupIdentifier
        guard let task = SecTaskCreateFromSelf(nil),
              let value = SecTaskCopyValueForEntitlement(task, entitlementKey, nil),
              let groups = value as? [String],
              groups.contains(requiredGroup) else {
            logger.fault("Refusing to launch: missing App Group entitlement \(requiredGroup, privacy: .public)")
            let alert = NSAlert()
            alert.alertStyle = .critical
            alert.messageText = "StudyTracker can't run from this build."
            alert.informativeText = "This copy is missing the App Group entitlement \(requiredGroup). Open the signed StudyTracker build so your study data stays protected."
            alert.addButton(withTitle: "Quit")
            NSApplication.shared.activate(ignoringOtherApps: true)
            alert.runModal()
            exit(EXIT_FAILURE)
        }
        logger.info("Verified App Group entitlement \(requiredGroup, privacy: .public)")
    }
}

@main
struct StudyTrackerApp: App {
    @StateObject private var model: StudyViewModel

    init() {
        AppGroupEntitlementGuard.requireAppGroupEntitlement()
        _model = StateObject(wrappedValue: StudyViewModel())
    }

    var body: some Scene {
        Window("StudyTracker", id: "main") {
            ContentView()
                .environmentObject(model)
        }
        .defaultSize(width: 1180, height: 800)
        .windowResizability(.contentMinSize)
        .commands {
            CommandGroup(replacing: .newItem) {
                Button("New Subject…") {
                    model.isAddingSubject = true
                }
                .keyboardShortcut("n", modifiers: .command)
            }
            CommandMenu("Study") {
                Button("Mark Today 🏔️ Complete") {
                    markToday(.complete)
                }
                .keyboardShortcut("1", modifiers: .command)
                .disabled(model.document.effectiveSelectedSubjectID == nil)

                Button("Mark Today 👀 Incomplete") {
                    markToday(.incomplete)
                }
                .keyboardShortcut("2", modifiers: .command)
                .disabled(model.document.effectiveSelectedSubjectID == nil)

                Button("Mark Today 😴 Lazy Fellow") {
                    markToday(.lazyFellow)
                }
                .keyboardShortcut("3", modifiers: .command)
                .disabled(model.document.effectiveSelectedSubjectID == nil)

                Button("Clear Today's Mark") {
                    markToday(nil)
                }
                .keyboardShortcut("0", modifiers: .command)
                .disabled(model.document.effectiveSelectedSubjectID == nil)

                Divider()

                Button("Previous Subject") {
                    model.cycleSubject(step: -1)
                }
                .keyboardShortcut("[", modifiers: .command)
                .disabled(model.document.subjects.count < 2)

                Button("Next Subject") {
                    model.cycleSubject(step: 1)
                }
                .keyboardShortcut("]", modifiers: .command)
                .disabled(model.document.subjects.count < 2)

                Divider()

                Button("Previous Month") {
                    model.goToPreviousMonth()
                }
                .keyboardShortcut(.leftArrow, modifiers: [.command])

                Button("Next Month") {
                    model.goToNextMonth()
                }
                .keyboardShortcut(.rightArrow, modifiers: [.command])

                Button("Go to Current Month") {
                    model.goToCurrentMonth()
                }
                .keyboardShortcut("t", modifiers: [.command, .option])
            }
        }
    }

    private func markToday(_ mark: DayMark?) {
        guard let subject = model.document.effectiveSelectedSubject else { return }
        model.markTodayForSelectedSubject(mark)
        guard model.errorMessage == nil else { return }
        let message: String
        if let mark {
            message = "\(subject.name), today marked \(mark.title)"
        } else {
            message = "\(subject.name), today's mark cleared"
        }
        StudyAccessibilityAnnouncement.announce(message)
    }
}
