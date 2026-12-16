# StudyTracker

A native macOS SwiftUI streak-calendar app with a desktop WidgetKit widget. Built for macOS 15+, Swift 5 language mode, with the app and widget sharing one JSON file in an App Group.

## Requirements

- Xcode 27.2 (project uses the classic `project.pbxproj` format and synchronized folders)
- macOS 15.0+
- Apple Development signing with team `WXM6M3SVSD`

## Build & Run

```bash
cd ~/Developer/StudyTracker
open StudyTracker.xcodeproj
```

Select the **StudyTracker** scheme and press **⌘R**.

Or from the command line:

```bash
xcodebuild -project StudyTracker.xcodeproj -scheme StudyTracker \
  -configuration Debug -destination 'platform=macOS' \
  -derivedDataPath build/DerivedData build
open build/DerivedData/Build/Products/Debug/StudyTracker.app
```

## Project Layout

```
StudyTracker.xcodeproj/     App + widget extension targets
Shared/                     Compiled into both targets
  StudyModels.swift         DayMark, Subject, StudyDocument
  StudyCalendar.swift       Month grid + day-key helpers
  StreakEngine.swift        Current / best streak rules
  StudyStore.swift          Single JSON file store + safety checks
StudyTracker/               macOS app target
  StudyTrackerApp.swift     Window scene + Study menu commands
  StudyViewModel.swift      State, file watching, widget reloads
  ContentView.swift         Split view, sheets, delete confirmation, errors
  SidebarView.swift         Subject list + add / rename / delete
  SubjectCalendarView.swift Calendar, month nav, streaks, swipe gesture
  DayCellView.swift         Day cell styling + future-date blocking
  MarkPopoverView.swift     Complete / Incomplete / Lazy Fellow / Clear
  SubjectEditorSheet.swift  Add / rename dialog
  Theme.swift               Colors, card style, background
  Assets.xcassets/          Generated app icon + accent color
StudyTrackerWidget/         WidgetKit extension target
  StudyTrackerWidget.swift  Widget declaration (Large family)
  StudyWidgetView.swift     Polished widget UI
  StudyWidgetProvider.swift Timeline / snapshot provider
  StudyWidgetConfiguration.swift  Subject picker (Current or fixed)
  StudyWidgetIntents.swift  Interactive mark / arrow App Intents
Config/                     Entitlements + widget Info.plist
```

## Identifiers & Signing

| Item | Value |
| --- | --- |
| App bundle ID | `com.sanskarmetri.studytracker` |
| Widget bundle ID | `com.sanskarmetri.studytracker.widget` |
| Team | `WXM6M3SVSD` (Automatic signing, Apple Development) |
| App Sandbox | Enabled on both targets |
| App Group | `WXM6M3SVSD.com.sanskarmetri.studytracker` |
| Deployment target | macOS 15.0 |
| Swift language mode | Swift 5 (`SWIFT_VERSION = 5.0`) |

## Data

One JSON file shared by the app and widget:

```
~/Library/Group Containers/WXM6M3SVSD.com.sanskarmetri.studytracker/study-data.json
```

```json
{
  "schemaVersion": 1,
  "selectedSubjectID": "…",
  "subjects": [
    {
      "id": "…",
      "name": "UPSC Class",
      "createdAt": "2026-12-16T13:00:00Z",
      "marks": { "2026-12-16": "complete" }
    }
  ],
  "updatedAt": "2026-12-16T13:00:00Z"
}
```

Safety properties in `StudyStore`:

- If the file exists but is empty, malformed, or from a newer schema version, reads fail and **no write is attempted**, so the file is never overwritten on a read failure.
- Writes re-verify readability first, then use atomic replacement.
- The app keeps its last good state and shows an error banner with Retry.
- The widget shows a "Couldn't read data" message and offers no mark buttons.
- No force unwraps anywhere in the project source.

## Features

### App

- Add, rename (via subject menu, sidebar context menu, or ellipsis menu) and delete subjects. Deleting always shows a confirmation alert first.
- Each subject has its own monthly calendar, current streak and best streak.
- Switch subjects with the **◀ ▶** header buttons, a horizontal two-finger swipe on the calendar, the sidebar, or **⌘[ / ⌘]**.
- Browse months with **‹ ›** next to the month title, or **⌘← / ⌘→**. A **Today** button appears when you've navigated away.
- Click any past or present date to open the mark popover:
  - **✓ Complete** (green)
  - **✗ Incomplete** (grey)
  - **😴 Lazy Fellow** (orange)
  - **Clear mark**
- Future dates are dimmed, disabled, and also rejected by the store.
- Midnight refresh uses the system `NSCalendarDayChanged` notification (no timers).

### Streak rule

- Counts consecutive `complete` days.
- `incomplete`, `lazyFellow`, or a missed past day breaks the streak.
- An unmarked **today** does not break the streak yet.
- Future entries are ignored.

### Widget (Large)

- Subject name, position (e.g. "Subject 1 of 4"), current month calendar, current streak and best streak.
- **◀ ▶** buttons cycle the shared selected subject.
- Three buttons mark **today** for the shown subject: Complete, Incomplete, Lazy Fellow.
- **Pin to one subject:** right-click the widget → **Edit "StudyTracker"** → choose a subject under **Subject**. Keep **Current Subject (use ◀ ▶)** to allow switching; pick a named subject to pin it (the arrows disappear and it shows "Pinned subject").
- Updates when the app saves (via `WidgetCenter.shared.reloadAllTimelines()`) and when the widget changes the file (the app's directory watcher reloads). The timeline also refreshes at midnight.

## Keyboard Shortcuts

| Shortcut | Action |
| --- | --- |
| ⌘N | New Subject |
| ⌘1 | Mark today Complete |
| ⌘2 | Mark today Incomplete |
| ⌘3 | Mark today Lazy Fellow |
| ⌘0 | Clear today's mark |
| ⌘[ / ⌘] | Previous / next subject |
| ⌘← / ⌘→ | Previous / next month |
| ⌥⌘T | Go to current month |

## How to Test

### 1. Two-way sync (first milestone)

1. Launch the app and add a subject (e.g. "UPSC Class").
2. Right-click the desktop → **Edit Widgets…** → search **StudyTracker** → drag the Large widget onto the desktop.
3. Click **✓ Complete** in the widget. The app's calendar and streak cards should update within a moment.
4. In the app, click today's cell → choose **✗ Incomplete**. The widget's calendar, "Today:" label, and buttons should update.
5. Press **◀ / ▶** in the widget. The app's selected subject should change; press **⌘[ / ⌘]** in the app and watch the widget follow.

### 2. Subject management

1. Click **+** (or ⌘N), add "Python Learning" and "Project Work".
2. Try adding a duplicate or empty name; inline validation should block it.
3. Rename a subject from its row's context menu or the **⋯** menu in the header.
4. Delete a subject: a confirmation alert must appear before anything is removed.
5. Delete the last subject: the empty-state screen should appear; add a new one to begin again.

### 3. Calendar and streaks

1. Add marks on past days and today. Verify the popover changes or clears marks.
2. Click a future date: nothing should happen (dimmed, disabled).
3. Check the streak rule:
   - Mark yesterday and the day before Complete, leave today unmarked → current streak is 2.
   - Mark today Complete → current streak becomes 3.
   - Change today to Incomplete or Lazy Fellow → current streak drops to 0; best streak remains the longest historical Complete run.
   - Miss a past day between completed days → run breaks.
4. Navigate months with ‹ ›; confirm the **Today** button appears when away from the current month and returns you.
5. Swipe horizontally across the calendar or use the header arrows to switch subjects.
6. Quit and relaunch the app; everything should persist.

### 4. Pin the widget

1. Right-click the widget → **Edit "StudyTracker"** → choose a specific subject.
2. The widget should show "Pinned subject" and hide the ◀ ▶ arrows.
3. Change subjects/marks in the app; the pinned widget should still show only that subject and update its marks.

### 5. Corrupt-file protection

1. Quit the app and widget host (or quit the app).
2. Edit `study-data.json` to contain invalid JSON (e.g. `{ broken`).
3. Relaunch the app: an error banner appears and the invalid file must remain unchanged; the widget shows "Couldn't read data" and has no mark buttons.
4. Restore valid JSON (or delete the file for a fresh start) and press **Retry** in the app.

## Notes

- The old `Untitled Project 2` files were not modified.
- iPhone/iOS support is intentionally not included yet; the shared store and streak logic are ready to reuse in a future iOS target and widget.
