<p align="center">
  <img src="docs/assets/banner.png" alt="StudyTracker — dark clay daily activity for macOS and iPhone" width="100%">
</p>

<h1 align="center">StudyTracker</h1>

<p align="center">
  <a href="https://github.com/Sanskarmetri/StudyTracker/actions/workflows/ci.yml"><img src="https://github.com/Sanskarmetri/StudyTracker/actions/workflows/ci.yml/badge.svg" alt="CI status"></a>
  <img src="https://img.shields.io/badge/platform-macOS%2015%2B%20%7C%20iOS%2017%2B-2b2d33" alt="macOS 15+ | iOS 17+">
  <img src="https://img.shields.io/badge/license-MIT-2b2d33" alt="MIT License">
</p>

<p align="center">
  <strong>A dark claymorphism study calendar for macOS and iPhone — mark your day in the app or straight from the widget.</strong>
</p>

StudyTracker keeps a monthly activity calendar for each subject and turns daily check-ins into a simple streak. The macOS app and desktop widget share one local JSON file through an App Group; the iOS app and Home Screen widget share the same model, calendar, streak, and storage code through the iOS App Group. A mark made in either place shows up in the other. It is built with SwiftUI and App Intents, with no account, network layer, or cloud dependency.

<p align="center">
  <img src="docs/assets/demo.gif" alt="Hovering over dates in StudyTracker to open the mark palette" width="880">
</p>
<p align="center"><em>Real app capture: hovering from Dec 5 → Dec 10 → today (Dec 16) opens the four-option mark palette. No mark options were clicked.</em></p>

## Highlights

- **Dark claymorphism UI** — near-black opaque surfaces, puffy rounded cards and circles, soft inner highlights and shadows, with no blur or glass materials.
- **Emoji marks with readable dates** — date circles keep the day number and add the mark beneath it: **🏔️ Complete**, **👀 Incomplete**, **😴 Lazy Fellow**.
- **Hover-to-mark in the app** — hover a past date or today to open the palette with **🏔️ Complete**, **👀 Incomplete**, **😴 Lazy Fellow**, and **Clear**. Clicking a date opens the palette sticky, so it stays open while you move into it; choose an option or dismiss it to close. On hover, the palette closes after a short delay when the pointer leaves, unless you move into the palette.
- **A calmer desktop widget** — mark buttons are hidden until you press the small **✎** button. Choosing any option saves and closes the panel; **Clear** removes today's mark and closes the panel. ✎ also closes the panel without touching your data.
- **iPhone app** — dark clay monthly calendar, add/rename/delete subjects, swipe left or right between subjects, current and best streaks, and a touch-friendly mark sheet with **🏔️ Complete**, **👀 Incomplete**, **😴 Lazy Fellow**, and **Clear**.
- **iPhone Home Screen widget** — Small, Medium, and Large layouts with the same dark clay style and interactive **✎** panel. Small always shows the subject, streak, today's status, and **✎**; its four mark options fit without clipping even on the smallest supported iPhone.
- **Subjects and streaks** — add, rename, delete, and switch subjects; each has its own current and best streak, month navigation, and a **Today** shortcut.
- **Shared, protected storage** — the app and widget use the same locked, atomic JSON store and keep corrupt, empty, unreadable, newer-schema, or unsupported older-schema files untouched. Updating the app preserves existing iPhone data.

## Screenshots

<p align="center">
  <img src="docs/screenshots/app-hover-palette.png" alt="StudyTracker app with the hover mark palette open over a date" width="100%">
</p>
<p align="center"><em>Hovering over a past date shows the four mark options; today's 😴 mark and selected-day card stay readable.</em></p>

| App — default calendar | Desktop widget — panel collapsed |
| --- | --- |
| <img src="docs/screenshots/app-calendar.png" alt="StudyTracker app showing the calendar and Lazy Fellow mark for today" width="480"> | <img src="docs/screenshots/desktop-widget.png" alt="StudyTracker desktop widget showing the current subject, streaks, and calendar with mark controls hidden" width="320"> |
| Monthly clay calendar, subject sidebar, streaks, and selected-day summary. | Real desktop capture. The ✎ mark panel is hidden by default; press it to reveal the mark options. |

The app screenshots and demo GIF are real captures of this app. The desktop widget image is a cropped full-screen capture of the real widget. The hover demo only moves the pointer; it does not change study data. The expanded widget panel, plus small and medium widget sizes, can be captured on your desktop after installing the build.

## Install & run

**Requirements**

- macOS 15.0 or later
- Xcode 27.2 (used for development and CI; the project uses `objectVersion = 77` and synchronized folders)
- Apple Development signing for a locally signed app/widget pair. The project is configured for team `WXM6M3SVSD`.

```bash
git clone <your-repository-url> StudyTracker
cd StudyTracker
open StudyTracker.xcodeproj
```

Select the **StudyTracker** scheme and **My Mac**, then press **⌘R**. To build the signed app from the command line:

```bash
xcodebuild -project StudyTracker.xcodeproj -scheme StudyTracker \
  -configuration Debug -destination 'platform=macOS' \
  -derivedDataPath build/AppDerivedData build
open build/AppDerivedData/Build/Products/Debug/StudyTracker.app
```

> **Don't launch the signing-free test build.** The test command below uses a separate `build/SigningFreeDerivedData` folder and disables signing. That app is only an ad-hoc/linker-signed test host: it has no App Group entitlement, so macOS denies it access to `study-data.json` and it shows a lock/permission error with 0 subjects. Always run the signed Xcode build or the signed `build/AppDerivedData` build above.

**Add the widget:** right-click the desktop → **Edit Widgets…** → search for **StudyTracker** → choose a Small, Medium, or Large widget.

**iPhone app and widget (iOS 17+)**

- Requires Xcode 27.2 and an iOS 17+ device or simulator.
- Uses only free Apple ID Personal Team capabilities. The iOS targets use automatic signing with team `WXM6M3SVSD` and only the App Groups capability.
- iOS bundle IDs: `com.sanskarmetri.studytracker` and `com.sanskarmetri.studytracker.widget`. The iOS App Group is `group.com.sanskarmetri.studytracker`; the Mac App Group (`WXM6M3SVSD.com.sanskarmetri.studytracker`) is unchanged.
- Select the **StudyTrackeriOS** scheme. For a signed simulator build, use a separate DerivedData folder such as `build/iOSAppDerivedData`; for signing-free compile checks use `build/iOSSigningFreeDerivedData` so signed and unsigned builds never mix.
- On the Home Screen, touch and hold an empty area → **+** → search **StudyTracker** → add a Small, Medium, or Large widget. Updating the app over an existing installation keeps `study-data.json` in the iOS App Group intact.

> If you fork this project and use your own signing identity, update the team, the bundle identifiers, and the App Group identifiers in the project settings and in `Config/StudyTracker.entitlements`, `Config/StudyTrackerWidget.entitlements`, `Config/StudyTrackeriOS.entitlements`, and `Config/StudyTrackeriOSWidget.entitlements`. The app and widget on each platform must use the same App Group.

## Architecture

```mermaid
flowchart TD
    User[User]
    App[macOS app]
    Widget[Desktop widget]
    Store[StudyStore]
    JSON[(Shared JSON<br/>study-data.json)]
    Watcher["DirectoryWatcher<br/>App Group directory"]
    Logic[Calendar + streak logic]

    User -->|"hover, click, keys"| App
    User -->|"✎, marks, Clear,<br/>subject arrows"| Widget
    App -->|"reads + locked writes"| Store
    Widget -->|"timeline reads +<br/>intent writes"| Store
    Store <-->|"reads; atomic writes<br/>under flock"| JSON
    JSON -.->|"atomic replace<br/>triggers directory event"| Watcher
    Watcher -.->|"scheduleReload()<br/>0.08 s debounce"| App
    App -->|"reload timelines<br/>after save"| Widget
    App -->|"month grid, streaks"| Logic
    Widget -->|"month grid, streaks"| Logic
```

- **Shared storage:** Both targets are backed by `StudyStore`, which reads and mutates `study-data.json` in the platform's App Group container. Mutations hold an exclusive `flock(2)` on the sidecar lock file across the read → modify → atomic write cycle. On iOS, the same shared code is compiled into `StudyTrackeriOS` and `StudyTrackeriOSWidget` against `group.com.sanskarmetri.studytracker`; the iOS app reloads from disk whenever it becomes active again and after external changes.
- **How the app notices widget changes:** A widget mark, Clear, or subject switch runs an App Intent, writes through `StudyStore`, and asks WidgetKit to reload timelines. The atomic replace changes the App Group directory, so the app's `DirectoryWatcher` receives an event and calls `scheduleReload()`; after a 0.08 s debounce, `reloadFromDisk()` reads `StudyStore` and updates the UI if the document changed. The app also reloads from disk when it becomes active again.
- **How the widget notices app changes:** On initial load and after each successful app mutation, `StudyViewModel` calls `WidgetCenter.shared.reloadAllTimelines()`, so WidgetKit asks `StudyWidgetProvider` to rebuild entries via `StudyStore.read()`.
- **Panel preference:** The widget's **✎** toggle only updates the UI-only `widget.markPanelOpen` preference in App Group `UserDefaults`; it does not write through `StudyStore` or touch `study-data.json`.
- **Calendar and streak logic:** `StudyCalendar` and `StreakEngine` are shared Swift code compiled into both targets. The app and widget use them for month grids, day keys, and streak calculations; `StudyStore` uses `StudyCalendar.dayKey` to key marks.

## How it works

### App

- `StudyTracker` is a single SwiftUI window driven by `StudyViewModel`.
- Each subject has a monthly month-grid calendar. Dates show the day number, with the emoji mark beneath it when marked.
- Hovering a past date or today presents the shared popover palette; clicking a date is sticky. Clear removes the mark.
- Future dates are dimmed and disabled, and the store rejects them too.
- Subject switching: header arrows, sidebar, or **⌘[ / ⌘]**. Month navigation: **‹ ›**, **⌘← / ⌘→**, and a **Today** button when away from the current month.
- The app reloads when the shared file changes (for example, from a widget mark) and asks WidgetKit to reload timelines after its own saves.
- Midnight refresh uses the system day-change notification rather than polling timers.

### Widget

- Built with WidgetKit and App Intents for **Small**, **Medium**, and **Large** families, using `AppIntentConfiguration`.
- Shows the current streak, best streak, and today's state. **Large** shows the full month calendar, **Medium** shows a week strip plus today's badge, and **Small** focuses on today's date and streaks.
- Medium and Large include subject arrows that cycle the shared selection unless the widget is pinned to a subject.
- Mark buttons are hidden by default. **✎** toggles the panel using `SetWidgetMarkPanelIntent`; the open/closed preference lives in App Group `UserDefaults` (`widget.markPanelOpen`), separate from the study JSON.
- **🏔️ / 👀 / 😴** use `MarkTodayIntent`; **Clear** uses `ClearTodayIntent`. Each closes the panel before refreshing the timeline. The panel toggle never touches study data.
- **Small** uses a compact mark panel; Medium and Large use the full-width panel.
- On iPhone, **Small** always shows the subject, streak, today's status, and **✎**. When **✎** is tapped, the subject, today's status, streak, and all four options (**🏔️ 👀 😴 Clear**) stay visible and are sized to fit without clipping. Medium and Large use the month calendar or week strip with the same collapsible panel behavior.
- If data is missing or unreadable, the widget shows an empty/error state instead of stale buttons. If a pinned subject was deleted, it shows an unavailable-subject state.

### Shared storage & sync

Both targets are sandboxed and share one App Group container:

```text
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

- **Presentation vs. storage:** persisted mark raw values remain `complete`, `incomplete`, and `lazyFellow`. The emoji glyphs are presentation-only mappings from `DayMark`; existing files keep working unchanged.
- **Serialized writes:** app and widget mutations take an exclusive `flock(2)` lock on a sidecar `.study-data.json.lock` file across the complete read → modify → write cycle, then write atomically with whole-second timestamp normalization.
- **Read protection:** empty, malformed, unreadable, newer-schema, or unsupported older-schema files are rejected. No write is attempted on a failed read, so the file is never overwritten. Widget actions also validate subject IDs and mark values and surface failures explicitly.
- **Sync:** the app watches the shared container for widget writes, and saved changes trigger `WidgetCenter.shared.reloadAllTimelines()`. Widget timelines also include a next-midnight entry.

### Streak rules

- Only consecutive **Complete** days count.
- **Incomplete**, **Lazy Fellow**, or a missed past day breaks the streak.
- An unmarked **today** does not break the streak yet.
- `Current` counts back from today if today is Complete, or from yesterday if today is still unmarked. If today is Incomplete or Lazy Fellow, Current is 0.
- `Best` is the longest historical run of Complete days up to today; future entries are ignored.

## Keyboard shortcuts

| Shortcut | Action |
| --- | --- |
| ⌘N | New Subject |
| ⌘1 | Mark today 🏔️ Complete |
| ⌘2 | Mark today 👀 Incomplete |
| ⌘3 | Mark today 😴 Lazy Fellow |
| ⌘0 | Clear today's mark |
| ⌘[ / ⌘] | Previous / next subject |
| ⌘← / ⌘→ | Previous / next month |
| ⌥⌘T | Go to current month |

## Tests & CI

The test suite covers storage safety and locking, midnight/whole-second normalization, streak and calendar math, emoji glyph mappings, widget Clear actions, and widget panel preference behavior. It currently has **72 tests**.

Run the same signing-free command locally in its own DerivedData folder:

```bash
xcodebuild test \
  -project StudyTracker.xcodeproj \
  -scheme StudyTracker \
  -destination 'platform=macOS' \
  -derivedDataPath build/SigningFreeDerivedData \
  CODE_SIGNING_ALLOWED=NO \
  CODE_SIGNING_REQUIRED=NO \
  CODE_SIGN_IDENTITY="" \
  DEVELOPMENT_TEAM=""
```

The GitHub Actions workflow is [`.github/workflows/ci.yml`](.github/workflows/ci.yml). It runs on pushes to `main`, pull requests, and manual dispatch. It uses GitHub's `xcode-27` runner, explicitly selects Xcode 27.2 at `/Applications/Xcode_27.2.app`, and runs two jobs: the signing-free macOS tests above, and an iOS Simulator build of **StudyTrackeriOS** (app + widget, generic iOS Simulator destination, signing disabled, separate `build/iOSSigningFreeDerivedData` folder). The badge at the top reflects the latest workflow run; a passing run is required for it to show passing.

## Project layout

```text
StudyTracker.xcodeproj/          App + widget targets and shared scheme
Shared/                          Shared models, storage, calendar, streaks, widget support
  StudyModels.swift              DayMark (emoji mapping), Subject, StudyDocument
  StudyCalendar.swift            Month grid, week helpers, local day keys
  StreakEngine.swift             Current and best streak rules
  StudyStore.swift               Locked atomic JSON store + validation
  StudyWidgetSupport.swift       Widget actions, selection, panel preference
StudyTracker/                    macOS app target
  StudyTrackerApp.swift          Window scene + Study menu shortcuts
  StudyViewModel.swift           State, file watching, widget reloads
  ContentView.swift              Split view, sheets, errors, empty state
  SidebarView.swift              Subject list, streaks, add/rename/delete
  SubjectCalendarView.swift      Calendar, hover/click palette, month nav
  DayCellView.swift              Clay date face + emoji mark
  MarkPopoverView.swift          Four-option mark palette incl. Clear
  SubjectEditorSheet.swift       Add / rename dialog
  DirectoryWatcher.swift         Shared-container change watcher
  Theme.swift                    Clay tokens, surfaces, modifiers
  Assets.xcassets/               App icon + accent color
StudyTrackerWidget/              macOS WidgetKit extension
  StudyTrackerWidget.swift       Widget declaration (Small/Medium/Large)
  StudyWidgetView.swift          Clay widget UI + collapsible mark panel
  StudyWidgetProvider.swift      Timeline, snapshots, empty/error states
  StudyWidgetConfiguration.swift Subject picker (Current or pinned)
  StudyWidgetIntents.swift       Mark, Clear, panel-toggle, subject intents
StudyTrackeriOS/                 iOS app target
  StudyTrackeriOSApp.swift       App entry point
  IOSStudyViewModel.swift        Shared-store state, reloads, widget reloads
  IOSContentView.swift           Subject header, streaks, calendar, sheets
  IOSDayCellView.swift           Touch-capable clay date face + emoji mark
  IOSMarkSheet.swift             Four-option mark sheet incl. Clear
  IOSSubjectEditorSheet.swift    Add / rename subject sheet
  IOSTheme.swift                 iOS clay tokens, surfaces, press style
StudyTrackeriOSWidget/           iOS WidgetKit extension
  StudyTrackeriOSWidget.swift    Widget declaration (Small/Medium/Large)
  StudyWidgetView.swift          iOS clay widget UI + ✎ mark panel
  StudyWidgetProvider.swift      Timeline, snapshots, empty/error states
  StudyWidgetConfiguration.swift Subject picker (Current or pinned)
  StudyWidgetIntents.swift       Mark, Clear, panel-toggle, subject intents
StudyTrackerTests/               Swift Testing suite (72 tests)
Config/                          Entitlements + widget Info.plist
docs/assets/                     Banner + demo GIF
docs/screenshots/                Real app and widget screenshots
.github/workflows/ci.yml         Signing-free macOS test + iOS Simulator build CI
```

## Roadmap

These are ideas under consideration, not promises or current features:

- Export/import, backup, and optional iCloud sync while keeping local-first storage.
- More statistics: monthly completion rate, longest-run history, and a year heatmap.
- Optional daily reminders and configurable mark labels or colors while preserving the JSON schema.
- Additional accessibility and localization passes.

## License

[MIT](LICENSE) © 2026 Sanskarmetri
