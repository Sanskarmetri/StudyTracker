import SwiftUI
import WidgetKit

extension Color {
    init(hex: UInt32, opacity: Double = 1) {
        self.init(
            .sRGB,
            red: Double((hex >> 16) & 0xFF) / 255,
            green: Double((hex >> 8) & 0xFF) / 255,
            blue: Double(hex & 0xFF) / 255,
            opacity: opacity
        )
    }
}

enum MilestonePalette {
    static let background = Color(hex: 0x101012)
    static let card = Color(hex: 0x1B1B1F)
    static let inset = Color(hex: 0x161619)
    static let textPrimary = Color(hex: 0xF5F5F7)
    static let textSecondary = Color(hex: 0xABABB5)
    static let textTertiary = Color(hex: 0x74747F)
    static let accent = Color(hex: 0xD4FF4F)
}

struct MilestoneEntry: TimelineEntry {
    let date: Date
    let value: String
}

struct MilestoneProvider: TimelineProvider {
    func placeholder(in context: Context) -> MilestoneEntry {
        MilestoneEntry(date: Date(), value: IOSAppGroupTestValue.defaultValue)
    }

    func getSnapshot(in context: Context, completion: @escaping (MilestoneEntry) -> Void) {
        completion(MilestoneEntry(date: Date(), value: IOSAppGroupTestValue.current))
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<MilestoneEntry>) -> Void) {
        let entry = MilestoneEntry(date: Date(), value: IOSAppGroupTestValue.current)
        let refresh = Calendar.current.date(byAdding: .minute, value: 15, to: Date())
            ?? Date().addingTimeInterval(15 * 60)
        completion(Timeline(entries: [entry], policy: .after(refresh)))
    }
}

@main
struct StudyTrackeriOSWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(
            kind: "com.sanskarmetri.studytracker.ios.milestone",
            provider: MilestoneProvider()
        ) { entry in
            MilestoneWidgetView(entry: entry)
        }
        .configurationDisplayName("StudyTracker")
        .description("Milestone 1 shared App Group test value.")
        .supportedFamilies([.systemSmall, .systemMedium, .systemLarge])
        .contentMarginsDisabled()
    }
}
