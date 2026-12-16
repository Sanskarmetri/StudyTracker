import WidgetKit
import SwiftUI

@main
struct StudyTrackerWidget: Widget {
    var body: some WidgetConfiguration {
        AppIntentConfiguration(
            kind: StudyWidgetKind.identifier,
            intent: StudyWidgetConfigurationIntent.self,
            provider: StudyWidgetProvider()
        ) { entry in
            StudyWidgetView(entry: entry)
        }
        .configurationDisplayName("StudyTracker")
        .description("Subject calendar, streaks and one-tap marking.")
        .supportedFamilies([.systemSmall, .systemMedium, .systemLarge])
        .contentMarginsDisabled()
    }
}
