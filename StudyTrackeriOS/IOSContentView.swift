import SwiftUI

private struct CalendarGridCell: Identifiable {
    let id: String
    let day: DayCell?
}

private struct MarkSheetTarget: Identifiable {
    let subjectID: UUID
    let subjectName: String
    let day: DayCell
    var id: String { "\(subjectID.uuidString)-\(day.id)" }
}

private enum SubjectEditorMode: Identifiable {
    case add
    case rename(Subject)

    var id: String {
        switch self {
        case .add:
            return "add"
        case .rename(let subject):
            return "rename-\(subject.id.uuidString)"
        }
    }
}

struct IOSContentView: View {
    @EnvironmentObject private var model: IOSStudyViewModel
    @Environment(\.scenePhase) private var scenePhase

    @State private var todayTick = Date()
    @State private var selectedDayID: String?
    @State private var markTarget: MarkSheetTarget?
    @State private var editorMode: SubjectEditorMode?
    @State private var deleteTarget: Subject?

    // MARK: - Derived state

    private var grid: MonthGrid {
        StudyCalendar.monthGrid(for: model.displayedMonth, now: todayTick)
    }

    private var gridCells: [CalendarGridCell] {
        let month = grid
        var cells: [CalendarGridCell] = []
        if month.leadingBlankCount > 0 {
            cells.append(contentsOf: (0..<month.leadingBlankCount).map {
                CalendarGridCell(id: "blank-\($0)", day: nil)
            })
        }
        cells.append(contentsOf: month.days.map {
            CalendarGridCell(id: $0.id, day: $0)
        })
        return cells
    }

    private var isViewingCurrentMonth: Bool {
        StudyCalendar.isSameMonth(model.displayedMonth, todayTick)
    }

    private var subject: Subject? {
        model.document.effectiveSelectedSubject
    }

    private var canSwitchSubjects: Bool {
        model.document.subjects.count > 1
    }

    private var selectedDay: DayCell? {
        guard let selectedDayID else { return nil }
        return grid.days.first { $0.id == selectedDayID }
    }

    private var selectedDayMark: DayMark? {
        guard let selectedDay, let subject else { return nil }
        return subject.mark(on: selectedDay.id)
    }

    private var errorBinding: Binding<Bool> {
        Binding(
            get: { model.errorMessage != nil },
            set: { isPresented in
                if !isPresented { model.dismissError() }
            }
        )
    }

    private var deleteDialogBinding: Binding<Bool> {
        Binding(
            get: { deleteTarget != nil },
            set: { isPresented in
                if !isPresented { deleteTarget = nil }
            }
        )
    }

    // MARK: - Body

    var body: some View {
        ZStack {
            IOSTheme.background.ignoresSafeArea()
            IOSTheme.backgroundGradient.ignoresSafeArea()
            RadialGradient(
                colors: [Color(hex: 0x151519).opacity(0.85), Color.clear],
                center: .bottomTrailing,
                startRadius: 30,
                endRadius: 500
            )
            .ignoresSafeArea()

            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    topBar

                    if let subject {
                        subjectHeader(subject)
                        streakRow(subject)
                        calendarCard(subject)
                        selectedDayCard
                        footerHint
                    } else {
                        emptyState
                    }
                }
                .padding(.horizontal, 16)
                .padding(.top, 16)
                .padding(.bottom, 36)
            }
            .scrollIndicators(.hidden)
            .scrollDismissesKeyboard(.interactively)
        }
        .preferredColorScheme(.dark)
        .simultaneousGesture(subjectSwipeGesture)
        .onAppear {
            ensureSelection()
        }
        .onChange(of: scenePhase) { _, phase in
            if phase == .active {
                todayTick = Date()
                model.reloadFromDisk()
                ensureSelection()
            }
        }
        .onChange(of: model.displayedMonth) { _, _ in
            ensureSelection()
        }
        .onChange(of: model.document.effectiveSelectedSubjectID) { _, _ in
            ensureSelection()
        }
        .onReceive(NotificationCenter.default.publisher(for: .NSCalendarDayChanged)) { _ in
            todayTick = Date()
            ensureSelection()
        }
        .sheet(item: $markTarget) { target in
            IOSMarkSheet(
                subjectName: target.subjectName,
                date: target.day.date,
                currentMark: model.document.subject(withID: target.subjectID)?.mark(on: target.day.id)
            ) { newMark in
                selectedDayID = target.day.id
                if let error = model.setMark(subjectID: target.subjectID, day: target.day.date, mark: newMark),
                   model.errorMessage == nil {
                    model.errorMessage = error
                }
            }
        }
        .sheet(item: $editorMode) { mode in
            switch mode {
            case .add:
                IOSSubjectEditorSheet(title: "Add Subject", actionTitle: "Add") { name in
                    model.addSubject(named: name)
                }
            case .rename(let subject):
                IOSSubjectEditorSheet(
                    title: "Rename Subject",
                    actionTitle: "Save",
                    initialName: subject.name
                ) { name in
                    model.renameSubject(id: subject.id, to: name)
                }
            }
        }
        .confirmationDialog(
            "Delete “\(deleteTarget?.name ?? "Subject")”?",
            isPresented: deleteDialogBinding,
            presenting: deleteTarget
        ) { subject in
            Button("Delete Subject", role: .destructive) {
                _ = model.deleteSubject(id: subject.id)
                deleteTarget = nil
                ensureSelection()
            }
            Button("Cancel", role: .cancel) {
                deleteTarget = nil
            }
        } message: { subject in
            Text("This permanently removes “\(subject.name)” and all of its marks. This can’t be undone.")
        }
        .alert("StudyTracker Error", isPresented: errorBinding) {
            Button("OK") {
                model.dismissError()
            }
        } message: {
            Text(model.errorMessage ?? "")
        }
    }

    // MARK: - Top bar

    private var topBar: some View {
        HStack(alignment: .center) {
            VStack(alignment: .leading, spacing: 2) {
                Text("STUDYTRACKER")
                    .font(.caption.weight(.bold))
                    .tracking(2.2)
                    .foregroundStyle(IOSTheme.accent)
                Text("Daily activity")
                    .font(.caption2.weight(.medium))
                    .foregroundStyle(IOSTheme.textTertiary)
            }

            Spacer(minLength: 8)

            Button {
                editorMode = .add
            } label: {
                HStack(spacing: 5) {
                    Image(systemName: "plus")
                        .font(.system(size: 11, weight: .bold))
                        .foregroundStyle(IOSTheme.accent)
                    Text("Add")
                        .font(.system(size: 12, weight: .bold))
                        .foregroundStyle(IOSTheme.textPrimary)
                }
                .padding(.horizontal, 12)
                .padding(.vertical, 8)
                .iosClayPill(fill: IOSTheme.clayRaised, raised: true, shadowScale: 0.28)
                .contentShape(Capsule())
            }
            .buttonStyle(IOSPressStyle())
            .accessibilityLabel("Add subject")
        }
    }

    // MARK: - Subject header

    private func subjectHeader(_ subject: Subject) -> some View {
        let index = model.document.index(of: subject.id) ?? 0
        let total = model.document.subjects.count

        return HStack(alignment: .center, spacing: 8) {
            subjectSwitchButton(systemName: "chevron.left", label: "Previous subject") {
                model.cycleSubject(step: -1)
            }
            .disabled(!canSwitchSubjects)
            .opacity(canSwitchSubjects ? 1 : 0.32)

            VStack(alignment: .leading, spacing: 3) {
                Text(subject.name)
                    .font(.system(size: 26, weight: .bold, design: .rounded))
                    .foregroundStyle(IOSTheme.textPrimary)
                    .lineLimit(2)
                    .minimumScaleFactor(0.68)
                    .fixedSize(horizontal: false, vertical: true)
                Text(total > 1 ? "\(index + 1) of \(total) subjects" : "Daily activity")
                    .font(.system(size: 11, weight: .medium))
                    .foregroundStyle(IOSTheme.textSecondary)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .layoutPriority(1)

            subjectSwitchButton(systemName: "chevron.right", label: "Next subject") {
                model.cycleSubject(step: 1)
            }
            .disabled(!canSwitchSubjects)
            .opacity(canSwitchSubjects ? 1 : 0.32)

            subjectOptionsMenu(subject)
        }
    }

    private func subjectSwitchButton(systemName: String, label: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(systemName: systemName)
                .font(.system(size: 12, weight: .bold))
                .foregroundStyle(IOSTheme.textPrimary)
                .frame(width: 36, height: 36)
                .iosClayCircle(fill: IOSTheme.clayButton, raised: true, shadowScale: 0.32)
                .contentShape(Circle())
        }
        .buttonStyle(IOSPressStyle(scale: 0.9))
        .accessibilityLabel(label)
    }

    private func subjectOptionsMenu(_ subject: Subject) -> some View {
        Menu {
            Button {
                editorMode = .rename(subject)
            } label: {
                Label("Rename Subject", systemImage: "pencil")
            }
            Button(role: .destructive) {
                deleteTarget = subject
            } label: {
                Label("Delete Subject", systemImage: "trash")
            }
        } label: {
            Image(systemName: "ellipsis")
                .font(.system(size: 13, weight: .bold))
                .foregroundStyle(IOSTheme.textPrimary)
                .frame(width: 36, height: 36)
                .iosClayCircle(fill: IOSTheme.clayButton, raised: true, shadowScale: 0.32)
                .contentShape(Circle())
        }
        .accessibilityLabel("Subject options")
    }

    private func streakRow(_ subject: Subject) -> some View {
        HStack(spacing: 8) {
            streakPill(
                title: "Current",
                value: StreakEngine.currentStreak(marks: subject.marks, asOf: todayTick),
                icon: "flame.fill",
                tint: IOSTheme.incomplete
            )
            streakPill(
                title: "Best",
                value: StreakEngine.bestStreak(marks: subject.marks, asOf: todayTick),
                icon: "trophy.fill",
                tint: IOSTheme.accent
            )
            Spacer(minLength: 0)
        }
    }

    private func streakPill(title: String, value: Int, icon: String, tint: Color) -> some View {
        HStack(spacing: 6) {
            Image(systemName: icon)
                .font(.system(size: 11, weight: .semibold))
                .foregroundStyle(tint)
            Text("\(value)")
                .font(.system(size: 15, weight: .bold, design: .rounded))
                .foregroundStyle(IOSTheme.textPrimary)
                .contentTransition(.numericText())
            Text(title)
                .font(.system(size: 10.5, weight: .medium))
                .foregroundStyle(IOSTheme.textSecondary)
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 8)
        .iosClayPill(fill: IOSTheme.clayRaised, raised: true, shadowScale: 0.3)
        .accessibilityElement(children: .combine)
        .accessibilityLabel("\(title) streak: \(value) \(value == 1 ? "day" : "days")")
    }

    // MARK: - Calendar

    private func calendarCard(_ subject: Subject) -> some View {
        let columns = Array(repeating: GridItem(.flexible(), spacing: 4), count: 7)
        let diameter: CGFloat = 36

        return VStack(alignment: .leading, spacing: 12) {
            monthBar

            LazyVGrid(columns: columns, spacing: 5) {
                ForEach(Array(grid.weekdaySymbols.enumerated()), id: \.offset) { _, symbol in
                    Text(symbol)
                        .font(.system(size: 10.5, weight: .bold))
                        .foregroundStyle(IOSTheme.textTertiary)
                        .frame(maxWidth: .infinity)
                }
            }

            LazyVGrid(columns: columns, spacing: 5) {
                ForEach(gridCells) { cell in
                    if let day = cell.day {
                        IOSDayCellView(
                            day: day,
                            mark: subject.mark(on: day.id),
                            isSelected: selectedDayID == day.id,
                            diameter: diameter,
                            onTap: {
                                handleDayTap(day, subject: subject)
                            }
                        )
                    } else {
                        Color.clear
                            .frame(height: diameter + 12)
                            .accessibilityHidden(true)
                    }
                }
            }

            legend
        }
        .padding(14)
        .iosClayCard(cornerRadius: 26, fill: IOSTheme.clayCard, raised: true, shadowScale: 0.9)
        .animation(.easeInOut(duration: 0.16), value: subject.id)
    }

    private var monthBar: some View {
        HStack(spacing: 8) {
            Text(grid.title)
                .font(.system(size: 17, weight: .bold, design: .rounded))
                .foregroundStyle(IOSTheme.textPrimary)
                .lineLimit(1)
                .minimumScaleFactor(0.72)

            Spacer(minLength: 4)

            if !isViewingCurrentMonth {
                Button("Today") {
                    model.goToCurrentMonth()
                }
                .font(.system(size: 11, weight: .semibold))
                .foregroundStyle(IOSTheme.textPrimary)
                .padding(.horizontal, 10)
                .padding(.vertical, 6)
                .iosClayPill(fill: IOSTheme.clayButton, raised: true, shadowScale: 0.24)
                .buttonStyle(IOSPressStyle())
                .accessibilityLabel("Jump to current month")
            }

            HStack(spacing: 0) {
                monthNavButton(systemName: "chevron.left", label: "Previous month") {
                    model.goToPreviousMonth()
                }
                monthNavButton(systemName: "chevron.right", label: "Next month") {
                    model.goToNextMonth()
                }
            }
            .padding(.horizontal, 3)
            .padding(.vertical, 3)
            .iosClayPill(fill: IOSTheme.clayDeep, raised: true, shadowScale: 0.24)
        }
    }

    private func monthNavButton(systemName: String, label: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(systemName: systemName)
                .font(.system(size: 10, weight: .bold))
                .foregroundStyle(IOSTheme.textPrimary)
                .frame(width: 30, height: 30)
                .contentShape(Rectangle())
        }
        .buttonStyle(IOSPressStyle(scale: 0.86))
        .accessibilityLabel(label)
    }

    private var legend: some View {
        HStack(spacing: 10) {
            ForEach(DayMark.allCases) { mark in
                HStack(spacing: 4) {
                    Text(mark.glyph)
                        .font(.system(size: 11))
                    Text(mark.title)
                        .font(.system(size: 10, weight: .medium))
                        .foregroundStyle(IOSTheme.textSecondary)
                        .lineLimit(1)
                        .minimumScaleFactor(0.72)
                }
            }
            Spacer(minLength: 0)
        }
    }

    // MARK: - Marking

    private func handleDayTap(_ day: DayCell, subject: Subject) {
        guard !day.isFuture else { return }
        selectedDayID = day.id
        markTarget = MarkSheetTarget(subjectID: subject.id, subjectName: subject.name, day: day)
    }

    // MARK: - Selected day

    private var selectedDayCard: some View {
        HStack(spacing: 12) {
            VStack(alignment: .leading, spacing: 3) {
                Text("SELECTED DAY")
                    .font(.system(size: 9.5, weight: .bold))
                    .tracking(0.8)
                    .foregroundStyle(IOSTheme.textTertiary)
                if let selectedDay {
                    Text(StudyCalendar.dayTitle(for: selectedDay.date))
                        .font(.system(size: 15, weight: .semibold, design: .rounded))
                        .foregroundStyle(IOSTheme.textPrimary)
                } else {
                    Text("Choose a date")
                        .font(.system(size: 15, weight: .semibold, design: .rounded))
                        .foregroundStyle(IOSTheme.textSecondary)
                }
            }

            Spacer(minLength: 8)

            if selectedDay != nil {
                HStack(spacing: 6) {
                    if let selectedDayMark {
                        Text(selectedDayMark.glyph)
                            .font(.system(size: 14))
                    } else {
                        Circle()
                            .fill(IOSTheme.textTertiary)
                            .frame(width: 6, height: 6)
                    }
                    Text(selectedDayMark?.title ?? "Unmarked")
                        .font(.system(size: 12, weight: .semibold))
                        .foregroundStyle(IOSTheme.textPrimary)
                }
                .padding(.horizontal, 12)
                .padding(.vertical, 8)
                .iosClayPill(
                    fill: selectedDayMark != nil ? IOSTheme.clayRaised : IOSTheme.clayDeep,
                    raised: true,
                    shadowScale: 0.25
                )
            }
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 13)
        .iosClayCard(cornerRadius: 20, fill: IOSTheme.clayCard, raised: true, shadowScale: 0.55)
    }

    private var footerHint: some View {
        HStack(alignment: .top, spacing: 7) {
            Image(systemName: "hand.tap")
                .font(.system(size: 11, weight: .medium))
                .foregroundStyle(IOSTheme.textTertiary)
                .padding(.top, 1)
            Text("Tap a date to choose 🏔️ 👀 😴 or Clear. Swipe left or right to switch subjects.")
                .font(.system(size: 11.5, weight: .medium))
                .foregroundStyle(IOSTheme.textTertiary)
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(.horizontal, 4)
    }

    // MARK: - Empty state

    private var emptyState: some View {
        VStack(spacing: 14) {
            Image(systemName: "calendar.badge.plus")
                .font(.system(size: 24, weight: .semibold))
                .foregroundStyle(IOSTheme.textPrimary.opacity(0.9))
                .frame(width: 56, height: 56)
                .iosClayCircle(fill: IOSTheme.clayRaised, raised: true, shadowScale: 0.4)
            Text("No subjects yet")
                .font(.system(size: 20, weight: .bold, design: .rounded))
                .foregroundStyle(IOSTheme.textPrimary)
            Text("Add a subject to start tracking study days and building a streak.")
                .font(.subheadline)
                .foregroundStyle(IOSTheme.textSecondary)
                .multilineTextAlignment(.center)
                .fixedSize(horizontal: false, vertical: true)
            Button {
                editorMode = .add
            } label: {
                Text("Add Subject")
                    .font(.system(size: 15, weight: .bold))
                    .foregroundStyle(.black)
                    .padding(.horizontal, 22)
                    .padding(.vertical, 12)
                    .iosClayPill(fill: IOSTheme.accent, raised: true, shadowScale: 0.32)
                    .contentShape(Capsule())
            }
            .buttonStyle(IOSPressStyle())
        }
        .frame(maxWidth: .infinity)
        .padding(.horizontal, 22)
        .padding(.vertical, 28)
        .iosClayCard(cornerRadius: 26, fill: IOSTheme.clayCard, raised: true, shadowScale: 0.9)
    }

    // MARK: - Selection / swipe

    private func ensureSelection() {
        let month = grid
        if let selectedDayID,
           month.days.contains(where: { $0.id == selectedDayID && !$0.isFuture }) {
            return
        }
        if let today = month.days.first(where: \.isToday) {
            selectedDayID = today.id
        } else {
            selectedDayID = month.days.first(where: { !$0.isFuture })?.id
        }
    }

    private var subjectSwipeGesture: some Gesture {
        DragGesture(minimumDistance: 40)
            .onEnded { value in
                let dx = value.translation.width
                let dy = value.translation.height
                guard abs(dx) > 70, abs(dx) > abs(dy) * 1.4 else { return }
                guard canSwitchSubjects, markTarget == nil, editorMode == nil else { return }
                model.cycleSubject(step: dx < 0 ? 1 : -1)
            }
    }
}
