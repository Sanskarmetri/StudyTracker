import SwiftUI

/// Sheet used for both adding and renaming a subject on iPhone.
struct IOSSubjectEditorSheet: View {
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
        ZStack {
            IOSTheme.clayDeep.ignoresSafeArea()

            VStack(alignment: .leading, spacing: 18) {
                VStack(alignment: .leading, spacing: 4) {
                    Text(title)
                        .font(.system(size: 22, weight: .bold, design: .rounded))
                        .foregroundStyle(IOSTheme.textPrimary)
                    Text("Choose a clear name, like “UPSC Class” or “Python Learning”.")
                        .font(.footnote)
                        .foregroundStyle(IOSTheme.textSecondary)
                        .fixedSize(horizontal: false, vertical: true)
                }

                TextField("Subject name", text: $name)
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundStyle(IOSTheme.textPrimary)
                    .textInputAutocapitalization(.words)
                    .autocorrectionDisabled()
                    .submitLabel(.done)
                    .padding(.horizontal, 15)
                    .padding(.vertical, 14)
                    .iosClayInset(cornerRadius: 16)
                    .overlay(
                        RoundedRectangle(cornerRadius: 16, style: .continuous)
                            .strokeBorder(isFocused ? IOSTheme.accent.opacity(0.78) : Color.clear, lineWidth: 1.4)
                    )
                    .focused($isFocused)
                    .onSubmit(submit)
                    .onChange(of: name) { _, _ in
                        errorMessage = nil
                    }

                if let errorMessage {
                    Label(errorMessage, systemImage: "exclamationmark.circle.fill")
                        .font(.footnote)
                        .foregroundStyle(IOSTheme.warning)
                        .fixedSize(horizontal: false, vertical: true)
                }

                Spacer(minLength: 0)

                HStack(spacing: 10) {
                    Button("Cancel") {
                        dismiss()
                    }
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundStyle(IOSTheme.textSecondary)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 13)
                    .iosClayPill(fill: IOSTheme.clayButton, raised: true, shadowScale: 0.32)
                    .buttonStyle(IOSPressStyle())

                    Button(actionTitle) {
                        submit()
                    }
                    .font(.system(size: 15, weight: .bold))
                    .foregroundStyle(.black)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 13)
                    .iosClayPill(
                        fill: IOSTheme.accent.opacity(trimmedName.isEmpty ? 0.35 : 1),
                        raised: true,
                        shadowScale: 0.36
                    )
                    .buttonStyle(IOSPressStyle())
                    .disabled(trimmedName.isEmpty)
                }
            }
            .padding(22)
        }
        .preferredColorScheme(.dark)
        .presentationDetents([.height(320)])
        .presentationDragIndicator(.visible)
        .presentationCornerRadius(28)
        .presentationBackground(IOSTheme.clayDeep)
        .onAppear {
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.35) {
                isFocused = true
            }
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
