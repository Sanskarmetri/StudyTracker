import SwiftUI

struct SidebarView: View {
    @EnvironmentObject private var model: StudyViewModel

    var body: some View {
        VStack(spacing: 0) {
            HStack {
                Text("Subjects")
                    .font(.system(size: 11, weight: .bold))
                    .tracking(0.9)
                    .foregroundStyle(.secondary)
                Spacer()
                Button {
                    model.isAddingSubject = true
                } label: {
                    Image(systemName: "plus")
                        .font(.system(size: 11, weight: .bold))
                        .frame(width: 26, height: 26)
                        .contentShape(Circle())
                }
                .buttonStyle(.plain)
                .foregroundStyle(Theme.accent)
                .background(Theme.accent.opacity(0.14), in: Circle())
                .help("Add subject (⌘N)")
                .accessibilityLabel("Add subject")
            }
            .padding(.horizontal, 16)
            .padding(.top, 18)
            .padding(.bottom, 10)

            if model.document.subjects.isEmpty {
                VStack(spacing: 10) {
                    Image(systemName: "book.closed.fill")
                        .font(.system(size: 26))
                        .foregroundStyle(Theme.accent.opacity(0.75))
                    Text("No subjects yet")
                        .font(.system(size: 13, weight: .semibold))
                    Text("Add your first subject to start a streak.")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .multilineTextAlignment(.center)
                    Button("Add Subject") {
                        model.isAddingSubject = true
                    }
                    .buttonStyle(.borderedProminent)
                    .tint(Theme.accent)
                    .controlSize(.small)
                }
                .padding(.horizontal, 18)
                .padding(.top, 26)
                Spacer()
            } else {
                ScrollView {
                    VStack(spacing: 6) {
                        ForEach(model.document.subjects) { subject in
                            SubjectRowView(
                                subject: subject,
                                isSelected: model.document.effectiveSelectedSubjectID == subject.id,
                                currentStreak: StreakEngine.currentStreak(marks: subject.marks)
                            )
                            .contentShape(Rectangle())
                            .onTapGesture {
                                model.selectSubject(subject.id)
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
                    .padding(.bottom, 16)
                }
            }

            if !model.document.subjects.isEmpty {
                Divider().opacity(0.5)
                HStack(spacing: 7) {
                    Image(systemName: "hand.draw")
                        .font(.system(size: 11))
                        .foregroundStyle(.secondary)
                    Text("Swipe or use ◀ ▶ to switch subjects")
                        .font(.system(size: 10.5))
                        .foregroundStyle(.secondary)
                    Spacer(minLength: 0)
                }
                .padding(.horizontal, 14)
                .padding(.vertical, 12)
            }
        }
        .frame(minWidth: 236, idealWidth: 252, maxWidth: 300)
    }
}

struct SubjectRowView: View {
    let subject: Subject
    let isSelected: Bool
    let currentStreak: Int

    @State private var isHovering = false

    private var badgeColor: Color {
        Theme.subjectColor(for: subject.name)
    }

    private var initial: String {
        String(subject.name.prefix(1)).uppercased()
    }

    var body: some View {
        HStack(spacing: 10) {
            ZStack {
                Circle()
                    .fill(isSelected ? badgeColor : badgeColor.opacity(0.2))
                Text(initial.isEmpty ? "•" : initial)
                    .font(.system(size: 13, weight: .bold, design: .rounded))
                    .foregroundStyle(isSelected ? Color.white : badgeColor)
            }
            .frame(width: 32, height: 32)

            VStack(alignment: .leading, spacing: 2) {
                Text(subject.name)
                    .font(.system(size: 13, weight: isSelected ? .semibold : .medium))
                    .lineLimit(1)
                if currentStreak > 0 {
                    Text("🔥 \(currentStreak) \(currentStreak == 1 ? "day" : "days")")
                        .font(.system(size: 10.5, weight: .medium))
                        .foregroundStyle(Color.orange.opacity(0.95))
                } else {
                    Text("No active streak")
                        .font(.system(size: 10.5, weight: .medium))
                        .foregroundStyle(Color.secondary)
                }
            }

            Spacer(minLength: 4)

            if isSelected {
                Image(systemName: "chevron.right")
                    .font(.system(size: 10, weight: .bold))
                    .foregroundStyle(Theme.accent)
            }
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 8)
        .background(rowBackground, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 12, style: .continuous)
                .strokeBorder(isSelected ? Theme.accent.opacity(0.35) : Color.clear, lineWidth: 1)
        )
        .onHover { hovering in
            isHovering = hovering
        }
    }

    private var rowBackground: Color {
        if isSelected {
            return Theme.accent.opacity(0.14)
        }
        if isHovering {
            return Color.primary.opacity(0.05)
        }
        return Color.clear
    }
}
