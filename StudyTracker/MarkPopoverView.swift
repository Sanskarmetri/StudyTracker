import SwiftUI

/// Puffy clay options that appear when hovering a past/today date or clicking it.
struct MarkPopoverView: View {
    let date: Date
    let subjectName: String
    let currentMark: DayMark?
    let autoFocusOptions: Bool
    let onSelect: (DayMark?) -> Void
    let onCancel: () -> Void

    @FocusState private var focusedOption: MarkPopoverFocus?

    private let columns = Array(repeating: GridItem(.flexible(), spacing: 7), count: 4)

    private enum MarkPopoverFocus: Hashable {
        case mark(DayMark)
        case clear
    }

    private var initialFocus: MarkPopoverFocus {
        if let currentMark {
            return .mark(currentMark)
        }
        return .mark(.complete)
    }

    private var dateTitle: String {
        StudyCalendar.dayTitle(for: date)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            VStack(alignment: .leading, spacing: 2) {
                Text(dateTitle)
                    .font(.system(size: 14, weight: .bold, design: .rounded))
                    .foregroundStyle(Theme.textPrimary)
                    .accessibilityAddTraits(.isHeader)
                Text("Choose a mark")
                    .font(.system(size: 10.5, weight: .medium))
                    .foregroundStyle(Theme.textSecondary)
            }
            .accessibilityElement(children: .combine)
            .accessibilityLabel("\(dateTitle), choose a mark for \(subjectName)")

            LazyVGrid(columns: columns, spacing: 7) {
                ForEach(DayMark.allCases) { mark in
                    markOption(mark)
                }
                clearOption
            }
            .focusSection()
        }
        .padding(14)
        .frame(width: 282)
        .background(Theme.clayDeep)
        .preferredColorScheme(.dark)
        .task(id: autoFocusOptions) {
            guard autoFocusOptions else { return }
            let target = initialFocus
            await Task.yield()
            try? await Task.sleep(nanoseconds: 80_000_000)
            for attempt in 0..<3 {
                guard !Task.isCancelled else { return }
                await MainActor.run {
                    focusedOption = target
                }
                try? await Task.sleep(nanoseconds: 50_000_000)
                let applied = await MainActor.run {
                    focusedOption != nil
                }
                if applied { break }
                if attempt < 2 {
                    try? await Task.sleep(nanoseconds: 50_000_000)
                }
            }
        }
        .onExitCommand(perform: onCancel)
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
                                .strokeBorder(Color.black, lineWidth: 1.5)
                        }
                    }
                    .overlay(alignment: .topTrailing) {
                        if isCurrent {
                            Image(systemName: "checkmark")
                                .font(.system(size: 7.5, weight: .black))
                                .foregroundStyle(.black)
                                .frame(width: 15, height: 15)
                                .background(Circle().fill(Color.white))
                                .overlay {
                                    Circle().strokeBorder(Color.black.opacity(0.45), lineWidth: 0.5)
                                }
                                .offset(x: 3, y: -3)
                                .accessibilityHidden(true)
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
        .buttonStyle(ClayPressStyle(focusShape: .rounded(12)))
        .focusEffectDisabled()
        .focused($focusedOption, equals: .mark(mark))
        .accessibilityLabel("Mark \(mark.title) for \(subjectName) on \(dateTitle)")
        .accessibilityValue(isCurrent ? "Current mark" : "")
        .accessibilityHint("Sets this day's status to \(mark.title).")
        .accessibilityAddTraits(isCurrent ? .isSelected : [])
        .accessibilityIdentifier("mark-option-\(mark.rawValue)")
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
        .buttonStyle(ClayPressStyle(focusShape: .rounded(12)))
        .focusEffectDisabled()
        .focused($focusedOption, equals: .clear)
        .accessibilityLabel("Clear mark for \(subjectName) on \(dateTitle)")
        .accessibilityValue(currentMark == nil ? "Already unmarked" : "")
        .accessibilityHint("Removes the mark from this day.")
        .accessibilityIdentifier("mark-option-clear")
    }
}
