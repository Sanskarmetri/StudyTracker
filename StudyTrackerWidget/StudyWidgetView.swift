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

enum WidgetPalette {
    static let background = Color(hex: 0x101012)
    static let card = Color(hex: 0x1B1B1F)
    static let raised = Color(hex: 0x29292F)
    static let raisedStrong = Color(hex: 0x33333A)
    static let inset = Color(hex: 0x161619)

    static let textPrimary = Color(hex: 0xF5F5F7)
    static let textSecondary = Color(hex: 0xABABB5)
    static let textTertiary = Color(hex: 0x9A9AA5)

    static let accent = Color(hex: 0xD4FF4F)
    static let complete = Color(hex: 0xD4FF4F)
    static let incomplete = Color(hex: 0xE8553A)
    static let lazyFellow = Color(hex: 0xFFB84D)
    static let unmarked = Color(hex: 0x303036)
    static let future = Color(hex: 0x202024)

    static let warm = incomplete
    static let gold = accent

    static func color(for mark: DayMark) -> Color {
        switch mark {
        case .complete:
            return complete
        case .incomplete:
            return incomplete
        case .lazyFellow:
            return lazyFellow
        }
    }

    static func color(for mark: DayMark?) -> Color {
        guard let mark else { return unmarked }
        return color(for: mark)
    }

    static func textColor(for mark: DayMark?) -> Color {
        mark == nil ? textPrimary : .black
    }
}

struct StudyWidgetView: View {
    let entry: StudyWidgetEntry
    @Environment(\.widgetFamily) private var family

    var body: some View {
        Group {
            switch entry.content {
            case .ready(let snapshot):
                switch family {
                case .systemSmall:
                    SmallWidgetView(snapshot: snapshot)
                case .systemMedium:
                    MediumWidgetView(snapshot: snapshot)
                default:
                    LargeWidgetView(snapshot: snapshot)
                }
            case .empty:
                WidgetMessageView(
                    icon: "calendar.badge.plus",
                    title: "No subjects yet",
                    message: "Open StudyTracker and add a subject to start your streak.",
                    family: family
                )
            case .failed(let message):
                WidgetMessageView(
                    icon: "exclamationmark.triangle.fill",
                    title: "Couldn't read data",
                    message: message,
                    family: family
                )
            case .missingPinned(let name):
                WidgetMessageView(
                    icon: "pin.slash.fill",
                    title: "Pinned subject unavailable",
                    message: missingPinnedMessage(for: name, family: family),
                    family: family
                )
            }
        }
        .containerBackground(for: .widget) {
            WidgetBackground()
        }
    }

    private func missingPinnedMessage(for name: String, family: WidgetFamily) -> String {
        let compact = family == .systemSmall
        let recovery = compact
            ? "Edit this widget to pick another subject."
            : "Right-click this widget, choose Edit “StudyTracker”, and select another subject or Current Subject."
        if name == StudyWidgetChoice.unavailableName {
            return "The pinned subject was deleted or can’t be found. \(recovery)"
        }
        return "“\(name)” was deleted or can’t be found. \(recovery)"
    }
}

/// WidgetKit doesn't expose wallpaper blur to desktop widgets, so the widget
/// uses an opaque near-black clay surface. WidgetKit also has no hover events,
/// so the hover mark menu lives only in the app; the widget uses the ✎ toggle.
struct WidgetBackground: View {
    var body: some View {
        ZStack {
            WidgetPalette.background
            RadialGradient(
                colors: [Color(hex: 0x1D1D22).opacity(0.9), Color.clear],
                center: .topLeading,
                startRadius: 0,
                endRadius: 280
            )
        }
    }
}

// MARK: - Clay surfaces

private struct WidgetClaySurface<S: InsettableShape>: View {
    let shape: S
    let fill: Color
    let raised: Bool
    let shadowScale: CGFloat

    var body: some View {
        shape
            .fill(
                fill
                    .shadow(
                        .inner(
                            color: Color.white.opacity(raised ? 0.14 : 0.06),
                            radius: raised ? 1.8 : 1,
                            x: -1,
                            y: -1
                        )
                    )
                    .shadow(
                        .inner(
                            color: Color.black.opacity(raised ? 0.38 : 0.22),
                            radius: raised ? 3.5 : 2,
                            x: 1.5,
                            y: 2
                        )
                    )
            )
            .overlay {
                shape.fill(
                    LinearGradient(
                        colors: [
                            Color.white.opacity(raised ? 0.11 : 0.05),
                            Color.clear,
                            Color.black.opacity(raised ? 0.14 : 0.07)
                        ],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                )
            }
            .overlay {
                shape.strokeBorder(
                    LinearGradient(
                        colors: [
                            Color.white.opacity(raised ? 0.20 : 0.10),
                            Color.white.opacity(0.03),
                            Color.black.opacity(raised ? 0.36 : 0.18)
                        ],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    ),
                    lineWidth: 0.9
                )
            }
            .shadow(
                color: Color.black.opacity(raised ? 0.48 : 0.22),
                radius: (raised ? 8 : 3) * shadowScale,
                x: (raised ? 4 : 1.5) * shadowScale,
                y: (raised ? 5 : 2) * shadowScale
            )
    }
}

private extension View {
    func widgetClayCircle(
        fill: Color = WidgetPalette.raised,
        raised: Bool = true,
        shadowScale: CGFloat = 0.26
    ) -> some View {
        background {
            WidgetClaySurface(
                shape: Circle(),
                fill: fill,
                raised: raised,
                shadowScale: shadowScale
            )
        }
    }

    func widgetClayPill(
        fill: Color = WidgetPalette.raised,
        raised: Bool = true,
        shadowScale: CGFloat = 0.22
    ) -> some View {
        background {
            WidgetClaySurface(
                shape: Capsule(style: .continuous),
                fill: fill,
                raised: raised,
                shadowScale: shadowScale
            )
        }
    }
}

// MARK: - Shared widget pieces

private struct WidgetHeader: View {
    let snapshot: WidgetSnapshot
    let showsArrows: Bool
    let compact: Bool
    let shortMonth: Bool
    let showsEditButton: Bool

    private var monthTitle: String {
        guard shortMonth else { return snapshot.monthGrid.title }
        let parts = snapshot.monthGrid.title.split(separator: " ")
        if parts.count >= 2, let last = parts.last {
            return "\(parts[0].prefix(3)) \(last)"
        }
        return snapshot.monthGrid.title
    }

    var body: some View {
        HStack(alignment: .center, spacing: 6) {
            Text(snapshot.subjectName)
                .font(.system(size: compact ? 15 : 18, weight: .bold, design: .rounded))
                .foregroundStyle(WidgetPalette.textPrimary)
                .lineLimit(1)
                .minimumScaleFactor(0.58)
                .layoutPriority(1)
                .accessibilityLabel(
                    snapshot.isFixed
                        ? "Pinned subject: \(snapshot.subjectName)"
                        : "Current subject: \(snapshot.subjectName), \(snapshot.position) of \(snapshot.totalSubjects)"
                )
                .accessibilityAddTraits(.isHeader)

            if snapshot.isFixed {
                Image(systemName: "pin.fill")
                    .font(.system(size: compact ? 7.5 : 8.5, weight: .bold))
                    .foregroundStyle(WidgetPalette.textSecondary)
                    .accessibilityHidden(true)
            }

            if showsArrows && snapshot.canSwitch {
                HStack(spacing: 4) {
                    WidgetArrowButton(systemName: "chevron.left", step: -1, label: "Previous subject")
                    WidgetArrowButton(systemName: "chevron.right", step: 1, label: "Next subject")
                }
            }

            Spacer(minLength: 4)

            if showsEditButton {
                WidgetMarkPanelToggle(snapshot: snapshot, compact: compact)
            }

            Text(monthTitle)
                .font(.system(size: compact ? 9.5 : 10.5, weight: .semibold, design: .rounded))
                .foregroundStyle(WidgetPalette.textPrimary)
                .lineLimit(1)
                .minimumScaleFactor(0.65)
                .padding(.horizontal, compact ? 6 : 8)
                .padding(.vertical, compact ? 4 : 4.5)
                .widgetClayPill(fill: WidgetPalette.raised, raised: true, shadowScale: 0.2)
                .accessibilityLabel("Month \(snapshot.monthGrid.title)")
                .accessibilityIdentifier("widget-month-pill")
        }
    }
}

private struct WidgetArrowButton: View {
    let systemName: String
    let step: Int
    let label: String

    var body: some View {
        Button(intent: SwitchWidgetSubjectIntent(step: step)) {
            Image(systemName: systemName)
                .font(.system(size: 8.5, weight: .bold))
                .foregroundStyle(WidgetPalette.textPrimary)
                .frame(width: 20, height: 20)
                .widgetClayCircle(fill: WidgetPalette.raised, raised: true, shadowScale: 0.22)
                .contentShape(Circle())
        }
        .buttonStyle(.plain)
        .help(label)
        .accessibilityLabel(label)
        .accessibilityHint("Switches the widget to the \(label.lowercased())")
        .accessibilityIdentifier(step < 0 ? "widget-previous-subject" : "widget-next-subject")
    }
}

private struct WidgetMarkPanelToggle: View {
    let snapshot: WidgetSnapshot
    let compact: Bool

    private var isOpen: Bool { snapshot.showsMarkPanel }
    private var diameter: CGFloat { compact ? 21 : 23 }

    var body: some View {
        Button(intent: SetWidgetMarkPanelIntent(isOpen: !isOpen)) {
            Image(systemName: "pencil")
                .font(.system(size: compact ? 9 : 9.5, weight: .bold))
                .foregroundStyle(isOpen ? Color.black : WidgetPalette.textPrimary)
                .frame(width: diameter, height: diameter)
                .widgetClayCircle(
                    fill: isOpen ? WidgetPalette.accent : WidgetPalette.raised,
                    raised: true,
                    shadowScale: 0.24
                )
                .contentShape(Circle())
        }
        .buttonStyle(.plain)
        .help(isOpen ? "Hide mark options" : "Show mark options")
        .accessibilityLabel(isOpen ? "Hide mark options" : "Show mark options")
        .accessibilityValue(isOpen ? "Mark options shown" : "Mark options hidden")
        .accessibilityHint("Shows or hides today's mark buttons without changing study data")
        .accessibilityIdentifier("widget-mark-panel-toggle")
    }
}

private struct WidgetStreakRow: View {
    let snapshot: WidgetSnapshot
    let compact: Bool

    var body: some View {
        HStack(spacing: 5) {
            WidgetChip(
                icon: "flame.fill",
                iconColor: WidgetPalette.warm,
                text: "\(snapshot.currentStreak) \(snapshot.currentStreak == 1 ? "day" : "days")",
                compact: compact
            )
            WidgetChip(
                icon: "trophy.fill",
                iconColor: WidgetPalette.gold,
                text: "Best \(snapshot.bestStreak)",
                compact: compact
            )
            Spacer(minLength: 0)
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Current streak: \(snapshot.currentStreak) \(snapshot.currentStreak == 1 ? "day" : "days"). Best streak: \(snapshot.bestStreak) \(snapshot.bestStreak == 1 ? "day" : "days").")
        .accessibilityIdentifier("widget-streak-row")
    }
}

private struct WidgetChip: View {
    let icon: String
    let iconColor: Color
    let text: String
    let compact: Bool

    var body: some View {
        HStack(spacing: 3.5) {
            Image(systemName: icon)
                .font(.system(size: compact ? 8 : 8.5, weight: .bold))
                .foregroundStyle(iconColor)
            Text(text)
                .font(.system(size: compact ? 9 : 9.5, weight: .semibold))
                .foregroundStyle(WidgetPalette.textSecondary)
                .lineLimit(1)
        }
        .padding(.horizontal, compact ? 6 : 7)
        .padding(.vertical, compact ? 3.5 : 4)
        .widgetClayPill(fill: WidgetPalette.raised, raised: true, shadowScale: 0.2)
    }
}

private struct WidgetCalendarCell: Identifiable {
    let id: String
    let day: DayCell?
}

private struct WidgetMonthCalendar: View {
    let snapshot: WidgetSnapshot

    private var cells: [WidgetCalendarCell] {
        var result: [WidgetCalendarCell] = []
        let grid = snapshot.monthGrid
        if grid.leadingBlankCount > 0 {
            result.append(contentsOf: (0..<grid.leadingBlankCount).map {
                WidgetCalendarCell(id: "blank-\($0)", day: nil)
            })
        }
        result.append(contentsOf: grid.days.map {
            WidgetCalendarCell(id: $0.id, day: $0)
        })
        return result
    }

    var body: some View {
        GeometryReader { proxy in
            let grid = snapshot.monthGrid
            let totalCells = grid.leadingBlankCount + grid.days.count
            let rowCount = max(1, Int(ceil(Double(totalCells) / 7.0)))
            let columnSpacing: CGFloat = 3.5
            let rowSpacing: CGFloat = 3
            let weekdayHeight: CGFloat = 10
            let widthLimit = (proxy.size.width - columnSpacing * 6) / 7
            let heightLimit = (proxy.size.height - weekdayHeight - 3 - rowSpacing * CGFloat(rowCount - 1)) / CGFloat(rowCount)
            let diameter = max(12, min(46, min(widthLimit, heightLimit)))

            VStack(spacing: 0) {
                LazyVGrid(
                    columns: Array(repeating: GridItem(.fixed(diameter), spacing: columnSpacing), count: 7),
                    spacing: 0
                ) {
                    ForEach(Array(grid.weekdaySymbols.enumerated()), id: \.offset) { _, symbol in
                        Text(symbol)
                            .font(.system(size: 8.5, weight: .bold))
                            .foregroundStyle(WidgetPalette.textTertiary)
                            .frame(width: diameter, height: weekdayHeight)
                            .accessibilityHidden(true)
                    }
                }
                .padding(.bottom, 3)

                LazyVGrid(
                    columns: Array(repeating: GridItem(.fixed(diameter), spacing: columnSpacing), count: 7),
                    spacing: rowSpacing
                ) {
                    ForEach(cells) { cell in
                        if let day = cell.day {
                            WidgetDateCircle(
                                day: day,
                                subjectName: snapshot.subjectName,
                                mark: snapshot.marks[day.id],
                                diameter: diameter
                            )
                        } else {
                            Color.clear
                                .frame(width: diameter, height: diameter)
                        }
                    }
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
        }
    }
}

private struct WidgetDateCircle: View {
    let day: DayCell
    let subjectName: String
    let mark: DayMark?
    let diameter: CGFloat

    private var fill: Color {
        if day.isFuture { return WidgetPalette.future }
        return WidgetPalette.color(for: mark)
    }

    private var numberSize: CGFloat {
        if mark != nil {
            return max(8.2, min(14.5, diameter * 0.33))
        }
        return max(8.8, min(15.5, diameter * 0.39))
    }

    private var emojiSize: CGFloat {
        max(8.2, min(14.5, diameter * 0.34))
    }

    var body: some View {
        VStack(spacing: mark == nil ? 0 : -1.5) {
            Text("\(day.dayNumber)")
                .font(.system(
                    size: numberSize,
                    weight: day.isToday ? .bold : .semibold,
                    design: .rounded
                ))
                .foregroundStyle(day.isFuture ? WidgetPalette.textTertiary : WidgetPalette.textColor(for: mark))
                .lineLimit(1)
                .minimumScaleFactor(0.7)

            if let mark {
                Text(mark.glyph)
                    .font(.system(size: emojiSize))
                    .lineLimit(1)
                    .minimumScaleFactor(0.7)
            }
        }
        .frame(width: diameter, height: diameter)
        .background {
            WidgetClaySurface(
                shape: Circle(),
                fill: fill,
                raised: !day.isFuture,
                shadowScale: day.isFuture ? 0.12 : 0.28
            )
        }
        .overlay {
            if day.isToday {
                Circle().strokeBorder(WidgetPalette.accent, lineWidth: 1.4)
            }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(widgetDateAccessibilityLabel)
    }

    private var widgetDateAccessibilityLabel: String {
        let formatter = DateFormatter()
        formatter.dateStyle = .full
        formatter.timeStyle = .none
        let dateText = formatter.string(from: day.date)
        if day.isFuture {
            return "\(dateText), \(subjectName), future date"
        }
        let status = mark?.title ?? "Unmarked"
        let todayText = day.isToday ? ", today" : ""
        return "\(dateText), \(subjectName), \(status)\(todayText)"
    }
}

// MARK: - Mark controls

private struct WidgetMarkPanel: View {
    let snapshot: WidgetSnapshot

    var body: some View {
        HStack(spacing: 5) {
            ForEach(DayMark.allCases) { mark in
                let isSelected = snapshot.todayMark == mark
                Button(intent: MarkTodayIntent(subjectID: snapshot.subjectID.uuidString, mark: mark)) {
                    HStack(spacing: 4) {
                        Text(mark.glyph)
                            .font(.system(size: 12))
                        Text(mark.title)
                            .font(.system(size: 8.5, weight: .bold))
                            .foregroundStyle(isSelected ? Color.black : WidgetPalette.textSecondary)
                            .lineLimit(1)
                            .minimumScaleFactor(0.75)
                    }
                    .padding(.horizontal, 6)
                    .frame(height: 30)
                    .widgetClayPill(
                        fill: isSelected ? WidgetPalette.color(for: mark) : WidgetPalette.raised,
                        raised: true,
                        shadowScale: 0.24
                    )
                    .overlay {
                        if isSelected {
                            Capsule(style: .continuous)
                                .strokeBorder(Color.black, lineWidth: 1.4)
                                .allowsHitTesting(false)
                        }
                    }
                    .contentShape(Capsule())
                }
                .buttonStyle(.plain)
                .accessibilityLabel("Mark today as \(mark.title) for \(snapshot.subjectName)")
                .accessibilityValue(isSelected ? "Current mark" : "")
                .accessibilityHint("Sets today's status to \(mark.title).")
                .accessibilityAddTraits(isSelected ? .isSelected : [])
                .accessibilityIdentifier("widget-mark-\(mark.rawValue)")
            }

            Button(intent: ClearTodayIntent(subjectID: snapshot.subjectID.uuidString)) {
                HStack(spacing: 4) {
                    Image(systemName: "eraser.fill")
                        .font(.system(size: 8.5, weight: .bold))
                    Text("Clear")
                        .font(.system(size: 8.5, weight: .bold))
                }
                .foregroundStyle(WidgetPalette.textSecondary)
                .padding(.horizontal, 7)
                .frame(height: 30)
                .widgetClayPill(fill: WidgetPalette.raised, raised: true, shadowScale: 0.24)
                .contentShape(Capsule())
            }
            .buttonStyle(.plain)
            .accessibilityLabel("Clear today's mark for \(snapshot.subjectName)")
            .accessibilityValue(snapshot.todayMark == nil ? "Today is already unmarked" : "")
            .accessibilityHint("Removes today's mark without changing other days.")
            .accessibilityIdentifier("widget-clear-today")
        }
        .frame(maxWidth: .infinity, alignment: .center)
    }
}

private struct WidgetCompactMarkPanel: View {
    let snapshot: WidgetSnapshot

    var body: some View {
        HStack(spacing: 3) {
            ForEach(DayMark.allCases) { mark in
                let isSelected = snapshot.todayMark == mark
                Button(intent: MarkTodayIntent(subjectID: snapshot.subjectID.uuidString, mark: mark)) {
                    Text(mark.glyph)
                        .font(.system(size: 12.5))
                        .frame(width: 27, height: 27)
                        .widgetClayCircle(
                            fill: isSelected ? WidgetPalette.color(for: mark) : WidgetPalette.raised,
                            raised: true,
                            shadowScale: 0.24
                        )
                        .overlay {
                            if isSelected {
                                Circle()
                                    .strokeBorder(Color.black, lineWidth: 1.5)
                                    .allowsHitTesting(false)
                            }
                        }
                        .contentShape(Circle())
                }
                .buttonStyle(.plain)
                .accessibilityLabel("Mark today as \(mark.title) for \(snapshot.subjectName)")
                .accessibilityValue(isSelected ? "Current mark" : "")
                .accessibilityHint("Sets today's status to \(mark.title).")
                .accessibilityAddTraits(isSelected ? .isSelected : [])
                .accessibilityIdentifier("widget-compact-mark-\(mark.rawValue)")
            }

            Button(intent: ClearTodayIntent(subjectID: snapshot.subjectID.uuidString)) {
                Text("Clear")
                    .font(.system(size: 7.2, weight: .bold))
                    .foregroundStyle(WidgetPalette.textSecondary)
                    .frame(width: 27, height: 27)
                    .widgetClayCircle(fill: WidgetPalette.raised, raised: true, shadowScale: 0.24)
                    .contentShape(Circle())
            }
            .buttonStyle(.plain)
            .accessibilityLabel("Clear today's mark for \(snapshot.subjectName)")
            .accessibilityValue(snapshot.todayMark == nil ? "Today is already unmarked" : "")
            .accessibilityHint("Removes today's mark without changing other days.")
            .accessibilityIdentifier("widget-compact-clear-today")

            WidgetMarkPanelToggle(snapshot: snapshot, compact: true)
        }
        .frame(maxWidth: .infinity, alignment: .center)
    }
}

// MARK: - Large widget

struct ReadyWidgetView: View {
    let snapshot: WidgetSnapshot

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            WidgetHeader(
                snapshot: snapshot,
                showsArrows: true,
                compact: false,
                shortMonth: false,
                showsEditButton: true
            )
            WidgetStreakRow(snapshot: snapshot, compact: false)
            WidgetMonthCalendar(snapshot: snapshot)
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .layoutPriority(1)
            if snapshot.showsMarkPanel {
                WidgetMarkPanel(snapshot: snapshot)
            }
        }
        .padding(12)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .foregroundStyle(WidgetPalette.textPrimary)
    }
}

struct LargeWidgetView: View {
    let snapshot: WidgetSnapshot

    var body: some View {
        ReadyWidgetView(snapshot: snapshot)
    }
}

// MARK: - Medium widget

struct MediumWidgetView: View {
    let snapshot: WidgetSnapshot

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            WidgetHeader(
                snapshot: snapshot,
                showsArrows: true,
                compact: true,
                shortMonth: false,
                showsEditButton: true
            )
            WidgetStreakRow(snapshot: snapshot, compact: true)
            HStack(alignment: .center, spacing: 10) {
                WidgetWeekStrip(snapshot: snapshot)
                Spacer(minLength: 4)
                WidgetTodayBadge(snapshot: snapshot)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)

            if snapshot.showsMarkPanel {
                WidgetMarkPanel(snapshot: snapshot)
            }
        }
        .padding(11)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .foregroundStyle(WidgetPalette.textPrimary)
    }
}

private struct WidgetWeekStrip: View {
    let snapshot: WidgetSnapshot

    var body: some View {
        let days = snapshot.weekDays.isEmpty ? Array(snapshot.monthGrid.days.prefix(7)) : snapshot.weekDays
        HStack(spacing: 4) {
            ForEach(days) { day in
                VStack(spacing: 2) {
                    Text(weekdayLetter(for: day.date))
                        .font(.system(size: 7.5, weight: .bold))
                        .foregroundStyle(WidgetPalette.textTertiary)
                        .accessibilityHidden(true)
                    WidgetDateCircle(
                        day: day,
                        subjectName: snapshot.subjectName,
                        mark: snapshot.marks[day.id],
                        diameter: 27
                    )
                }
            }
        }
    }

    private func weekdayLetter(for date: Date) -> String {
        let formatter = DateFormatter()
        formatter.calendar = Calendar.autoupdatingCurrent
        formatter.locale = Calendar.autoupdatingCurrent.locale ?? Locale.current
        formatter.dateFormat = "EEEEE"
        return formatter.string(from: date)
    }
}

private struct WidgetTodayBadge: View {
    let snapshot: WidgetSnapshot

    var body: some View {
        VStack(alignment: .trailing, spacing: 4) {
            Text("TODAY")
                .font(.system(size: 7.5, weight: .bold))
                .tracking(0.6)
                .foregroundStyle(WidgetPalette.textTertiary)
            HStack(spacing: 4) {
                if let mark = snapshot.todayMark {
                    Text(mark.glyph)
                        .font(.system(size: 11))
                }
                Text(snapshot.todayMark?.title ?? "Unmarked")
                    .font(.system(size: 9, weight: .semibold))
                    .foregroundStyle(WidgetPalette.textSecondary)
                    .lineLimit(1)
            }
            .padding(.horizontal, 8)
            .padding(.vertical, 4)
            .widgetClayPill(fill: WidgetPalette.raised, raised: true, shadowScale: 0.2)
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Today: \(snapshot.todayMark?.title ?? "Unmarked")")
        .accessibilityIdentifier("widget-today-badge")
    }
}

// MARK: - Small widget

struct SmallWidgetView: View {
    let snapshot: WidgetSnapshot

    private var todayCell: DayCell? {
        snapshot.weekDays.first(where: \.isToday)
            ?? snapshot.monthGrid.days.first(where: { $0.id == snapshot.todayKey })
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 7) {
            WidgetHeader(
                snapshot: snapshot,
                showsArrows: false,
                compact: true,
                shortMonth: true,
                showsEditButton: false
            )

            HStack(alignment: .center, spacing: 9) {
                if let today = todayCell {
                    WidgetDateCircle(
                        day: today,
                        subjectName: snapshot.subjectName,
                        mark: snapshot.todayMark,
                        diameter: 42
                    )
                }
                VStack(alignment: .leading, spacing: 1.5) {
                    Text("Today")
                        .font(.system(size: 9, weight: .bold))
                        .tracking(0.6)
                        .foregroundStyle(WidgetPalette.textTertiary)
                    Text(snapshot.todayMark?.title ?? "Unmarked")
                        .font(.system(size: 10.5, weight: .bold, design: .rounded))
                        .foregroundStyle(WidgetPalette.textPrimary)
                        .lineLimit(1)
                        .minimumScaleFactor(0.72)
                    HStack(spacing: 4) {
                        Image(systemName: "flame.fill")
                            .font(.system(size: 8.5, weight: .bold))
                            .foregroundStyle(WidgetPalette.warm)
                        Text("\(snapshot.currentStreak) \(snapshot.currentStreak == 1 ? "day" : "days")")
                            .font(.system(size: 11, weight: .semibold))
                            .foregroundStyle(WidgetPalette.textPrimary)
                    }
                    Text("Best \(snapshot.bestStreak)")
                        .font(.system(size: 9, weight: .medium))
                        .foregroundStyle(WidgetPalette.textSecondary)
                }
                .accessibilityElement(children: .ignore)
                .accessibilityLabel(
                    "Today: \(snapshot.todayMark?.title ?? "Unmarked"). Current streak: \(snapshot.currentStreak) \(snapshot.currentStreak == 1 ? "day" : "days"). Best streak: \(snapshot.bestStreak) \(snapshot.bestStreak == 1 ? "day" : "days")."
                )
                .accessibilityIdentifier("small-widget-today-summary")
                Spacer(minLength: 0)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)

            if snapshot.showsMarkPanel {
                WidgetCompactMarkPanel(snapshot: snapshot)
            } else {
                HStack {
                    Spacer(minLength: 0)
                    WidgetMarkPanelToggle(snapshot: snapshot, compact: true)
                }
            }
        }
        .padding(11)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .foregroundStyle(WidgetPalette.textPrimary)
    }
}

// MARK: - Empty / error states

struct WidgetMessageView: View {
    let icon: String
    let title: String
    let message: String
    let family: WidgetFamily

    private var compact: Bool {
        family == .systemSmall
    }

    var body: some View {
        VStack(spacing: compact ? 7 : 10) {
            Image(systemName: icon)
                .font(.system(size: compact ? 20 : 26, weight: .semibold))
                .foregroundStyle(WidgetPalette.textPrimary.opacity(0.9))
                .frame(width: compact ? 42 : 56, height: compact ? 42 : 56)
                .widgetClayCircle(fill: WidgetPalette.raised, raised: true, shadowScale: 0.45)
                .accessibilityHidden(true)
            Text(title)
                .font(.system(size: compact ? 13 : 16, weight: .bold, design: .rounded))
                .foregroundStyle(WidgetPalette.textPrimary)
                .multilineTextAlignment(.center)
                .lineLimit(2)
                .minimumScaleFactor(0.8)
            Text(message)
                .font(.system(size: compact ? 9.5 : 11.5))
                .foregroundStyle(WidgetPalette.textSecondary)
                .multilineTextAlignment(.center)
                .lineLimit(compact ? 4 : 5)
                .minimumScaleFactor(0.85)
        }
        .padding(compact ? 12 : 22)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(title). \(message)")
        .accessibilityIdentifier("widget-message")
    }
}
