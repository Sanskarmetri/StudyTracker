import WidgetKit
import SwiftUI

struct StudyWidgetView: View {
    let entry: StudyWidgetEntry

    var body: some View {
        switch entry.content {
        case .ready(let snapshot):
            VStack(alignment: .leading, spacing: 8) {
                HStack {
                    Text(snapshot.subjectName).font(.headline)
                    Spacer()
                    if snapshot.canSwitch {
                        Button(intent: SwitchWidgetSubjectIntent(step: -1)) { Text("◀") }
                        Button(intent: SwitchWidgetSubjectIntent(step: 1)) { Text("▶") }
                    }
                }
                Text("Today: \(snapshot.todayMark?.title ?? "Unmarked")")
                Text("Streak \(snapshot.currentStreak) · Best \(snapshot.bestStreak)")
                HStack {
                    ForEach(DayMark.allCases) { mark in
                        Button(intent: MarkTodayIntent(subjectID: snapshot.subjectID.uuidString, mark: mark)) {
                            Text("\(mark.glyph) \(mark.title)")
                        }
                    }
                }
            }
            .padding(12)
        case .empty:
            Text("Open StudyTracker and add a subject.")
                .padding(12)
        case .failed(let message):
            Text("Couldn't read study data. \(message)")
                .padding(12)
        }
    }
}

@main
struct StudyTrackerWidget: Widget {
    var body: some WidgetConfiguration {
        AppIntentConfiguration(
            kind: StudyWidgetKind.identifier,
            intent: StudyWidgetConfigurationIntent.self,
            provider: StudyWidgetProvider()
        ) { entry in
            StudyWidgetView(entry: entry)
                .containerBackground(for: .widget) {
                    Color.indigo.opacity(0.15)
                }
        }
        .configurationDisplayName("StudyTracker")
        .description("Subject calendar, streaks and one-tap marking.")
        .supportedFamilies([.systemLarge])
    }
}
