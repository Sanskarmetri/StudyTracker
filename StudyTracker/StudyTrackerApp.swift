import SwiftUI

@main
struct StudyTrackerApp: App {
    @StateObject private var model = StudyViewModel()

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
                    model.markTodayForSelectedSubject(.complete)
                }
                .keyboardShortcut("1", modifiers: .command)

                Button("Mark Today 👀 Incomplete") {
                    model.markTodayForSelectedSubject(.incomplete)
                }
                .keyboardShortcut("2", modifiers: .command)

                Button("Mark Today 😴 Lazy Fellow") {
                    model.markTodayForSelectedSubject(.lazyFellow)
                }
                .keyboardShortcut("3", modifiers: .command)

                Button("Clear Today's Mark") {
                    model.markTodayForSelectedSubject(nil)
                }
                .keyboardShortcut("0", modifiers: .command)

                Divider()

                Button("Previous Subject") {
                    model.cycleSubject(step: -1)
                }
                .keyboardShortcut("[", modifiers: .command)

                Button("Next Subject") {
                    model.cycleSubject(step: 1)
                }
                .keyboardShortcut("]", modifiers: .command)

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
}
