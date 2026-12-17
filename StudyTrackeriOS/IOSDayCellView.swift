import SwiftUI

/// One puffy circular date in the iPhone monthly calendar. Tapping a past or
/// current date opens the mark chooser; future dates are disabled.
struct IOSDayCellView: View {
    let day: DayCell
    let mark: DayMark?
    let isSelected: Bool
    let diameter: CGFloat
    let onTap: () -> Void

    private var fillColor: Color {
        if day.isFuture { return IOSTheme.future }
        if let mark { return IOSTheme.color(for: mark) }
        return IOSTheme.unmarked
    }

    private var numberColor: Color {
        if day.isFuture { return IOSTheme.textTertiary }
        return IOSTheme.textColor(for: mark)
    }

    private var numberSize: CGFloat {
        if mark != nil {
            return max(9.5, min(14.5, diameter * 0.34))
        }
        return max(11.5, min(16, diameter * 0.4))
    }

    private var emojiSize: CGFloat {
        max(9.5, min(15, diameter * 0.36))
    }

    var body: some View {
        Button(action: onTap) {
            ZStack {
                if isSelected && !day.isFuture {
                    Circle()
                        .stroke(IOSTheme.selection.opacity(0.9), lineWidth: 1.4)
                        .frame(width: diameter + 6, height: diameter + 6)
                }

                if day.isToday {
                    Circle()
                        .stroke(IOSTheme.accent, lineWidth: 1.8)
                        .frame(width: diameter + 3, height: diameter + 3)
                }

                dateFace
                    .frame(width: diameter, height: diameter)
                    .iosClayCircle(
                        fill: fillColor,
                        raised: !day.isFuture,
                        shadowScale: day.isFuture ? 0.16 : 0.32
                    )
            }
            .frame(maxWidth: .infinity)
            .frame(height: diameter + 12)
            .contentShape(Rectangle())
        }
        .buttonStyle(IOSPressStyle(scale: 0.92))
        .disabled(day.isFuture)
        .opacity(day.isFuture ? 0.42 : 1)
        .accessibilityLabel(accessibilityText)
        .accessibilityHint(day.isFuture ? "Future dates can't be marked" : "Opens mark options")
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }

    @ViewBuilder
    private var dateFace: some View {
        if let mark {
            VStack(spacing: -2) {
                Text("\(day.dayNumber)")
                    .font(.system(size: numberSize, weight: day.isToday ? .bold : .semibold, design: .rounded))
                    .foregroundStyle(numberColor)
                    .lineLimit(1)
                    .minimumScaleFactor(0.75)
                Text(mark.glyph)
                    .font(.system(size: emojiSize))
                    .lineLimit(1)
                    .minimumScaleFactor(0.75)
            }
            .accessibilityHidden(true)
        } else {
            Text("\(day.dayNumber)")
                .font(.system(size: numberSize, weight: day.isToday ? .bold : .semibold, design: .rounded))
                .foregroundStyle(numberColor)
                .lineLimit(1)
                .minimumScaleFactor(0.75)
                .accessibilityHidden(true)
        }
    }

    private var accessibilityText: String {
        let formatter = DateFormatter()
        formatter.dateStyle = .long
        let dateText = formatter.string(from: day.date)
        let status: String
        if let mark {
            status = "\(mark.title), \(mark.glyph)"
        } else {
            status = "Unmarked"
        }
        var text = "\(dateText), \(status)"
        if day.isToday { text += ", today" }
        if isSelected { text += ", selected" }
        return text
    }
}
