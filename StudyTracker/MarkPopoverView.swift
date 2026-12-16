import SwiftUI

/// Puffy clay options that appear when hovering a past/today date or clicking it.
struct MarkPopoverView: View {
    let date: Date
    let currentMark: DayMark?
    let onSelect: (DayMark?) -> Void

    private let columns = Array(repeating: GridItem(.flexible(), spacing: 7), count: 4)

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            VStack(alignment: .leading, spacing: 2) {
                Text(StudyCalendar.dayTitle(for: date))
                    .font(.system(size: 14, weight: .bold, design: .rounded))
                    .foregroundStyle(Theme.textPrimary)
                Text("Choose a mark")
                    .font(.system(size: 10.5, weight: .medium))
                    .foregroundStyle(Theme.textSecondary)
            }

            LazyVGrid(columns: columns, spacing: 7) {
                ForEach(DayMark.allCases) { mark in
                    markOption(mark)
                }
                clearOption
            }
        }
        .padding(14)
        .frame(width: 282)
        .background(Theme.clayDeep)
        .preferredColorScheme(.dark)
    }

    private func markOption(_ mark: DayMark) -> some View {
        let isCurrent = currentMark == mark
        return Button {
            onSelect(mark)
        } label: {
            VStack(spacing: 5) {
                Text(mark.glyph)
                    .font(.system(size: 19))
                    .frame(width: 42, height: 42)
                    .clayCircle(
                        fill: isCurrent ? Theme.color(for: mark) : Theme.clayButton,
                        raised: true,
                        shadowScale: 0.34
                    )
                    .overlay {
                        if isCurrent {
                            Circle()
                                .strokeBorder(Color.white.opacity(0.55), lineWidth: 1.2)
                        }
                    }
                Text(mark.title)
                    .font(.system(size: 9.5, weight: .semibold))
                    .foregroundStyle(isCurrent ? Theme.textPrimary : Theme.textSecondary)
                    .lineLimit(1)
                    .minimumScaleFactor(0.72)
            }
            .frame(maxWidth: .infinity)
            .contentShape(Rectangle())
        }
        .buttonStyle(ClayPressStyle())
        .accessibilityLabel("\(mark.title), \(mark.glyph)")
        .accessibilityAddTraits(isCurrent ? .isSelected : [])
    }

    private var clearOption: some View {
        Button {
            onSelect(nil)
        } label: {
            VStack(spacing: 5) {
                Image(systemName: "eraser.fill")
                    .font(.system(size: 14, weight: .bold))
                    .foregroundStyle(Theme.textSecondary)
                    .frame(width: 42, height: 42)
                    .clayCircle(fill: Theme.clayButton, raised: true, shadowScale: 0.34)
                Text("Clear")
                    .font(.system(size: 9.5, weight: .semibold))
                    .foregroundStyle(Theme.textSecondary)
                    .lineLimit(1)
            }
            .frame(maxWidth: .infinity)
            .contentShape(Rectangle())
        }
        .buttonStyle(ClayPressStyle())
        .accessibilityLabel("Clear mark")
    }
}
