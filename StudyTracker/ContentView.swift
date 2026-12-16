import SwiftUI
import AppKit

struct ContentView: View {
    @EnvironmentObject private var model: StudyViewModel
    @Environment(\.scenePhase) private var scenePhase

    var body: some View {
        NavigationSplitView {
            SidebarView()
        } detail: {
            detailContent
        }
        .navigationSplitViewStyle(.balanced)
        .frame(minWidth: 980, minHeight: 720)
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
            } else if let subject = model.document.effectiveSelectedSubject {
                SubjectCalendarView(subject: subject)
            } else {
                EmptyStateView {
                    model.isAddingSubject = true
                }
            }

            errorBanner
        }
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
                    .foregroundStyle(.orange)
                Text(error)
                    .font(.system(size: 12.5, weight: .medium))
                    .lineLimit(3)
                    .fixedSize(horizontal: false, vertical: true)
                Button("Retry") {
                    model.reloadFromDisk()
                }
                .buttonStyle(.bordered)
                .controlSize(.small)
                Button {
                    model.dismissError()
                } label: {
                    Image(systemName: "xmark")
                        .font(.system(size: 10, weight: .bold))
                }
                .buttonStyle(.plain)
                .accessibilityLabel("Dismiss error")
            }
            .padding(.horizontal, 14)
            .padding(.vertical, 10)
            .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 14, style: .continuous)
                    .strokeBorder(Color.orange.opacity(0.45), lineWidth: 1)
            )
            .shadow(color: Color.black.opacity(0.16), radius: 12, y: 4)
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
                    .fill(Theme.accent.opacity(0.14))
                    .frame(width: 96, height: 96)
                Image(systemName: "calendar.badge.checkmark")
                    .font(.system(size: 40, weight: .semibold))
                    .foregroundStyle(Theme.accent)
            }

            VStack(spacing: 8) {
                Text("Start your first streak")
                    .font(.system(size: 26, weight: .bold, design: .rounded))
                Text("Create a subject like UPSC Class, Python Learning or Project Work, then mark each study day.")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
                    .frame(maxWidth: 430)
            }

            Button(action: onAdd) {
                Label("Add Subject", systemImage: "plus")
                    .font(.system(size: 13, weight: .semibold))
                    .padding(.horizontal, 14)
                    .padding(.vertical, 7)
            }
            .buttonStyle(.borderedProminent)
            .tint(Theme.accent)
            .controlSize(.large)
        }
        .padding(40)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
}
