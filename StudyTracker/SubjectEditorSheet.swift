import SwiftUI

/// Sheet used for both adding and renaming a subject.
struct SubjectEditorSheet: View {
    @Environment(\.dismiss) private var dismiss

    let title: String
    let actionTitle: String
    let initialName: String
    let onCommit: (String) -> String?

    @State private var name: String
    @State private var errorMessage: String?
    @FocusState private var isFocused: Bool

    init(
        title: String,
        actionTitle: String,
        initialName: String = "",
        onCommit: @escaping (String) -> String?
    ) {
        self.title = title
        self.actionTitle = actionTitle
        self.initialName = initialName
        self.onCommit = onCommit
        _name = State(initialValue: initialName)
    }

    private var trimmedName: String {
        name.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            VStack(alignment: .leading, spacing: 4) {
                Text(title)
                    .font(.system(size: 20, weight: .bold, design: .rounded))
                    .foregroundStyle(Theme.textPrimary)
                    .accessibilityAddTraits(.isHeader)
                Text("Choose a clear name, like “UPSC Class” or “Python Learning”.")
                    .font(.caption)
                    .foregroundStyle(Theme.textSecondary)
            }

            TextField(
                "Subject name",
                text: $name,
                prompt: Text("Subject name").foregroundStyle(Theme.textTertiary)
            )
                .textFieldStyle(.plain)
                .font(.system(size: 13, weight: .medium))
                .foregroundStyle(Theme.textPrimary)
                .padding(.horizontal, 12)
                .padding(.vertical, 10)
                .clayInset(cornerRadius: 13, fill: Theme.clayInset)
                .overlay(
                    RoundedRectangle(cornerRadius: 13, style: .continuous)
                        .strokeBorder(isFocused ? Theme.accent : Color.clear, lineWidth: 2)
                )
                .focused($isFocused)
                .focusEffectDisabled()
                .onSubmit(submit)
                .onChange(of: name) { _, _ in
                    errorMessage = nil
                }
                .help("Enter a name for the subject")
                .accessibilityLabel("Subject name")
                .accessibilityHint("Enter a name for the subject")
                .accessibilityIdentifier("subject-name-field")

            if let errorMessage {
                Label(errorMessage, systemImage: "exclamationmark.circle.fill")
                    .font(.caption)
                    .foregroundStyle(Theme.warning)
                    .accessibilityLabel("Error: \(errorMessage)")
                    .accessibilityIdentifier("subject-name-error")
            }

            HStack(spacing: 10) {
                Spacer()
                Button("Cancel") {
                    dismiss()
                }
                .buttonStyle(ClayPressStyle(focusShape: .capsule))
                .focusEffectDisabled()
                .font(.system(size: 12.5, weight: .semibold))
                .foregroundStyle(Theme.textSecondary)
                .padding(.horizontal, 13)
                .padding(.vertical, 7)
                .clayPill(fill: Theme.clayButton, raised: true, shadowScale: 0.35)
                .keyboardShortcut(.cancelAction)
                .help("Close without saving")
                .accessibilityHint("Closes without saving")
                .accessibilityIdentifier("subject-cancel-button")

                Button(actionTitle) {
                    submit()
                }
                .buttonStyle(ClayPressStyle(focusShape: .capsule))
                .focusEffectDisabled()
                .font(.system(size: 12.5, weight: .semibold))
                .foregroundStyle(.black)
                .padding(.horizontal, 15)
                .padding(.vertical, 7)
                .clayPill(
                    fill: trimmedName.isEmpty ? Theme.disabledAccent : Theme.accent,
                    raised: !trimmedName.isEmpty,
                    shadowScale: trimmedName.isEmpty ? 0.2 : 0.4
                )
                .keyboardShortcut(.defaultAction)
                .disabled(trimmedName.isEmpty)
                .help(trimmedName.isEmpty ? "Enter a subject name first" : actionTitle)
                .accessibilityHint(trimmedName.isEmpty ? "Enter a subject name first" : "Saves the subject name")
                .accessibilityIdentifier("subject-save-button")
            }
        }
        .padding(24)
        .frame(width: 400)
        .background(Theme.clayDeep)
        .preferredColorScheme(.dark)
        .onAppear {
            isFocused = true
        }
    }

    private func submit() {
        guard !trimmedName.isEmpty else { return }
        if let error = onCommit(name) {
            errorMessage = error
            StudyAccessibilityAnnouncement.announce("Subject name error. \(error)")
        } else {
            dismiss()
        }
    }
}
