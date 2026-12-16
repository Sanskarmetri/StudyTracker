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
                Text("Choose a clear name, like “UPSC Class” or “Python Learning”.")
                    .font(.caption)
                    .foregroundStyle(Theme.textSecondary)
            }

            TextField("Subject name", text: $name)
                .textFieldStyle(.plain)
                .font(.system(size: 13, weight: .medium))
                .foregroundStyle(Theme.textPrimary)
                .padding(.horizontal, 12)
                .padding(.vertical, 10)
                .clayInset(cornerRadius: 13, fill: Theme.clayInset)
                .overlay(
                    RoundedRectangle(cornerRadius: 13, style: .continuous)
                        .strokeBorder(isFocused ? Theme.accent.opacity(0.78) : Color.clear, lineWidth: 1.3)
                )
                .focused($isFocused)
                .onSubmit(submit)
                .onChange(of: name) { _, _ in
                    errorMessage = nil
                }

            if let errorMessage {
                Label(errorMessage, systemImage: "exclamationmark.circle.fill")
                    .font(.caption)
                    .foregroundStyle(Theme.warning)
            }

            HStack(spacing: 10) {
                Spacer()
                Button("Cancel") {
                    dismiss()
                }
                .buttonStyle(ClayPressStyle())
                .font(.system(size: 12.5, weight: .semibold))
                .foregroundStyle(Theme.textSecondary)
                .padding(.horizontal, 13)
                .padding(.vertical, 7)
                .clayPill(fill: Theme.clayButton, raised: true, shadowScale: 0.35)
                .keyboardShortcut(.cancelAction)

                Button(actionTitle) {
                    submit()
                }
                .buttonStyle(ClayPressStyle())
                .font(.system(size: 12.5, weight: .semibold))
                .foregroundStyle(.black)
                .padding(.horizontal, 15)
                .padding(.vertical, 7)
                .clayPill(
                    fill: Theme.accent.opacity(trimmedName.isEmpty ? 0.35 : 1),
                    raised: true,
                    shadowScale: 0.4
                )
                .keyboardShortcut(.defaultAction)
                .disabled(trimmedName.isEmpty)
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
        } else {
            dismiss()
        }
    }
}
