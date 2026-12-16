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
                Text("Choose a clear name, like “UPSC Class” or “Python Learning”.")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            TextField("Subject name", text: $name)
                .textFieldStyle(.roundedBorder)
                .focused($isFocused)
                .onSubmit(submit)
                .onChange(of: name) { _, _ in
                    errorMessage = nil
                }

            if let errorMessage {
                Label(errorMessage, systemImage: "exclamationmark.circle.fill")
                    .font(.caption)
                    .foregroundStyle(.red)
            }

            HStack {
                Spacer()
                Button("Cancel") {
                    dismiss()
                }
                .keyboardShortcut(.cancelAction)

                Button(actionTitle) {
                    submit()
                }
                .keyboardShortcut(.defaultAction)
                .buttonStyle(.borderedProminent)
                .tint(Theme.accent)
                .disabled(trimmedName.isEmpty)
            }
        }
        .padding(24)
        .frame(width: 400)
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
