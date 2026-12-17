import SwiftUI

/// Touch-friendly mark chooser shown when a past or current date is tapped.
/// Offers 🏔️ Complete, 👀 Incomplete, 😴 Lazy Fellow, and Clear.
struct IOSMarkSheet: View {
    @Environment(\.dismiss) private var dismiss

    let subjectName: String
    let date: Date
    let currentMark: DayMark?
    let onSelect: (DayMark?) -> Void

    private let columns = Array(repeating: GridItem(.flexible(), spacing: 8), count: 4)

    var body: some View {
        ZStack {
            IOSTheme.clayDeep.ignoresSafeArea()

            VStack(alignment: .leading, spacing: 18) {
                HStack(alignment: .center, spacing: 12) {
                    VStack(alignment: .leading, spacing: 3) {
                        Text(StudyCalendar.dayTitle(for: date))
                            .font(.system(size: 19, weight: .bold, design: .rounded))
                            .foregroundStyle(IOSTheme.textPrimary)
                        Text(subjectName)
                            .font(.footnote.weight(.medium))
                            .foregroundStyle(IOSTheme.textSecondary)
                            .lineLimit(1)
                    }

                    Spacer(minLength: 8)

                    HStack(spacing: 5) {
                        if let currentMark {
                            Text(currentMark.glyph)
                                .font(.system(size: 13))
                        }
                        Text(currentMark?.title ?? "Unmarked")
                            .font(.caption.weight(.semibold))
                            .foregroundStyle(IOSTheme.textPrimary)
                            .lineLimit(1)
                    }
                    .padding(.horizontal, 11)
                    .padding(.vertical, 8)
                    .iosClayPill(fill: IOSTheme.clayRaised, raised: true, shadowScale: 0.26)
                }

                LazyVGrid(columns: columns, spacing: 12) {
                    ForEach(DayMark.allCases) { mark in
                        markOption(mark)
                    }
                    clearOption
                }

                Text("Tap a mark to save it for this day.")
                    .font(.caption2.weight(.medium))
                    .foregroundStyle(IOSTheme.textTertiary)
            }
            .padding(.horizontal, 20)
            .padding(.top, 8)
            .padding(.bottom, 18)
        }
        .preferredColorScheme(.dark)
        .presentationDetents([.height(245)])
        .presentationDragIndicator(.visible)
        .presentationCornerRadius(28)
        .presentationBackground(IOSTheme.clayDeep)
    }

    private func markOption(_ mark: DayMark) -> some View {
        let isCurrent = currentMark == mark
        return Button {
            onSelect(mark)
            dismiss()
        } label: {
            VStack(spacing: 7) {
                Text(mark.glyph)
                    .font(.system(size: 21))
                    .frame(width: 50, height: 50)
                    .iosClayCircle(
                        fill: isCurrent ? IOSTheme.color(for: mark) : IOSTheme.clayButton,
                        raised: true,
                        shadowScale: 0.34
                    )
                    .overlay {
                        if isCurrent {
                            Circle()
                                .strokeBorder(Color.white.opacity(0.6), lineWidth: 1.3)
                        }
                    }
                Text(mark.title)
                    .font(.system(size: 10.5, weight: .semibold))
                    .foregroundStyle(isCurrent ? IOSTheme.textPrimary : IOSTheme.textSecondary)
                    .lineLimit(1)
                    .minimumScaleFactor(0.68)
            }
            .frame(maxWidth: .infinity)
            .contentShape(Rectangle())
        }
        .buttonStyle(IOSPressStyle())
        .accessibilityLabel("\(mark.title), \(mark.glyph)")
        .accessibilityAddTraits(isCurrent ? .isSelected : [])
    }

    private var clearOption: some View {
        Button {
            onSelect(nil)
            dismiss()
        } label: {
            VStack(spacing: 7) {
                Image(systemName: "eraser.fill")
                    .font(.system(size: 16, weight: .bold))
                    .foregroundStyle(IOSTheme.textSecondary)
                    .frame(width: 50, height: 50)
                    .iosClayCircle(fill: IOSTheme.clayButton, raised: true, shadowScale: 0.34)
                Text("Clear")
                    .font(.system(size: 10.5, weight: .semibold))
                    .foregroundStyle(IOSTheme.textSecondary)
                    .lineLimit(1)
            }
            .frame(maxWidth: .infinity)
            .contentShape(Rectangle())
        }
        .buttonStyle(IOSPressStyle())
        .accessibilityLabel("Clear mark")
    }
}
