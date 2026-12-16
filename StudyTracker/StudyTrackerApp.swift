import SwiftUI

@main
struct StudyTrackerApp: App {
    @StateObject private var model = StudyViewModel()

    var body: some Scene {
        WindowGroup {
            ContentView()
                .environmentObject(model)
        }
        .defaultSize(width: 760, height: 520)
    }
}
