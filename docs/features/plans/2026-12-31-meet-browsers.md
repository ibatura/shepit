# Google Meet in Canary, Safari, Firefox and Opera: implementation plan

**Goal:** a Google Meet call in Chrome Canary, Safari, Firefox or Opera gets the offer, the name, the mute state and the end that it gets in Chrome; the author chooses in Settings which browsers count; and a browser that holds the microphone without Meet is looked at less and less often. Teams, Zoom, Slack and Meet in Chrome stay as they are, but for the three faults of §7.

**Architecture:**
- **`ShepitCore`:**
  - `Browser` (new, `Browsers.swift`): a bundle ID and a name; the supported ones in one list, in place of `CallSource.browsers` and `MeetingTitle.browsers`; which app a program's path lies in; the tiles Settings shows.
  - `CallSource`: made from the holder's own bundle ID and the app its program is in. `.checked` carries the browser, for a Meet holder.
  - `CallOffer`: the browser goes with each look, its answer and the current call; two browsers are two calls; the pause between looks grows.
  - `MeetingTitle`: a window knows whether it is a browser's; its title loses that browser's name only; the home page is no call; the name on Meet's page.
  - `MuteFollow`: keeps the last state while Meet's tab is behind another one.
  - `Settings.callBrowsers`.
- **The app:** `CallWatch` tells the app a holder's program is in. `MeetingApps` takes browsers by bundle ID, only those that are on, and only the one asked for; reads tab buttons wherever they are; takes the mute control and the name from inside the page only. `CallsSection` gets the row that opens.

**Spec:** `docs/features/specs/2026-12-27-meet-browsers-design.md` ("the spec"; cited as §N). Approved by the author on 2026-12-31.

**Branch:** `claude/meet-in-other-browsers-1b240d`, with `main` at 0.15.1 in it.

## Execution notes

- **Tasks 1 to 4 are risky:** every call goes through them.
  - Task 1 changes what a look reads. Its reviewer checks each app's way through `MeetingApps.scan`: Teams, Zoom and Slack must read what they read today.
  - Task 2 changes the state machine. Its reviewer checks that every existing `CallOfferTests` and `CallOfferTwoCallsTests` test passes unchanged, but for the tests of the 10 s pause.
  - Task 3 changes when "not muted" is told. Its reviewer looks for a way to stay "muted" after the call: words lost without a word are worse than words too many.
  - Task 4 decides what is never read. Its reviewer looks for a way to a browser that is off.
- **The look itself has no tests** (it reads Accessibility). It is tried in the author's five browsers before Task 1's commit, with no call, by a throwaway command that isn't committed: it runs `MeetingApps.scan` for one browser and prints counts only (windows, tabs, whether one is Meet's, the time). Run with `DICTATION_HOME` set to an empty folder, as `call-watch` was.
- **One gate,** Task 6, with real calls: `scripts/try.sh --calls`. The author quits their Shepit themselves, and opens it again afterwards. Claude runs `Shepit call-watch` beside it, and reads of the test note only its `app:` and `title:` lines and counts.
- **Strings:** Task 5 adds its Ukrainian (`make strings`, `scripts/strings.py todo` and `fill`).
- **Test data:** invented names only, in tests, logs and commits.

## Global constraints

- **Nothing is read of a browser that is off:** no window, no tab, no request to build its tree, also in the middle of a transcript.
- **The author's `settings.json`** isn't written by code or tests. An old file reads as every supported browser on.
- **No call content** in a log, a file or a message; `NSLog` gives no title.
- **No network, no new permission, no schema change:** notes, databases and statistics keep `Meet`, not the browser.

## Review focus

1. Whose microphone it is (Task 2): Canary's helper has Chrome's bundle ID; Safari's holder is in no app; a path that can't be read; a holder of an app that is no browser.
2. Two browsers at once (Task 2): one with Meet and one without, both with Meet, an answer for the wrong one, a name found for the wrong one.
3. The mute state while Meet's tab is behind (Task 3): back again, the tab closed, the call ended, Meet's small window opened and closed.
4. A browser switched off, or added, while it holds the microphone or a transcript records (Task 4).

## File structure

| File | What |
|---|---|
| `ShepitCore/Browsers.swift` (new), `MeetingTitle.swift`, `Shepit/MeetingApps.swift` | Task 1 |
| `ShepitCore/Browsers.swift`, `CallOffer.swift`, `Shepit/CallWatch.swift`, `AppHost+Calls.swift`, `AppHost+Meetings.swift`, `AppHost.swift`, `MeetingApps.swift` | Task 2 |
| `ShepitCore/MuteFollow.swift`, `Shepit/MeetingApps.swift`, `AppHost+Calls.swift` | Task 3 |
| `ShepitCore/Settings.swift`, `SettingsValidation.swift`, `Browsers.swift`, `CallOffer.swift`, `Shepit/AppHost.swift`, `CallWatch.swift`, `MeetingApps.swift`, `Settings/SettingsModel.swift`, `examples/settings.json` | Task 4 |
| `ShepitCore/Browsers.swift`, `Shepit/Settings/CallsSection.swift`, `Settings/SettingsModel.swift`, `Settings/InstalledBrowsers.swift` (new), `Localizable.xcstrings` | Task 5 |
| Tests: `BrowsersTests` (new), `MeetingTitleTests`, `CallOfferTests`, `CallOfferTwoCallsTests`, `MuteFollowTests`, `SettingsTests`, `SettingsModelTests` | Tasks 1–5 |

## Tasks

### Task 1: What is read in a browser (§5, §7) (risky)

- **Tests first** (`MeetingTitleTests`, `BrowsersTests`):
  - each browser's window title as seen on the calls, with invented names: Canary's "Meet - Weekly sync – Microphone recording – Google Chrome Canary"; Chrome's with a profile after its name; Safari's, Firefox's and Opera's with nothing added;
  - "Design - Architecture review" and "Weekly - Operations" keep their whole name in every browser, also in Arc and Opera; a name with the browser's own in it ("Google Chrome - rollout") loses only the last one;
  - "Google Meet" alone, with and without the browser's name, is no call; "Meet - Google Meet training" is one; a code alone still is one, with no name;
  - the name on the page: a name; a code (none); Safari's "Your microphone is off." between the clock and the name (the name), and between the clock and a code (none); a separator before the name;
  - a window that is no browser's never gives Meet, whatever its title.
- **The change, `ShepitCore`:**
  - `Browser(bundleID:name:)` and `Browser.supported`: the nine of §5, in its order.
  - `MeetingTitle.Window` gets `browser: Bool` (false by default): `detect` looks for Meet in those windows only, and `MeetingTitle.browsers` goes. `app` is then the browser's name.
  - `meet(_:browser:)` cuts the last " - ", " – " or " — " with that name, when the title ends there or goes on with another separator (the profile). "Google Meet" is no longer a call.
  - `meetPageName`: a code anywhere after the clock means no name; a text that ends with a full stop is Meet's message to a screen reader, and is passed over.
- **The change, `MeetingApps`:**
  - A browser is a running regular app whose bundle ID is in the list, by the whole ID. Teams, Zoom and Slack are found as now. The name of a supported browser is the list's.
  - `tabTitles`: a tab is an element with the subrole `AXTabButton`, wherever it is, or a child of an `AXTabGroup` as now (Edge, Brave and Arc can't be looked at here). The walk goes on through tab groups, for Opera's islands, and stops at tabs and at `AXWebArea`. The limit of depth goes; 600 elements and the time stay.
  - In a browser's window the mute control and the clock count only below an `AXWebArea`: Safari's toolbar has a "Mute microphone" of its own.
- Tried with the throwaway command in Chrome, Canary, Safari, Firefox and Opera: the number of tabs against the browser's own, and the time.
- `make test` green. Commit `Meet: tabs, titles and the mute button read in every browser, each by its own rules`.

### Task 2: Whose microphone it is, and the look in that browser (§6, §7 "No Meet tab") (risky)

- **Tests first:**
  - **`BrowsersTests`:** the app of a program's path, the outermost: Canary's and Chrome's helper, Opera's, Firefox's own, a path moved by macOS (App Translocation), WebKit's (none);
  - **`CallOfferTests`,** `CallSource`: `com.google.Chrome.helper` in Canary is Canary's, in Chrome Chrome's; the same helper in Chrome Beta is no call; Opera's helper; Firefox; `com.apple.WebKit.GPU` with Safari running and without; the path unknown: the browser whose ID the holder's own begins with, the longest; Teams, Zoom and Slack by their own ID as now, whatever the app;
  - the pause: looks at 3, 6, 9, 12, 22, 42, 82, 142, 202 for Meet and Slack; for Teams after a screen left before joining, every 10 s as now;
  - two browsers: Chrome without Meet and Firefox with it, each look and answer with its browser; an answer for a browser that has let go meanwhile changes nothing for the other; a Meet call in each: the newer is offered, the older comes back; a second process of the same browser is the same call.
- **The change, `ShepitCore`:**
  - `CallSource.checked(CallApp, browser: String? = nil)`, the browser's bundle ID. `init?(bundleID:app:browsers:safariRuns:)`: Teams, Zoom and Slack by `bundleID` as now; WebKit's process is Safari's while Safari runs; else `app`, when it is one of `browsers`; with no `app`, the prefix rule.
  - `Effect.lookFor(CallApp, browser: String? = nil)`, `Event.found(CallApp, Bool, browser: String? = nil)`, `Current.browser`. `.found` answers only the holder it was asked for. "The same call" is the same app and the same browser.
  - `lookRetry(after:of:)`: 3 s for the first three; then 10, 20, 40 and 60 s; Teams keeps 10 s.
- **The change, the app:**
  - `CallWatch.Change.took` gets the bundle ID of the app the program is in: `proc_pidpath`, then the outermost `.app`'s `Bundle`. `call-watch` prints it.
  - `AppHost+Calls` makes the source, asking `NSWorkspace` whether Safari runs; the look, the name lookup, a start by hand during a followed call, and the mute watch pass the browser on. The name lookup is dropped when the call's app or browser changes.
  - `MeetingApps.scan` and `sees` get `browser:`; nil: every browser, as at a start by hand with no call.
- `make test` green. Commit `Meet: the browser that holds the microphone is the one looked at; one without Meet less and less often`.

### Task 3: Muted, with Meet's tab behind another one (§7) (risky)

- **Tests first** (`MuteFollowTests`; the test's control gets a browser):
  - muted, the window then shows another tab: nothing is told for 10 minutes; back: a look at the next step, and its button is followed, with no "not muted" between;
  - back, but the button isn't there for 3 s: "not muted";
  - while behind, a look sees no Meet tab any more: "not muted";
  - while behind, a look finds Meet's small window: its button is followed; that window closes: a look at the next step;
  - left the call: the title is still Meet's, the button is gone: "not muted" after 3 s, as now;
  - the call ends while behind: "not muted";
  - Teams, Zoom and Slack: every test as it is.
- **The change:**
  - `MuteControl.browser: String?`, the name the window's title may end with; nil for an app.
  - `MuteFollow.step`: a browser's control that doesn't read, in a window whose title is another page's, is behind. The last state stays, and looks go on every 3 s for a minute, then every 30 s, as when there is no control: one that finds a control follows it, one that sees no Meet tab ends the wait with "not muted". A title of Meet's again, or a window that closed, gets a look at each step until the 3 s are over.
  - `MuteFollow.callEnded()`: ends such a wait with "not muted". `AppHost` calls it, through `MuteWatch`, while the panel says "Call ended": after Keep recording the author's words must not be left out by a call that is over.
- `make test` green. Commit `Meet: muted stays muted while its tab is behind another one`.

### Task 4: Browsers on and off (§8, "In the file" and "Off") (risky)

- **Tests first:**
  - **`SettingsTests`:** `callBrowsers` missing, `{}`, `{"com.apple.Safari": false, "com.google.Chrome.beta": true}`; wrong (a list, a number for a value): the error, and every supported browser on;
  - `Settings.browsersOn` and `knownBrowsers` (the supported and the added, on or off) for each;
  - **`CallOfferTests`:** a browser that is off gives no look, no offer and no end, also while a transcript records; switched off during its call: the panel goes, and a transcript goes on with no countdown; switched on again while it holds the microphone: looked at;
  - **`SettingsModelTests`:** off writes only `false` for that browser; on again takes it out, and the last one takes `callBrowsers` out; an added one is written on, off, and taken out; `callBrowsers` is among the Meetings section's keys.
- **The change:**
  - `Settings.callBrowsers: [String: Bool]`, empty by default; its line in `examples/settings.json`.
  - `CallOffer.follows` also asks whether the holder's browser is on.
  - `MeetingApps.browsers`, behind a lock: the browsers that are on, set by `AppHost.reloadConfig` at the start and on each change; every look and `keepAccessibilityBuilt` take them from there. An added browser's name is the running app's. A `MuteButton` of a browser that is off reads as gone.
  - On a change the browsers on are asked to build their tree, and `CallWatch.tellAgain()` tells every holder again: a browser added while it holds the microphone gets its look without another call.
  - `SettingsModel.setBrowser(_:on:)` and `removeBrowser(_:)`.
- `make test` green. Commit `Settings: which browsers count for Google Meet; one that is off is never read`.

### Task 5: Google Meet's row opens (§8)

- **Tests first** (`BrowsersTests`): `Settings.browserTiles(installed:)`: the supported ones that are installed, in the list's order, then the added ones by name; each on or off; one that isn't installed isn't there; the others that open web pages, by name, without those shown; two copies of one app once.
- **The change:**
  - `InstalledBrowsers`: the apps macOS lists for `https`, and the supported ones by bundle ID, each with the name in its `Info.plist`. Read when the row appears.
  - The row: the name with an arrow after it is a button that opens and closes it; closed, the hint ends with " · in Google Chrome, Safari and Firefox", and with " · in no browser" when none is on. The tiles are `Toggle`s with a style of their own, grey when on, as drawn (round 2, "Tiles 2"); three in a line, two where three have no room; the last line filled. Add browser… is a `Menu` in the last tile. An added one's × is a button with its name for VoiceOver. "Shepit wasn't tried with Comet." under the tiles.
- `make test` green. Commit `Settings: Google Meet's row opens, its browsers are tiles`.

### Task 6: GATE: the settings, and real calls in the browsers (§10)

- Z1–Z5 in Shepit Check, and its pictures to the design reviewer; what Claude advises to fix is fixed first. Shepit Check is quit after it.
- With the author: `scripts/try.sh --calls`, Z6–Z11. If a browser misbehaves, Claude looks with `meetprobe` (masked), kept outside the repository.
- Remarks are fixed in this task.
- Afterwards: the tried build quit, `rm -rf build/home`.

### Task 7: Docs (end of the branch)

- `README.md`: the browsers in the intro of the call panel, its known limits (a mute changed in Opera's small window; an offer up to a minute late in a browser that already holds the microphone; an added browser built on WebKit), `callBrowsers`, the permissions paragraph.
- `docs/architecture.md`: Call offer and Meeting transcripts and names. `docs/future-ideas.md`: the task's section and its line in Next go; what is left open is written down.
- Version, release notes and `CHANGELOG.md` at the pull request step (`docs/process.md` §6).

## Open questions

- Task 1: whether 600 elements are enough for a Safari window with several hundred tabs; seen when the look is tried.
- Task 6: a meeting's name with " - " in it, on a real call; and whether Opera's title is ever Meet's in its small window.

## Progress

- 2026-12-31: the spec approved by the author; this plan written; Z1–Z11 written in the two checklists.
