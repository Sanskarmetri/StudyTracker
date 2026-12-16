import SwiftUI

private struct CalendarGridCell: Identifiable {
    let id: String
    let day: DayCell?
}

struct SubjectCalendarView: View {
    @EnvironmentObject private var model: StudyViewModel
    let subject: Subject

    @State private var popoverDayID: String?
    @State private var todayTick = Date()

    private let columns = Array(repeating: GridItem(.flexible(minimum: 44), spacing: 10), count: 7)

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

    // MARK: - Body

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 22) {
                header
                monthBar
                calendarCard
            }
            .padding(.horizontal, 28)
            .padding(.top, 24)
            .padding(.bottom, 36)
            .frame(maxWidth: 1180, alignment: .leading)
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .simultaneousGesture(subjectSwipeGesture)
        .onChange(of: model.displayedMonth) { _, _ in
            popoverDayID = nil
        }
        .onChange(of: subject.id) { _, _ in
            popoverDayID = nil
        }
        .onReceive(NotificationCenter.default.publisher(for: .NSCalendarDayChanged)) { _ in
            todayTick = Date()
        }
    }

    // MARK: - Header

    private var header: some View {
        HStack(alignment: .center, spacing: 14) {
            subjectSwitchButton(systemName: "chevron.left", label: "Previous subject") {
                model.cycleSubject(step: -1)
            }
            .disabled(!canSwitchSubjects)
            .opacity(canSwitchSubjects ? 1 : 0.35)

            VStack(alignment: .leading, spacing: 3) {
                Text(subject.name)
                    .font(.system(size: 32, weight: .bold, design: .rounded))
                    .lineLimit(1)
                    .minimumScaleFactor(0.65)
                Text("Monthly consistency calendar")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }

            subjectSwitchButton(systemName: "chevron.right", label: "Next subject") {
                model.cycleSubject(step: 1)
            }
            .disabled(!canSwitchSubjects)
            .opacity(canSwitchSubjects ? 1 : 0.35)

            Spacer(minLength: 12)

            HStack(spacing: 10) {
                StreakCard(
                    title: "Current streak",
                    value: currentStreak,
                    icon: "flame.fill",
                    tint: .orange
                )
                StreakCard(
                    title: "Best streak",
                    value: bestStreak,
                    icon: "trophy.fill",
                    tint: Theme.accent
                )
            }

            subjectOptionsMenu
        }
    }

    private func subjectSwitchButton(systemName: String, label: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(systemName: systemName)
                .font(.system(size: 13, weight: .bold))
                .frame(width: 34, height: 34)
                .contentShape(Circle())
        }
        .buttonStyle(.plain)
        .background(Color.primary.opacity(0.06), in: Circle())
        .overlay(Circle().strokeBorder(Color.primary.opacity(0.08), lineWidth: 1))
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
            Image(systemName: "ellipsis.circle")
                .font(.system(size: 20, weight: .medium))
                .foregroundStyle(.secondary)
        }
        .menuStyle(.borderlessButton)
        .menuIndicator(.hidden)
        .fixedSize()
        .help("Subject options")
        .accessibilityLabel("Subject options")
    }

    // MARK: - Month navigation

    private var monthBar: some View {
        HStack(spacing: 12) {
            HStack(spacing: 2) {
                monthNavButton(systemName: "chevron.left", label: "Previous month") {
                    model.goToPreviousMonth()
                }
                Text(grid.title)
                    .font(.system(size: 19, weight: .semibold, design: .rounded))
                    .frame(minWidth: 196, alignment: .center)
                    .contentTransition(.opacity)
                monthNavButton(systemName: "chevron.right", label: "Next month") {
                    model.goToNextMonth()
                }
            }
            .padding(4)
            .background(Color.primary.opacity(0.045), in: RoundedRectangle(cornerRadius: 14, style: .continuous))

            if !isViewingCurrentMonth {
                Button("Today") {
                    model.goToCurrentMonth()
                }
                .buttonStyle(.bordered)
                .controlSize(.small)
                .help("Jump back to the current month")
            }

            Spacer(minLength: 12)
            legend
        }
    }

    private func monthNavButton(systemName: String, label: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(systemName: systemName)
                .font(.system(size: 11, weight: .bold))
                .frame(width: 30, height: 30)
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .help(label)
        .accessibilityLabel(label)
    }

    private var legend: some View {
        HStack(spacing: 14) {
            ForEach(DayMark.allCases) { mark in
                HStack(spacing: 5) {
                    Text(mark.glyph)
                        .font(.system(size: 12, weight: .bold, design: .rounded))
                        .foregroundStyle(mark == .lazyFellow ? Color.primary : Theme.color(for: mark))
                    Text(mark.title)
                        .font(.system(size: 11.5, weight: .medium))
                        .foregroundStyle(.secondary)
                }
            }
        }
    }

    // MARK: - Calendar

    private var calendarCard: some View {
        VStack(spacing: 12) {
            LazyVGrid(columns: columns, spacing: 10) {
                ForEach(Array(grid.weekdaySymbols.enumerated()), id: \.offset) { _, symbol in
                    Text(symbol)
                        .font(.system(size: 11, weight: .bold))
                        .foregroundStyle(.secondary)
                        .frame(maxWidth: .infinity)
                        .padding(.bottom, 2)
                }
            }

            LazyVGrid(columns: columns, spacing: 10) {
                ForEach(gridCells) { cell in
                    if let day = cell.day {
                        DayCellView(day: day, mark: subject.mark(on: day.id)) {
                            popoverDayID = day.id
                        }
                        .popover(
                            isPresented: popoverBinding(for: day.id),
                            arrowEdge: .bottom
                        ) {
                            MarkPopoverView(
                                date: day.date,
                                currentMark: subject.mark(on: day.id)
                            ) { newMark in
                                _ = model.setMark(subjectID: subject.id, day: day.date, mark: newMark)
                                popoverDayID = nil
                            }
                        }
                    } else {
                        Color.clear
                            .frame(height: 76)
                            .accessibilityHidden(true)
                    }
                }
            }
        }
        .padding(18)
        .card(cornerRadius: 22)
        .animation(.easeInOut(duration: 0.16), value: subject.id)
    }

    private func popoverBinding(for dayID: String) -> Binding<Bool> {
        Binding(
            get: { popoverDayID == dayID },
            set: { isPresented in
                if !isPresented && popoverDayID == dayID {
                    popoverDayID = nil
                }
            }
        )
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

struct StreakCard: View {
    let title: String
    let value: Int
    let icon: String
    let tint: Color

    var body: some View {
        HStack(spacing: 10) {
            Image(systemName: icon)
                .font(.system(size: 14, weight: .semibold))
                .foregroundStyle(tint)
                .frame(width: 32, height: 32)
                .background(tint.opacity(0.15), in: Circle())

            VStack(alignment: .leading, spacing: 1) {
                Text(title.uppercased())
                    .font(.system(size: 9, weight: .bold))
                    .tracking(0.6)
                    .foregroundStyle(.secondary)
                HStack(alignment: .firstTextBaseline, spacing: 4) {
                    Text("\(value)")
                        .font(.system(size: 22, weight: .bold, design: .rounded))
                        .contentTransition(.numericText())
                    Text(value == 1 ? "day" : "days")
                        .font(.system(size: 11, weight: .medium))
                        .foregroundStyle(.secondary)
                }
            }
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 9)
        .frame(minWidth: 148, alignment: .leading)
        .card(cornerRadius: 15)
        .accessibilityElement(children: .combine)
        .accessibilityLabel("\(title): \(value) \(value == 1 ? "day" : "days")")
    }
}
