import WidgetKit
import SwiftUI

struct PlaceholderEntry: TimelineEntry {
    let date: Date
}

struct PlaceholderProvider: TimelineProvider {
    func placeholder(in context: Context) -> PlaceholderEntry {
        PlaceholderEntry(date: Date())
    }

    func getSnapshot(in context: Context, completion: @escaping (PlaceholderEntry) -> Void) {
        completion(PlaceholderEntry(date: Date()))
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<PlaceholderEntry>) -> Void) {
        let entry = PlaceholderEntry(date: Date())
        completion(Timeline(entries: [entry], policy: .never))
    }
}

struct PlaceholderWidgetView: View {
    var body: some View {
        Text("StudyTracker")
    }
}

@main
struct StudyTrackerWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: "StudyTrackerWidget", provider: PlaceholderProvider()) { _ in
            PlaceholderWidgetView()
                .containerBackground(for: .widget) {
                    Color.clear
                }
        }
        .configurationDisplayName("StudyTracker")
        .description("Streak calendar at a glance.")
        .supportedFamilies([.systemLarge])
    }
}
