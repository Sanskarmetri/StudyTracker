import SwiftUI
import WidgetKit

enum WidgetPalette {
    static let accent = Color(red: 0.60, green: 0.55, blue: 1.0)
    static let complete = Color(red: 0.30, green: 0.84, blue: 0.56)
    static let incomplete = Color(red: 0.66, green: 0.69, blue: 0.78)
    static let lazyFellow = Color(red: 0.99, green: 0.66, blue: 0.28)
    static let warm = Color(red: 1.0, green: 0.62, blue: 0.30)
    static let gold = Color(red: 1.0, green: 0.82, blue: 0.36)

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
}

struct StudyWidgetView: View {
    let entry: StudyWidgetEntry

    var body: some View {
        ZStack {
            switch entry.content {
            case .ready(let snapshot):
                ReadyWidgetView(snapshot: snapshot)
            case .empty:
                WidgetMessageView(
                    icon: "calendar.badge.plus",
                    title: "No subjects yet",
                    message: "Open StudyTracker and add a subject to start your streak."
                )
            case .failed(let message):
                WidgetMessageView(
                    icon: "exclamationmark.triangle.fill",
                    title: "Couldn't read data",
                    message: message
                )
            }
        }
        .containerBackground(for: .widget) {
            WidgetBackground()
        }
    }
}

struct WidgetBackground: View {
    var body: some View {
        ZStack {
            LinearGradient(
                colors: [
                    Color(red: 0.08, green: 0.09, blue: 0.22),
                    Color(red: 0.14, green: 0.11, blue: 0.32),
                    Color(red: 0.07, green: 0.10, blue: 0.21)
                ],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
            RadialGradient(
                colors: [Color(red: 0.42, green: 0.36, blue: 1.0).opacity(0.38), Color.clear],
                center: .topTrailing,
                startRadius: 8,
                endRadius: 300
            )
            RadialGradient(
                colors: [Color(red: 1.0, green: 0.55, blue: 0.30).opacity(0.16), Color.clear],
                center: .bottomLeading,
                startRadius: 4,
                endRadius: 260
            )
        }
    }
}

private struct WidgetCalendarCell: Identifiable {
    let id: String
    let day: DayCell?
}

struct ReadyWidgetView: View {
    let snapshot: WidgetSnapshot

    private let columns = Array(repeating: GridItem(.flexible(), spacing: 4), count: 7)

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

    private var headerCaption: String {
        if snapshot.isFixed {
            return "Pinned subject"
        }
        return "Subject \(snapshot.position) of \(snapshot.totalSubjects)"
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            header
            streakRow
            calendar
            Spacer(minLength: 2)
            markButtons
        }
        .padding(14)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .foregroundStyle(.white)
    }

    // MARK: Header

    private var header: some View {
        HStack(alignment: .center, spacing: 8) {
            VStack(alignment: .leading, spacing: 1) {
                Text(snapshot.subjectName)
                    .font(.system(size: 18, weight: .bold, design: .rounded))
                    .lineLimit(1)
                    .minimumScaleFactor(0.65)
                HStack(spacing: 4) {
                    if snapshot.isFixed {
                        Image(systemName: "pin.fill")
                            .font(.system(size: 8, weight: .bold))
                    }
                    Text(headerCaption)
                        .font(.system(size: 10, weight: .medium))
                }
                .foregroundStyle(.white.opacity(0.55))
            }

            Spacer(minLength: 6)

            if snapshot.canSwitch {
                HStack(spacing: 6) {
                    arrowButton(systemName: "chevron.left", step: -1, label: "Previous subject")
                    arrowButton(systemName: "chevron.right", step: 1, label: "Next subject")
                }
            }
        }
    }

    private func arrowButton(systemName: String, step: Int, label: String) -> some View {
        Button(intent: SwitchWidgetSubjectIntent(step: step)) {
            Image(systemName: systemName)
                .font(.system(size: 10, weight: .bold))
                .foregroundStyle(.white.opacity(0.92))
                .frame(width: 26, height: 26)
                .background(Color.white.opacity(0.10), in: Circle())
                .overlay(Circle().strokeBorder(Color.white.opacity(0.12), lineWidth: 1))
                .contentShape(Circle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(label)
    }

    private var streakRow: some View {
        HStack(spacing: 6) {
            WidgetChip(
                icon: "flame.fill",
                iconColor: WidgetPalette.warm,
                text: "\(snapshot.currentStreak) \(snapshot.currentStreak == 1 ? "day" : "days")"
            )
            WidgetChip(
                icon: "trophy.fill",
                iconColor: WidgetPalette.gold,
                text: "Best \(snapshot.bestStreak)"
            )
            Spacer(minLength: 0)
        }
    }

    // MARK: Calendar

    private var calendar: some View {
        VStack(spacing: 5) {
            HStack(alignment: .firstTextBaseline) {
                Text(snapshot.monthGrid.title)
                    .font(.system(size: 12, weight: .semibold, design: .rounded))
                    .foregroundStyle(.white.opacity(0.92))
                Spacer(minLength: 6)
                Text("Today: \(snapshot.todayMark?.title ?? "Unmarked")")
                    .font(.system(size: 9.5, weight: .semibold))
                    .foregroundStyle(
                        snapshot.todayMark.map { WidgetPalette.color(for: $0) } ?? Color.white.opacity(0.5)
                    )
            }

            LazyVGrid(columns: columns, spacing: 3) {
                ForEach(Array(snapshot.monthGrid.weekdaySymbols.enumerated()), id: \.offset) { _, symbol in
                    Text(symbol)
                        .font(.system(size: 9, weight: .bold))
                        .foregroundStyle(.white.opacity(0.45))
                        .frame(maxWidth: .infinity)
                        .frame(height: 11)
                }
                ForEach(cells) { cell in
                    if let day = cell.day {
                        WidgetDayCell(day: day, mark: snapshot.marks[day.id])
                    } else {
                        Color.clear
                            .frame(height: 23)
                    }
                }
            }
        }
    }

    // MARK: Mark buttons

    private var markButtons: some View {
        HStack(spacing: 7) {
            ForEach(DayMark.allCases) { mark in
                WidgetMarkButton(
                    subjectID: snapshot.subjectID,
                    mark: mark,
                    isSelected: snapshot.todayMark == mark
                )
            }
        }
    }
}

struct WidgetChip: View {
    let icon: String
    let iconColor: Color
    let text: String

    var body: some View {
        HStack(spacing: 4) {
            Image(systemName: icon)
                .font(.system(size: 9, weight: .bold))
                .foregroundStyle(iconColor)
            Text(text)
                .font(.system(size: 10, weight: .semibold))
                .foregroundStyle(.white.opacity(0.88))
                .lineLimit(1)
        }
        .padding(.horizontal, 8)
        .padding(.vertical, 4)
        .background(Color.white.opacity(0.08), in: Capsule())
        .overlay(Capsule().strokeBorder(Color.white.opacity(0.08), lineWidth: 1))
    }
}

struct WidgetDayCell: View {
    let day: DayCell
    let mark: DayMark?

    private var fillColor: Color {
        if let mark {
            return WidgetPalette.color(for: mark).opacity(0.22)
        }
        return Color.white.opacity(day.isToday ? 0.12 : 0.06)
    }

    private var strokeColor: Color {
        if day.isToday {
            return Color.white.opacity(0.95)
        }
        if let mark {
            return WidgetPalette.color(for: mark).opacity(0.4)
        }
        return Color.clear
    }

    var body: some View {
        ZStack {
            RoundedRectangle(cornerRadius: 6, style: .continuous)
                .fill(fillColor)
            RoundedRectangle(cornerRadius: 6, style: .continuous)
                .strokeBorder(strokeColor, lineWidth: day.isToday ? 1.5 : 0.75)

            HStack(spacing: 1) {
                Text("\(day.dayNumber)")
                    .font(.system(size: 9.5, weight: .semibold, design: .rounded))
                    .foregroundStyle(.white.opacity(day.isFuture ? 0.35 : 0.9))
                if let mark {
                    Text(mark.glyph)
                        .font(.system(size: mark == .lazyFellow ? 8 : 8.5, weight: .bold, design: .rounded))
                        .foregroundStyle(mark == .lazyFellow ? Color.white : WidgetPalette.color(for: mark))
                }
            }
            .lineLimit(1)
            .minimumScaleFactor(0.7)
            .padding(.horizontal, 2)
        }
        .frame(height: 23)
        .opacity(day.isFuture ? 0.55 : 1)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Day \(day.dayNumber), \(mark?.title ?? "unmarked")")
    }
}

struct WidgetMarkButton: View {
    let subjectID: UUID
    let mark: DayMark
    let isSelected: Bool

    private var tint: Color {
        WidgetPalette.color(for: mark)
    }

    private var glyphColor: Color {
        if mark == .lazyFellow {
            return Color.white
        }
        return isSelected ? Color.white : tint
    }

    var body: some View {
        Button(intent: MarkTodayIntent(subjectID: subjectID.uuidString, mark: mark)) {
            VStack(spacing: 1) {
                Text(mark.glyph)
                    .font(.system(size: 15, weight: .bold, design: .rounded))
                    .foregroundStyle(glyphColor)
                Text(mark.title)
                    .font(.system(size: 9.5, weight: .semibold))
                    .foregroundStyle(.white.opacity(isSelected ? 0.98 : 0.78))
                    .lineLimit(1)
                    .minimumScaleFactor(0.75)
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 6)
            .padding(.horizontal, 4)
            .background(
                isSelected ? tint.opacity(0.34) : Color.white.opacity(0.07),
                in: RoundedRectangle(cornerRadius: 11, style: .continuous)
            )
            .overlay(
                RoundedRectangle(cornerRadius: 11, style: .continuous)
                    .strokeBorder(isSelected ? tint.opacity(0.95) : Color.white.opacity(0.10), lineWidth: 1)
            )
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel("Mark today \(mark.title)")
    }
}

struct WidgetMessageView: View {
    let icon: String
    let title: String
    let message: String

    var body: some View {
        VStack(spacing: 10) {
            Image(systemName: icon)
                .font(.system(size: 30, weight: .semibold))
                .foregroundStyle(.white.opacity(0.85))
            Text(title)
                .font(.system(size: 16, weight: .bold, design: .rounded))
                .foregroundStyle(.white)
            Text(message)
                .font(.system(size: 11.5))
                .foregroundStyle(.white.opacity(0.65))
                .multilineTextAlignment(.center)
                .lineLimit(5)
        }
        .padding(22)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
}
