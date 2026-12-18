import SwiftUI

/// One puffy circular date in the app's monthly calendar.
struct DayCellView: View {
    let day: DayCell
    let subjectName: String
    let mark: DayMark?
    let isSelected: Bool
    let diameter: CGFloat
    let focusBinding: FocusState<String?>.Binding
    let onTap: () -> Void
    let onMove: (MoveCommandDirection) -> Void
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
            .frame(width: diameter + 10, height: diameter + 10)
            .contentShape(Rectangle())
        }
        .buttonStyle(ClayPressStyle(scale: 0.94, focusShape: .circle))
        .focusEffectDisabled()
        .focused(focusBinding, equals: day.id)
        .onMoveCommand(perform: onMove)
        .disabled(day.isFuture)
        .onHover { hovering in
            guard !day.isFuture else { return }
            isHovering = hovering
            onHoverChange(hovering)
        }
        .animation(.spring(response: 0.25, dampingFraction: 0.75), value: isHovering)
        .help(day.isFuture ? "Future dates can't be marked" : "\(mark?.title ?? "Unmarked") — click or press Space or Return to change")
        .accessibilityLabel(accessibilityLabel)
        .accessibilityValue(accessibilityValue)
        .accessibilityHint(accessibilityHint)
        .accessibilityAddTraits(isSelected ? .isSelected : [])
        .accessibilityIdentifier("calendar-day-\(day.id)")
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

    private var accessibilityLabel: String {
        let formatter = DateFormatter()
        formatter.dateStyle = .full
        formatter.timeStyle = .none
        let dateText = formatter.string(from: day.date)
        let status = day.isFuture ? "future date" : (mark?.title ?? "Unmarked")
        return "\(dateText), \(subjectName), \(status)"
    }

    private var accessibilityValue: String {
        day.isToday ? "Today" : ""
    }

    private var accessibilityHint: String {
        if day.isFuture {
            return "Future dates can't be marked"
        }
        return "Opens mark options for this date"
    }
}
