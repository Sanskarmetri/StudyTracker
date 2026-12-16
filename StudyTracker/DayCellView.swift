import SwiftUI

/// One puffy circular date in the app's monthly calendar.
struct DayCellView: View {
    let day: DayCell
    let mark: DayMark?
    let isSelected: Bool
    let diameter: CGFloat
    let onTap: () -> Void
    let onHoverChange: (Bool) -> Void

    @State private var isHovering = false

    private var fillColor: Color {
        if day.isFuture {
            return Theme.future
        }
        if let mark {
            return Theme.color(for: mark)
        }
        return isHovering ? Theme.clayHover : Theme.unmarked
    }

    private var numberColor: Color {
        if day.isFuture {
            return Theme.textTertiary
        }
        return Theme.textColor(for: mark)
    }

    private var numberSize: CGFloat {
        if mark != nil {
            return max(9.5, min(15.5, diameter * 0.32))
        }
        return max(11, min(17, diameter * 0.36))
    }

    private var emojiSize: CGFloat {
        max(9.5, min(16, diameter * 0.34))
    }

    var body: some View {
        Button(action: onTap) {
            ZStack {
                if isSelected && !day.isFuture {
                    Circle()
                        .stroke(Theme.selection.opacity(0.88), lineWidth: 1.4)
                        .frame(width: diameter + 8, height: diameter + 8)
                }

                if day.isToday {
                    Circle()
                        .stroke(Theme.accent, lineWidth: 1.8)
                        .frame(width: diameter + 4, height: diameter + 4)
                }

                dateFace
                    .frame(width: diameter, height: diameter)
                    .clayCircle(
                        fill: fillColor,
                        raised: !day.isFuture,
                        shadowScale: day.isFuture ? 0.22 : 0.38
                    )
                    .scaleEffect(isHovering && !day.isFuture ? 1.05 : 1)
            }
            .frame(height: diameter + 10)
            .contentShape(Rectangle())
        }
        .buttonStyle(ClayPressStyle(scale: 0.94))
        .disabled(day.isFuture)
        .opacity(day.isFuture ? 0.42 : 1)
        .onHover { hovering in
            guard !day.isFuture else { return }
            isHovering = hovering
            onHoverChange(hovering)
        }
        .animation(.spring(response: 0.25, dampingFraction: 0.75), value: isHovering)
        .help(day.isFuture ? "Future dates can't be marked" : "Hover or click to mark or clear this day")
        .accessibilityLabel(accessibilityText)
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
