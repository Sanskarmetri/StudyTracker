import SwiftUI

/// Temporary proof-of-sync UI. Replaced by the full calendar interface in the next step.
struct ContentView: View {
    @EnvironmentObject private var model: StudyViewModel

    private var todayKey: String {
        StudyCalendar.dayKey(for: Date())
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("StudyTracker")
                .font(.system(size: 32, weight: .bold, design: .rounded))

            if let error = model.errorMessage {
                HStack {
                    Text(error).foregroundStyle(.red)
                    Button("Retry") { model.reloadFromDisk() }
                }
            }

            if let subject = model.document.effectiveSelectedSubject {
                Text(subject.name)
                    .font(.title)
                Text("Today: \(subject.mark(on: todayKey)?.title ?? "Unmarked")")
                    .font(.title3)
                HStack(spacing: 10) {
                    ForEach(DayMark.allCases) { mark in
                        Button("\(mark.glyph) \(mark.title)") {
                            model.setMark(subjectID: subject.id, day: Date(), mark: mark)
                        }
                    }
                    Button("Clear") {
                        model.setMark(subjectID: subject.id, day: Date(), mark: nil)
                    }
                }
                Text("Current streak: \(StreakEngine.currentStreak(marks: subject.marks)) · Best: \(StreakEngine.bestStreak(marks: subject.marks))")
                    .foregroundStyle(.secondary)
            } else {
                Text("No subjects yet")
                    .font(.title3)
                HStack(spacing: 10) {
                    Button("Add UPSC Class") { model.addSubject(named: "UPSC Class") }
                    Button("Add Python Learning") { model.addSubject(named: "Python Learning") }
                }
            }
        }
        .padding(32)
        .frame(minWidth: 620, minHeight: 380, alignment: .leading)
    }
}
