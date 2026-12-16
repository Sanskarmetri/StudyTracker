import SwiftUI

private struct CalendarGridCell: Identifiable {
    let id: String
    let day: DayCell?
}

struct SubjectCalendarView: View {
    @EnvironmentObject private var model: StudyViewModel
    let subject: Subject

    @State private var popoverDayID: String?
    @State private var popoverIsSticky = false
    @State private var hoverCloseTask: Task<Void, Never>?
    @State private var selectedDayID: String?
    @State private var todayTick = Date()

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

    private var currentStreak: Int {
        StreakEngine.currentStreak(marks: subject.marks, asOf: todayTick)
    }

    private var bestStreak: Int {
        StreakEngine.bestStreak(marks: subject.marks, asOf: todayTick)
    }

    private var isViewingCurrentMonth: Bool {
        StudyCalendar.isSameMonth(model.displayedMonth, todayTick)
    }

    private var canSwitchSubjects: Bool {
        model.document.subjects.count > 1
    }

    private var selectedDay: DayCell? {
        guard let selectedDayID else { return nil }
        return grid.days.first { $0.id == selectedDayID }
    }

    private var selectedDayMark: DayMark? {
        guard let selectedDay else { return nil }
        return subject.mark(on: selectedDay.id)
    }

    // MARK: - Body

    var body: some View {
        GeometryReader { proxy in
            let mode = Theme.layoutMode(for: proxy.size.width)
            let innerWidth = calendarInnerWidth(for: proxy.size.width, mode: mode)

            ScrollView {
                VStack(alignment: .leading, spacing: mode.isCompact ? 14 : 20) {
                    header(mode: mode)
                    calendarCard(mode: mode, innerWidth: innerWidth)
                    selectedDayCard
                    footerHint
                }
                .padding(.horizontal, horizontalPadding(for: mode))
                .padding(.top, mode.isCompact ? 18 : 24)
                .padding(.bottom, 34)
                .frame(maxWidth: 1120, alignment: .leading)
                .frame(maxWidth: .infinity, alignment: .center)
            }
            .scrollIndicators(.hidden)
            .onAppear { ensureSelection() }
            .onChange(of: model.displayedMonth) { _, _ in
                closePopover()
                ensureSelection()
            }
            .onChange(of: subject.id) { _, _ in
                closePopover()
                ensureSelection()
            }
            .onReceive(NotificationCenter.default.publisher(for: .NSCalendarDayChanged)) { _ in
                todayTick = Date()
                ensureSelection()
            }
            .onDisappear {
                hoverCloseTask?.cancel()
            }
        }
        .simultaneousGesture(subjectSwipeGesture)
    }

    private func horizontalPadding(for mode: StudyLayoutMode) -> CGFloat {
        switch mode {
        case .compact: return 16
        case .standard: return 24
        case .wide: return 32
        }
    }

    private func cardPadding(for mode: StudyLayoutMode) -> CGFloat {
        mode.isCompact ? 15 : 21
    }

    private func calendarInnerWidth(for viewWidth: CGFloat, mode: StudyLayoutMode) -> CGFloat {
        let outer = horizontalPadding(for: mode) * 2
        let available = max(280, min(viewWidth - outer, 1120))
        return max(240, available - cardPadding(for: mode) * 2)
    }

    // MARK: - Header

    @ViewBuilder
    private func header(mode: StudyLayoutMode) -> some View {
        if mode.isCompact {
            VStack(alignment: .leading, spacing: 12) {
                titleRow(mode: mode)
                streakRow
            }
        } else {
            HStack(alignment: .center, spacing: 14) {
                titleRow(mode: mode)
                Spacer(minLength: 8)
                streakRow
            }
        }
    }

    private func titleRow(mode: StudyLayoutMode) -> some View {
        HStack(spacing: 9) {
            subjectSwitchButton(systemName: "chevron.left", label: "Previous subject") {
                model.cycleSubject(step: -1)
            }
            .disabled(!canSwitchSubjects)
            .opacity(canSwitchSubjects ? 1 : 0.32)

            VStack(alignment: .leading, spacing: 3) {
                Text(subject.name)
                    .font(.system(size: mode == .wide ? 34 : (mode.isCompact ? 25 : 30), weight: .bold, design: .rounded))
                    .foregroundStyle(Theme.textPrimary)
                    .lineLimit(1)
                    .minimumScaleFactor(0.62)
                Text("Daily activity")
                    .font(.system(size: 12, weight: .medium))
                    .foregroundStyle(Theme.textSecondary)
            }
            .layoutPriority(1)

            subjectSwitchButton(systemName: "chevron.right", label: "Next subject") {
                model.cycleSubject(step: 1)
            }
            .disabled(!canSwitchSubjects)
            .opacity(canSwitchSubjects ? 1 : 0.32)

            Spacer(minLength: 0)
            subjectOptionsMenu
        }
    }

    private var streakRow: some View {
        HStack(spacing: 8) {
            StreakPill(title: "Current", value: currentStreak, icon: "flame.fill", tint: Theme.incomplete)
            StreakPill(title: "Best", value: bestStreak, icon: "trophy.fill", tint: Theme.accent)
        }
    }

    private func subjectSwitchButton(systemName: String, label: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(systemName: systemName)
                .font(.system(size: 11, weight: .bold))
                .foregroundStyle(Theme.textPrimary)
                .frame(width: 30, height: 30)
                .clayCircle(fill: Theme.clayButton, raised: true, shadowScale: 0.36)
        }
        .buttonStyle(ClayPressStyle())
        .help(label)
        .accessibilityLabel(label)
    }

    private var subjectOptionsMenu: some View {
        Menu {
            Button("Rename Subject…") {
                model.subjectToRename = subject
            }
            Divider()
            Button("Delete Subject…", role: .destructive) {
                model.subjectPendingDeletion = subject
            }
        } label: {
            Image(systemName: "ellipsis")
                .font(.system(size: 12, weight: .bold))
                .foregroundStyle(Theme.textPrimary)
                .frame(width: 30, height: 30)
                .clayCircle(fill: Theme.clayButton, raised: true, shadowScale: 0.36)
        }
        .menuStyle(.borderlessButton)
        .menuIndicator(.hidden)
        .fixedSize()
        .help("Subject options")
        .accessibilityLabel("Subject options")
    }

    // MARK: - Calendar

    private func calendarCard(mode: StudyLayoutMode, innerWidth: CGFloat) -> some View {
        let columnSpacing: CGFloat = mode.isCompact ? 6 : (mode == .wide ? 10 : 8)
        let rowSpacing: CGFloat = mode.isCompact ? 5 : (mode == .wide ? 9 : 7)
        let columns = Array(repeating: GridItem(.flexible(), spacing: columnSpacing), count: 7)
        let columnWidth = max(24, (innerWidth - columnSpacing * 6) / 7)
        let diameter = min(max(columnWidth * 0.74, 30), mode == .wide ? 62 : 56)

        return VStack(alignment: .leading, spacing: mode.isCompact ? 12 : 16) {
            monthBar(mode: mode)

            LazyVGrid(columns: columns, spacing: rowSpacing) {
                ForEach(Array(grid.weekdaySymbols.enumerated()), id: \.offset) { _, symbol in
                    Text(symbol)
                        .font(.system(size: mode.isCompact ? 10 : 10.5, weight: .bold))
                        .foregroundStyle(Theme.textTertiary)
                        .frame(maxWidth: .infinity)
                }
            }

            LazyVGrid(columns: columns, spacing: rowSpacing) {
                ForEach(gridCells) { cell in
                    if let day = cell.day {
                        DayCellView(
                            day: day,
                            mark: subject.mark(on: day.id),
                            isSelected: selectedDayID == day.id,
                            diameter: diameter,
                            onTap: {
                                handleDayClick(day)
                            },
                            onHoverChange: { hovering in
                                handleCellHover(day: day, hovering: hovering)
                            }
                        )
                        .popover(
                            isPresented: popoverBinding(for: day.id),
                            arrowEdge: .bottom
                        ) {
                            MarkPopoverView(
                                date: day.date,
                                currentMark: subject.mark(on: day.id)
                            ) { newMark in
                                selectMark(newMark, for: day)
                            }
                            .onHover { inside in
                                handlePopoverHover(dayID: day.id, inside: inside)
                            }
                            .accessibilityIdentifier("mark-popover-\(day.id)")
                        }
                    } else {
                        Color.clear
                            .frame(height: diameter + 10)
                            .accessibilityHidden(true)
                    }
                }
            }

            HStack(spacing: 10) {
                legend(mode: mode)
                Spacer(minLength: 0)
            }
        }
        .padding(cardPadding(for: mode))
        .clayCard(cornerRadius: 28, fill: Theme.clayCard, shadowScale: 1)
        .animation(.easeInOut(duration: 0.16), value: subject.id)
    }

    private func monthBar(mode: StudyLayoutMode) -> some View {
        HStack(spacing: 8) {
            Text("Daily activity")
                .font(.system(size: mode.isCompact ? 15 : 17, weight: .semibold, design: .rounded))
                .foregroundStyle(Theme.textPrimary)
                .lineLimit(1)

            Spacer(minLength: 6)

            if !isViewingCurrentMonth {
                Button("Today") {
                    model.goToCurrentMonth()
                }
                .buttonStyle(ClayPressStyle())
                .font(.system(size: 11, weight: .semibold))
                .foregroundStyle(Theme.textPrimary)
                .padding(.horizontal, 10)
                .padding(.vertical, 6)
                .clayPill(fill: Theme.clayButton, raised: true, shadowScale: 0.3)
                .help("Jump back to the current month")
            }

            HStack(spacing: 0) {
                monthNavButton(systemName: "chevron.left", label: "Previous month") {
                    model.goToPreviousMonth()
                }
                Text(grid.title)
                    .font(.system(size: 11.5, weight: .semibold, design: .rounded))
                    .foregroundStyle(Theme.textPrimary)
                    .lineLimit(1)
                    .padding(.horizontal, 5)
                monthNavButton(systemName: "chevron.right", label: "Next month") {
                    model.goToNextMonth()
                }
            }
            .padding(.horizontal, 5)
            .padding(.vertical, 4)
            .clayPill(fill: Theme.clayDeep, raised: true, shadowScale: 0.28)
        }
    }

    private func monthNavButton(systemName: String, label: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(systemName: systemName)
                .font(.system(size: 9.5, weight: .bold))
                .foregroundStyle(Theme.textPrimary)
                .frame(width: 22, height: 22)
                .contentShape(Rectangle())
        }
        .buttonStyle(ClayPressStyle(scale: 0.88))
        .help(label)
        .accessibilityLabel(label)
    }

    private func legend(mode: StudyLayoutMode) -> some View {
        HStack(spacing: mode.isCompact ? 8 : 12) {
            ForEach(DayMark.allCases) { mark in
                HStack(spacing: 4) {
                    Text(mark.glyph)
                        .font(.system(size: mode.isCompact ? 10 : 11.5))
                    Text(mark.title)
                        .font(.system(size: mode.isCompact ? 9.5 : 10.5, weight: .medium))
                        .foregroundStyle(Theme.textSecondary)
                        .lineLimit(1)
                }
            }
        }
    }

    // MARK: - Marking interactions

    private func popoverBinding(for dayID: String) -> Binding<Bool> {
        Binding(
            get: { popoverDayID == dayID },
            set: { isPresented in
                if !isPresented && popoverDayID == dayID {
                    closePopover()
                }
            }
        )
    }

    private func handleDayClick(_ day: DayCell) {
        guard !day.isFuture else { return }
        hoverCloseTask?.cancel()
        hoverCloseTask = nil
        selectedDayID = day.id
        popoverIsSticky = true
        popoverDayID = day.id
    }

    private func handleCellHover(day: DayCell, hovering: Bool) {
        guard !day.isFuture else { return }
        if hovering {
            guard !popoverIsSticky else { return }
            hoverCloseTask?.cancel()
            hoverCloseTask = nil
            popoverDayID = day.id
        } else {
            guard popoverDayID == day.id, !popoverIsSticky else { return }
            scheduleHoverClose(for: day.id)
        }
    }

    private func handlePopoverHover(dayID: String, inside: Bool) {
        guard popoverDayID == dayID, !popoverIsSticky else { return }
        if inside {
            hoverCloseTask?.cancel()
            hoverCloseTask = nil
        } else {
            scheduleHoverClose(for: dayID)
        }
    }

    private func scheduleHoverClose(for dayID: String) {
        hoverCloseTask?.cancel()
        hoverCloseTask = Task { @MainActor in
            try? await Task.sleep(nanoseconds: 320_000_000)
            guard !Task.isCancelled else { return }
            guard !popoverIsSticky, popoverDayID == dayID else { return }
            popoverDayID = nil
        }
    }

    private func selectMark(_ newMark: DayMark?, for day: DayCell) {
        selectedDayID = day.id
        _ = model.setMark(subjectID: subject.id, day: day.date, mark: newMark)
        closePopover()
    }

    private func closePopover() {
        hoverCloseTask?.cancel()
        hoverCloseTask = nil
        popoverDayID = nil
        popoverIsSticky = false
    }

    // MARK: - Selected day

    private var selectedDayCard: some View {
        HStack(spacing: 12) {
            VStack(alignment: .leading, spacing: 3) {
                Text("SELECTED DAY")
                    .font(.system(size: 9.5, weight: .bold))
                    .tracking(0.8)
                    .foregroundStyle(Theme.textTertiary)
                if let selectedDay {
                    Text(StudyCalendar.dayTitle(for: selectedDay.date))
                        .font(.system(size: 14, weight: .semibold, design: .rounded))
                        .foregroundStyle(Theme.textPrimary)
                } else {
                    Text("Choose a date")
                        .font(.system(size: 14, weight: .semibold, design: .rounded))
                        .foregroundStyle(Theme.textSecondary)
                }
            }

            Spacer(minLength: 8)

            if selectedDay != nil {
                HStack(spacing: 6) {
                    if let selectedDayMark {
                        Text(selectedDayMark.glyph)
                            .font(.system(size: 13))
                    } else {
                        Circle()
                            .fill(Theme.textTertiary)
                            .frame(width: 6, height: 6)
                    }
                    Text(selectedDayMark?.title ?? "Unmarked")
                        .font(.system(size: 11.5, weight: .semibold))
                        .foregroundStyle(Theme.textPrimary)
                }
                .padding(.horizontal, 11)
                .padding(.vertical, 7)
                .clayPill(
                    fill: selectedDayMark != nil ? Theme.clayRaised : Theme.clayDeep,
                    raised: true,
                    shadowScale: 0.25
                )
            }
        }
        .padding(.horizontal, 17)
        .padding(.vertical, 13)
        .clayCard(cornerRadius: 20, fill: Theme.clayCard, shadowScale: 0.55)
    }

    private var footerHint: some View {
        HStack(spacing: 6) {
            Image(systemName: "hand.tap")
                .font(.system(size: 10.5, weight: .medium))
                .foregroundStyle(Theme.textTertiary)
            Text("Hover or click a past date to choose a mark. Swipe or use ◀ ▶ to switch subjects.")
                .font(.system(size: 10.5, weight: .medium))
                .foregroundStyle(Theme.textTertiary)
                .lineLimit(2)
        }
        .padding(.horizontal, 4)
    }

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

    // MARK: - Swipe

    private var subjectSwipeGesture: some Gesture {
        DragGesture(minimumDistance: 40)
            .onEnded { value in
                let dx = value.translation.width
                let dy = value.translation.height
                guard abs(dx) > 70, abs(dx) > abs(dy) * 1.4 else { return }
                guard canSwitchSubjects else { return }
                model.cycleSubject(step: dx < 0 ? 1 : -1)
            }
    }
}

struct StreakPill: View {
    let title: String
    let value: Int
    let icon: String
    let tint: Color

    var body: some View {
        HStack(spacing: 6) {
            Image(systemName: icon)
                .font(.system(size: 11, weight: .semibold))
                .foregroundStyle(tint)
            Text("\(value)")
                .font(.system(size: 15, weight: .bold, design: .rounded))
                .foregroundStyle(Theme.textPrimary)
                .contentTransition(.numericText())
            Text(title)
                .font(.system(size: 10.5, weight: .medium))
                .foregroundStyle(Theme.textSecondary)
        }
        .padding(.horizontal, 11)
        .padding(.vertical, 7)
        .clayPill(fill: Theme.clayRaised, raised: true, shadowScale: 0.32)
        .accessibilityElement(children: .combine)
        .accessibilityLabel("\(title) streak: \(value) \(value == 1 ? "day" : "days")")
    }
}
