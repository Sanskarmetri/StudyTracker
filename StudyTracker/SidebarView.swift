import SwiftUI

struct SidebarView: View {
    @EnvironmentObject private var model: StudyViewModel

    var body: some View {
        VStack(spacing: 0) {
            brandHeader
            subjectHeader

            if model.document.subjects.isEmpty {
                emptyState
            } else {
                ScrollView {
                    VStack(spacing: 8) {
                        ForEach(model.document.subjects) { subject in
                            let isSelected = model.document.effectiveSelectedSubjectID == subject.id
                            let currentStreak = StreakEngine.currentStreak(marks: subject.marks)
                            Button {
                                model.selectSubject(subject.id)
                            } label: {
                                SubjectRowView(
                                    subject: subject,
                                    isSelected: isSelected,
                                    currentStreak: currentStreak
                                )
                            }
                            .buttonStyle(ClayPressStyle(scale: 0.99, focusShape: .rounded(15)))
                            .focusEffectDisabled()
                            .help(subject.name)
                            .accessibilityLabel(subject.name)
                            .accessibilityValue(streakDescription(currentStreak))
                            .accessibilityHint("Shows this subject's calendar. Use the context menu or accessibility actions to rename or delete it.")
                            .accessibilityAddTraits(isSelected ? .isSelected : [])
                            .accessibilityIdentifier("subject-row-\(subject.id.uuidString)")
                            .accessibilityAction(named: "Rename Subject") {
                                model.subjectToRename = subject
                            }
                            .accessibilityAction(named: "Delete Subject") {
                                model.subjectPendingDeletion = subject
                            }
                            .contextMenu {
                                Button("Rename Subject…") {
                                    model.subjectToRename = subject
                                }
                                Button("Delete Subject…", role: .destructive) {
                                    model.subjectPendingDeletion = subject
                                }
                            }
                        }
                    }
                    .padding(.horizontal, 10)
                    .padding(.top, 2)
                    .padding(.bottom, 16)
                }
                .scrollIndicators(.hidden)
            }

            if !model.document.subjects.isEmpty {
                footerHint
            }
        }
        .background(Theme.sidebar.ignoresSafeArea())
        .overlay(alignment: .trailing) {
            Rectangle()
                .fill(Color.white.opacity(0.055))
                .frame(width: 1)
                .ignoresSafeArea()
        }
    }

    private func streakDescription(_ days: Int) -> String {
        if days > 0 {
            return "current streak \(days) \(days == 1 ? "day" : "days")"
        }
        return "no active streak"
    }

    private var brandHeader: some View {
        HStack(spacing: 10) {
            Image(systemName: "calendar.badge.checkmark")
                .font(.system(size: 15, weight: .bold))
                .foregroundStyle(.black)
                .frame(width: 36, height: 36)
                .clayCircle(fill: Theme.accent, raised: true, shadowScale: 0.48)
                .accessibilityHidden(true)

            VStack(alignment: .leading, spacing: 1) {
                Text("StudyTracker")
                    .font(.system(size: 15, weight: .bold, design: .rounded))
                    .foregroundStyle(Theme.textPrimary)
                Text("Daily activity")
                    .font(.system(size: 10.5, weight: .medium))
                    .foregroundStyle(Theme.textSecondary)
            }
            Spacer(minLength: 0)
        }
        .padding(.horizontal, 14)
        .padding(.top, 16)
        .padding(.bottom, 14)
        .accessibilityElement(children: .combine)
        .accessibilityLabel("StudyTracker, daily activity")
        .accessibilityAddTraits(.isHeader)
    }

    private var subjectHeader: some View {
        HStack(spacing: 7) {
            HStack(spacing: 7) {
                Text("SUBJECTS")
                    .font(.system(size: 10, weight: .bold))
                    .tracking(0.9)
                    .foregroundStyle(Theme.textTertiary)

                Text("\(model.document.subjects.count)")
                    .font(.system(size: 10, weight: .bold, design: .rounded))
                    .foregroundStyle(Theme.textSecondary)
                    .padding(.horizontal, 7)
                    .padding(.vertical, 2.5)
                    .clayPill(fill: Theme.clayDeep, raised: false, shadowScale: 0.2)
            }
            .accessibilityElement(children: .combine)
            .accessibilityLabel("Subjects, \(model.document.subjects.count)")

            Spacer(minLength: 0)

            Button {
                model.isAddingSubject = true
            } label: {
                Image(systemName: "plus")
                    .font(.system(size: 11, weight: .bold))
                    .foregroundStyle(.black)
                    .frame(width: 27, height: 27)
                    .clayCircle(fill: Theme.accent, raised: true, shadowScale: 0.4)
                    .contentShape(Circle())
            }
            .buttonStyle(ClayPressStyle(focusShape: .circle))
            .focusEffectDisabled()
            .help("Add subject (⌘N)")
            .accessibilityLabel("Add subject")
            .accessibilityHint("Creates a new subject")
            .accessibilityIdentifier("sidebar-add-subject")
        }
        .padding(.horizontal, 16)
        .padding(.bottom, 10)
    }

    private var emptyState: some View {
        VStack(spacing: 10) {
            Image(systemName: "book.closed.fill")
                .font(.system(size: 22))
                .foregroundStyle(Theme.textSecondary)
                .frame(width: 52, height: 52)
                .clayCircle(fill: Theme.clayRaised, raised: true, shadowScale: 0.45)
                .accessibilityHidden(true)
            VStack(spacing: 4) {
                Text("No subjects yet")
                    .font(.system(size: 13, weight: .semibold, design: .rounded))
                    .foregroundStyle(Theme.textPrimary)
                Text("Add your first subject to start a streak.")
                    .font(.caption)
                    .foregroundStyle(Theme.textSecondary)
                    .multilineTextAlignment(.center)
            }
            .accessibilityElement(children: .combine)
            .accessibilityLabel("No subjects yet. Add your first subject to start a streak.")
            Button("Add Subject") {
                model.isAddingSubject = true
            }
            .buttonStyle(ClayPressStyle(focusShape: .capsule))
            .focusEffectDisabled()
            .font(.system(size: 12, weight: .semibold))
            .foregroundStyle(.black)
            .padding(.horizontal, 13)
            .padding(.vertical, 7)
            .clayPill(fill: Theme.accent, raised: true, shadowScale: 0.4)
            .controlSize(.small)
            .help("Add a subject")
            .accessibilityHint("Creates a new subject")
            .accessibilityIdentifier("sidebar-empty-add-subject")
        }
        .padding(.horizontal, 18)
        .padding(.top, 26)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
    }

    private var footerHint: some View {
        VStack(spacing: 0) {
            LinearGradient(
                colors: [Color.black.opacity(0.45), Color.white.opacity(0.055), Color.black.opacity(0.2)],
                startPoint: .leading,
                endPoint: .trailing
            )
            .frame(height: 1)

            HStack(spacing: 7) {
                Image(systemName: "hand.draw")
                    .font(.system(size: 10.5))
                    .foregroundStyle(Theme.textTertiary)
                    .accessibilityHidden(true)
                Text("Swipe or use ◀ ▶")
                    .font(.system(size: 10, weight: .medium))
                    .foregroundStyle(Theme.textTertiary)
                    .lineLimit(1)
                Spacer(minLength: 0)
            }
            .padding(.horizontal, 14)
            .padding(.vertical, 11)
            .accessibilityElement(children: .ignore)
            .accessibilityLabel("Switch subjects by swiping or using Command left bracket and Command right bracket")
            .accessibilityIdentifier("sidebar-shortcut-hint")
        }
    }
}

struct SubjectRowView: View {
    let subject: Subject
    let isSelected: Bool
    let currentStreak: Int

    @State private var isHovering = false

    private var initial: String {
        String(subject.name.prefix(1)).uppercased()
    }

    private var rowFill: Color {
        if isSelected {
            return isHovering ? Theme.claySelectedHover : Theme.claySelected
        }
        if isHovering {
            return Theme.clayRaised
        }
        return Theme.clayDeep
    }

    var body: some View {
        HStack(spacing: 10) {
            Text(initial.isEmpty ? "•" : initial)
                .font(.system(size: 13, weight: .bold, design: .rounded))
                .foregroundStyle(isSelected ? .black : Theme.textPrimary)
                .frame(width: 32, height: 32)
                .clayCircle(
                    fill: isSelected ? Theme.accent : Theme.clayButton,
                    raised: true,
                    shadowScale: 0.32
                )
                .accessibilityHidden(true)

            VStack(alignment: .leading, spacing: 2) {
                Text(subject.name)
                    .font(.system(size: 13, weight: isSelected ? .semibold : .medium))
                    .foregroundStyle(Theme.textPrimary)
                    .lineLimit(1)
                if currentStreak > 0 {
                    HStack(spacing: 4) {
                        Image(systemName: "flame.fill")
                            .font(.system(size: 9, weight: .semibold))
                            .foregroundStyle(Theme.incomplete)
                            .accessibilityHidden(true)
                        Text("\(currentStreak) \(currentStreak == 1 ? "day" : "days")")
                            .font(.system(size: 10.5, weight: .medium))
                            .foregroundStyle(Theme.textSecondary)
                    }
                } else {
                    Text("No active streak")
                        .font(.system(size: 10.5, weight: .medium))
                        .foregroundStyle(Theme.textTertiary)
                }
            }

            Spacer(minLength: 4)

            if isSelected {
                Image(systemName: "chevron.right")
                    .font(.system(size: 9, weight: .bold))
                    .foregroundStyle(Theme.accent)
                    .accessibilityHidden(true)
            }
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 9)
        .clayRoundedRect(
            cornerRadius: 15,
            fill: rowFill,
            raised: isSelected || isHovering,
            shadowScale: isSelected ? 0.36 : 0.28
        )
        .overlay(
            RoundedRectangle(cornerRadius: 15, style: .continuous)
                .strokeBorder(isSelected ? Theme.accent.opacity(0.52) : Color.white.opacity(0.05), lineWidth: 1)
        )
        .contentShape(RoundedRectangle(cornerRadius: 15, style: .continuous))
        .onHover { hovering in
            isHovering = hovering
        }
        .animation(.easeOut(duration: 0.14), value: isHovering)
    }
}
