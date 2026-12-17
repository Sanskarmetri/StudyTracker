import SwiftUI

@main
struct StudyTrackeriOSApp: App {
    @StateObject private var model = IOSStudyViewModel()

    var body: some Scene {
        WindowGroup {
            IOSContentView()
                .environmentObject(model)
        }
    }
}
