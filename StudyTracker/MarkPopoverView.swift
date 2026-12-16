import SwiftUI

/// Popover that appears when a date in the calendar is clicked.
struct MarkPopoverView: View {
    let date: Date
    let currentMark: DayMark?
    let onSelect: (DayMark?) -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            VStack(alignment: .leading, spacing: 2) {
                Text(StudyCalendar.dayTitle(for: date))
                    .font(.system(size: 14, weight: .semibold, design: .rounded))
                Text("How did this day go?")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            VStack(spacing: 5) {
                ForEach(DayMark.allCases) { mark in
                    Button {
                        onSelect(mark)
                    } label: {
                        HStack(spacing: 10) {
                            Text(mark.glyph)
                                .font(.system(size: 15, weight: .bold, design: .rounded))
                                .foregroundStyle(mark == .lazyFellow ? Color.primary : Theme.color(for: mark))
                                .frame(width: 28, height: 28)
                                .background(Theme.color(for: mark).opacity(0.16), in: RoundedRectangle(cornerRadius: 8, style: .continuous))
                            Text(mark.title)
                                .font(.system(size: 13, weight: .medium))
                            Spacer()
                            if currentMark == mark {
                                Image(systemName: "checkmark")
                                    .font(.system(size: 11, weight: .bold))
                                    .foregroundStyle(Theme.color(for: mark))
                            }
                        }
                        .padding(.horizontal, 8)
                        .padding(.vertical, 5)
                        .background(
                            currentMark == mark ? Theme.color(for: mark).opacity(0.13) : Color.primary.opacity(0.04),
                            in: RoundedRectangle(cornerRadius: 10, style: .continuous)
                        )
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                }
            }

            if currentMark != nil {
                Divider().opacity(0.6)
                Button {
                    onSelect(nil)
                } label: {
                    HStack(spacing: 10) {
                        Image(systemName: "eraser")
                            .font(.system(size: 12, weight: .semibold))
                            .frame(width: 28, height: 24)
                        Text("Clear mark")
                            .font(.system(size: 13, weight: .medium))
                        Spacer()
                    }
                    .padding(.horizontal, 8)
                    .padding(.vertical, 4)
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
            }
        }
        .padding(14)
        .frame(width: 238)
    }
}
