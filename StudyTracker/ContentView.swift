import SwiftUI
import AppKit

struct ContentView: View {
    @EnvironmentObject private var model: StudyViewModel
    @Environment(\.scenePhase) private var scenePhase

    var body: some View {
        NavigationSplitView {
            SidebarView()
                .navigationSplitViewColumnWidth(min: 204, ideal: 248, max: 322)
        } detail: {
            detailContent
        }
        .navigationSplitViewStyle(.balanced)
        .frame(minWidth: 780, minHeight: 580)
        .preferredColorScheme(.dark)
        .background(Theme.background)
        .sheet(isPresented: $model.isAddingSubject) {
            SubjectEditorSheet(title: "New Subject", actionTitle: "Add Subject") { name in
                model.addSubject(named: name)
            }
        }
        .sheet(item: $model.subjectToRename) { subject in
            SubjectEditorSheet(
                title: "Rename Subject",
                actionTitle: "Save",
                initialName: subject.name
            ) { name in
                model.renameSubject(id: subject.id, to: name)
            }
        }
        .alert(
            "Delete “\(model.subjectPendingDeletion?.name ?? "subject")”?",
            isPresented: deleteAlertBinding
        ) {
            Button("Delete", role: .destructive) {
                if let pending = model.subjectPendingDeletion {
                    _ = model.deleteSubject(id: pending.id)
                }
            }
            Button("Cancel", role: .cancel) {
                model.subjectPendingDeletion = nil
            }
        } message: {
            Text("This permanently removes the subject and its entire calendar history. This can't be undone.")
        }
        .onReceive(NotificationCenter.default.publisher(for: NSApplication.didBecomeActiveNotification)) { _ in
            model.reloadFromDisk()
        }
        .onChange(of: scenePhase) { _, phase in
            if phase == .active {
                model.reloadFromDisk()
            }
        }
    }

    @ViewBuilder
    private var detailContent: some View {
        ZStack {
            AppBackground()

            if !model.isLoaded {
                ProgressView()
                    .controlSize(.small)
                    .tint(Theme.textPrimary)
            } else if let subject = model.document.effectiveSelectedSubject {
                SubjectCalendarView(subject: subject)
            } else {
                EmptyStateView {
                    model.isAddingSubject = true
                }
            }

            errorBanner
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Theme.background)
    }

    private var deleteAlertBinding: Binding<Bool> {
        Binding(
            get: { model.subjectPendingDeletion != nil },
            set: { isPresented in
                if !isPresented {
                    model.subjectPendingDeletion = nil
                }
            }
        )
    }

    @ViewBuilder
    private var errorBanner: some View {
        if let error = model.errorMessage {
            HStack(spacing: 10) {
                Image(systemName: "exclamationmark.triangle.fill")
                    .foregroundStyle(Theme.warning)
                Text(error)
                    .font(.system(size: 12.5, weight: .medium))
                    .foregroundStyle(Theme.textPrimary)
                    .lineLimit(3)
                    .fixedSize(horizontal: false, vertical: true)
                Button("Retry") {
                    model.reloadFromDisk()
                }
                .buttonStyle(ClayPressStyle())
                .font(.system(size: 11.5, weight: .semibold))
                .foregroundStyle(.black)
                .padding(.horizontal, 11)
                .padding(.vertical, 6)
                .clayPill(fill: Theme.accent, raised: true, shadowScale: 0.35)
                Button {
                    model.dismissError()
                } label: {
                    Image(systemName: "xmark")
                        .font(.system(size: 10, weight: .bold))
                        .foregroundStyle(Theme.textSecondary)
                        .frame(width: 26, height: 26)
                        .clayCircle(fill: Theme.clayButton, raised: true, shadowScale: 0.3)
                }
                .buttonStyle(ClayPressStyle())
                .accessibilityLabel("Dismiss error")
            }
            .padding(.horizontal, 14)
            .padding(.vertical, 11)
            .clayCard(cornerRadius: 20, fill: Color(hex: 0x2A1D19), shadowScale: 0.7)
            .overlay(
                RoundedRectangle(cornerRadius: 20, style: .continuous)
                    .strokeBorder(Theme.warning.opacity(0.48), lineWidth: 1)
            )
            .padding(.top, 16)
            .padding(.horizontal, 24)
            .frame(maxWidth: 720)
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
            .transition(.move(edge: .top).combined(with: .opacity))
        }
    }
}

struct EmptyStateView: View {
    let onAdd: () -> Void

    var body: some View {
        VStack(spacing: 18) {
            ZStack {
                Circle()
                    .frame(width: 86, height: 86)
                    .clayCircle(fill: Theme.clayRaised, raised: true, shadowScale: 0.7)
                Image(systemName: "calendar.badge.plus")
                    .font(.system(size: 23, weight: .bold))
                    .foregroundStyle(.black)
                    .frame(width: 54, height: 54)
                    .clayCircle(fill: Theme.accent, raised: true, shadowScale: 0.48)
            }

            VStack(spacing: 8) {
                Text("Start your first streak")
                    .font(.system(size: 25, weight: .bold, design: .rounded))
                    .foregroundStyle(Theme.textPrimary)
                Text("Create a subject like UPSC Class, Python Learning or Project Work, then mark each study day.")
                    .font(.subheadline)
                    .foregroundStyle(Theme.textSecondary)
                    .multilineTextAlignment(.center)
                    .frame(maxWidth: 420)
            }

            Button(action: onAdd) {
                Label("Add Subject", systemImage: "plus")
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundStyle(.black)
                    .padding(.horizontal, 15)
                    .padding(.vertical, 9)
                    .clayPill(fill: Theme.accent, raised: true, shadowScale: 0.45)
            }
            .buttonStyle(ClayPressStyle())
        }
        .padding(40)
        .clayCard(cornerRadius: 30, fill: Theme.clayCard, shadowScale: 1.1)
        .padding(28)
        .frame(maxWidth: 560)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
}
