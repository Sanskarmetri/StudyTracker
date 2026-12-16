import SwiftUI

/// One date cell in the app's monthly calendar.
struct DayCellView: View {
    let day: DayCell
    let mark: DayMark?
    let onTap: () -> Void

    @State private var isHovering = false

    private var fillColor: Color {
        if let mark {
            return Theme.color(for: mark).opacity(0.13)
        }
        if day.isFuture {
            return Color.primary.opacity(0.02)
        }
        if isHovering {
            return Color.primary.opacity(0.07)
        }
        return Color.primary.opacity(0.035)
    }

    private var borderColor: Color {
        if day.isToday {
            return Theme.accent
        }
        if let mark {
            return Theme.color(for: mark).opacity(0.38)
        }
        return Color.primary.opacity(0.07)
    }

    private var numberColor: Color {
        if day.isFuture {
            return Color.secondary.opacity(0.55)
        }
        return Color.primary.opacity(0.86)
    }

    var body: some View {
        Button(action: onTap) {
            ZStack(alignment: .topLeading) {
                RoundedRectangle(cornerRadius: 13, style: .continuous)
                    .fill(fillColor)
                RoundedRectangle(cornerRadius: 13, style: .continuous)
                    .strokeBorder(borderColor, lineWidth: day.isToday ? 2 : 1)

                VStack(alignment: .leading, spacing: 0) {
                    HStack {
                        Text("\(day.dayNumber)")
                            .font(.system(size: 13, weight: day.isToday ? .bold : .semibold, design: .rounded))
                            .foregroundStyle(numberColor)
                        Spacer()
                        if let mark {
                            Text(mark.glyph)
                                .font(.system(size: mark == .lazyFellow ? 16 : 17, weight: .bold, design: .rounded))
                                .foregroundStyle(mark == .lazyFellow ? Color.primary : Theme.color(for: mark))
                        }
                    }
                    Spacer(minLength: 0)
                    if let mark {
                        Text(mark.title)
                            .font(.system(size: 9.5, weight: .semibold))
                            .foregroundStyle(Theme.color(for: mark))
                            .lineLimit(1)
                    }
                }
                .padding(9)
            }
            .frame(height: 76)
            .contentShape(RoundedRectangle(cornerRadius: 13, style: .continuous))
        }
        .buttonStyle(.plain)
        .disabled(day.isFuture)
        .opacity(day.isFuture ? 0.62 : 1)
        .onHover { hovering in
            isHovering = hovering
        }
        .help(day.isFuture ? "Future dates can't be marked" : "Click to mark or clear this day")
        .accessibilityLabel(accessibilityText)
    }

    private var accessibilityText: String {
        let formatter = DateFormatter()
        formatter.dateStyle = .long
        let dateText = formatter.string(from: day.date)
        let status = mark?.title ?? "Unmarked"
        return "\(dateText), \(status)"
    }
}
