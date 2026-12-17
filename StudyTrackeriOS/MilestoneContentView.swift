import SwiftUI
import WidgetKit

struct MilestoneContentView: View {
    @Environment(\.scenePhase) private var scenePhase
    @State private var draft = IOSAppGroupTestValue.current
    @State private var saved = IOSAppGroupTestValue.current
    @State private var feedback: String?
    @FocusState private var isEditing: Bool

    var body: some View {
        ZStack {
            IOSTheme.background.ignoresSafeArea()
            IOSTheme.backgroundGradient.ignoresSafeArea()

            ScrollView {
                VStack(alignment: .leading, spacing: 22) {
                    header
                    editorCard
                    savedCard
                    footer
                }
                .padding(.horizontal, 20)
                .padding(.vertical, 28)
            }
            .scrollDismissesKeyboard(.interactively)
        }
        .preferredColorScheme(.dark)
        .onAppear(perform: reloadFromAppGroup)
        .onChange(of: scenePhase) { _, newPhase in
            if newPhase == .active {
                reloadFromAppGroup()
            }
        }
    }

    private var header: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("STUDYTRACKER")
                .font(.caption.weight(.bold))
                .tracking(2.2)
                .foregroundStyle(IOSTheme.accent)
            Text("Milestone 1")
                .font(.largeTitle.weight(.bold))
                .foregroundStyle(IOSTheme.textPrimary)
            Text("Prove the app and widget share one value through the iOS App Group.")
                .font(.subheadline)
                .foregroundStyle(IOSTheme.textSecondary)
                .fixedSize(horizontal: false, vertical: true)
        }
    }

    private var editorCard: some View {
        VStack(alignment: .leading, spacing: 14) {
            Text("SHARED TEST VALUE")
                .font(.caption2.weight(.bold))
                .tracking(1.5)
                .foregroundStyle(IOSTheme.textTertiary)

            TextField("Type a test value", text: $draft)
                .font(.body.weight(.semibold))
                .foregroundStyle(IOSTheme.textPrimary)
                .textInputAutocapitalization(.never)
                .autocorrectionDisabled()
                .submitLabel(.done)
                .focused($isEditing)
                .onSubmit(saveValue)
                .padding(.horizontal, 16)
                .padding(.vertical, 14)
                .background(
                    RoundedRectangle(cornerRadius: 16, style: .continuous)
                        .fill(IOSTheme.inset)
                        .overlay {
                            RoundedRectangle(cornerRadius: 16, style: .continuous)
                                .strokeBorder(IOSTheme.border, lineWidth: 1)
                        }
                )

            Button(action: saveValue) {
                Text("Save to App Group")
                    .font(.body.weight(.bold))
                    .foregroundStyle(.black)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 14)
                    .background(
                        RoundedRectangle(cornerRadius: 16, style: .continuous)
                            .fill(IOSTheme.accent)
                    )
            }
            .buttonStyle(.plain)

            if let feedback {
                Text(feedback)
                    .font(.footnote)
                    .foregroundStyle(IOSTheme.textSecondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .padding(20)
        .iosClayCard()
    }

    private var savedCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("SAVED IN APP GROUP")
                .font(.caption2.weight(.bold))
                .tracking(1.5)
                .foregroundStyle(IOSTheme.textTertiary)
            Text(saved)
                .font(.title3.weight(.bold))
                .foregroundStyle(IOSTheme.textPrimary)
                .minimumScaleFactor(0.7)
                .lineLimit(4)
            Text("Group: \(StudyStore.appGroupIdentifier)")
                .font(.caption2.monospaced())
                .foregroundStyle(IOSTheme.textTertiary)
                .textSelection(.enabled)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(20)
        .iosClayCard()
    }

    private var footer: some View {
        VStack(alignment: .leading, spacing: 10) {
            Label("Open the StudyTracker widget on the Home Screen and confirm it shows the same value.", systemImage: "square.grid.2x2")
                .font(.footnote)
                .foregroundStyle(IOSTheme.textSecondary)
                .fixedSize(horizontal: false, vertical: true)
            Text("Reinstalling over this app should keep this value. The app only writes when you tap Save.")
                .font(.caption)
                .foregroundStyle(IOSTheme.textTertiary)
                .fixedSize(horizontal: false, vertical: true)
        }
    }

    private func saveValue() {
        let trimmed = draft.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else {
            feedback = "Enter a non-empty test value first."
            return
        }
        IOSAppGroupTestValue.save(trimmed)
        draft = trimmed
        saved = trimmed
        isEditing = false
        feedback = "Saved. The widget timeline was asked to reload."
        WidgetCenter.shared.reloadAllTimelines()
    }

    private func reloadFromAppGroup() {
        let current = IOSAppGroupTestValue.current
        saved = current
        draft = current
    }
}
