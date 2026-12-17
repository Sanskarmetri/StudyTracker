import SwiftUI
import WidgetKit

struct MilestoneWidgetView: View {
    let entry: MilestoneEntry
    @Environment(\.widgetFamily) private var family

    var body: some View {
        VStack(alignment: .leading, spacing: family == .systemSmall ? 6 : 10) {
            HStack(alignment: .firstTextBaseline) {
                Text("STUDYTRACKER")
                    .font(.caption2.weight(.bold))
                    .tracking(1.2)
                    .foregroundStyle(MilestonePalette.accent)
                Spacer(minLength: 6)
                Text("M1")
                    .font(.caption2.weight(.bold))
                    .foregroundStyle(MilestonePalette.textTertiary)
            }

            Text("Shared test value")
                .font(.caption2.weight(.semibold))
                .foregroundStyle(MilestonePalette.textSecondary)

            Spacer(minLength: 2)

            Text(entry.value)
                .font(family == .systemSmall ? .headline.weight(.bold) : .title3.weight(.bold))
                .foregroundStyle(MilestonePalette.textPrimary)
                .lineLimit(family == .systemSmall ? 3 : 4)
                .minimumScaleFactor(0.55)
                .fixedSize(horizontal: false, vertical: true)

            Spacer(minLength: 2)

            Text("App Group")
                .font(.caption2.monospaced())
                .foregroundStyle(MilestonePalette.textTertiary)
                .lineLimit(1)
                .minimumScaleFactor(0.7)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
        .padding(family == .systemSmall ? 14 : 18)
        .containerBackground(for: .widget) {
            ZStack {
                MilestonePalette.background
                RadialGradient(
                    colors: [MilestonePalette.card, Color.clear],
                    center: .topLeading,
                    startRadius: 4,
                    endRadius: 220
                )
            }
        }
    }
}
