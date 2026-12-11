# Slack huddles and calls: implementation plan

**Goal:**
- A huddle in the Slack app brings the call panel as Slack's choice in Settings → Meetings → Calls says (Auto · Offer · Off, and rules by meeting name).
- The huddle's name from its window; else "Slack call", or last time's name of a repeating huddle.
- The mute state from the huddle's own button, never from Slack's checkboxes.
- `app: Slack` in the note, Slack in Statistics; an old settings file reads Slack as Offer.

**Architecture:**
- **`ShepitCore`:**
  - `CallApp.slack` ("Slack").
  - `CallSource`: `.app(CallApp)` as now, and `.checked(CallApp)` for a holder that counts only once its call is seen: `.checked(.meet)` (a browser, kept as `CallSource.browser`) and `.checked(.slack)`. The prefix `com.tinyspeck.slackmacgap` is `.checked(.slack)`.
  - `CallOffer`: the check made general. `.lookForMeet` becomes `.lookFor(CallApp)`, `.meetFound(Bool)` becomes `.found(Bool)`, the phase `checkingMeet` becomes `checking`. The call keeps its source, and `.found(true)` makes it the source's app.
  - `validateSettings`: a file with `callModes` gives Offer to every app it doesn't name (spec §2.1).
  - `MeetingTitle`: `slack = "Slack"`; `detect` takes a Slack window with the mute button as a Slack call, right after Teams' call window, named by its title's first part (spec §5).
- **The app:**
  - `MeetingApps.callApps` gets `MeetingTitle.slack`, so Slack's windows are scanned and its tree kept built.
  - `MeetingApps.scan`: in Slack's windows only a button is a mute control (spec §6).
  - `AppHost+Calls`: `.lookFor(.slack)` scans down to the mute button and answers whether a Slack window has it; `.lookFor(.meet)` is today's look for a Meet tab.

**Spec:** `docs/features/specs/2026-12-11-slack-calls-design.md` ("the spec"; section numbers refer to it). Approved by the author on 2026-12-11.

**Branch:** `slack-calls`, from `main` at `18917a0` (v0.10.0). Its docs commits so far: the meeting page merged as v0.10.0, the browsers-in-Settings note, the spec.

## Execution notes

**Task 2 is risky:** it changes `CallOffer`, which every call goes through. Its reviewer reads every use of `CallSource`, `.lookForMeet`, `.meetFound` and `checkingMeet` (the state machine, `AppHost+Calls`, `CallWatchTest`, the tests), and checks that Teams, Zoom and Meet go the same way as before: every existing `CallOfferTests` test passes with only the renames.

**The gate (Task 4) is on the installed app with real huddles.** A debug build beside the installed Shepit would fight it for the hotkeys, and the gate needs a real transcript. Claude asks before installing (`scripts/install.sh` quits Shepit, and a transcript may be running), and the author picks a time for a huddle. Claude runs `Shepit call-watch` and reads only counts, the app and the name the panel shows.

**Real data:** nothing of a call is read. The note of a test huddle is checked for its `app:` and `title:` lines only, with `grep -c` and `sed -n` on those two lines, and Statistics on screen.

**Test data** for settings lives in the tests' dictionaries and temporary folders, never `~/.config/dictation` (`docs/process.md` §4).

## Global constraints

- **No change for Teams, Zoom and Meet** (spec §3, anti-goals): the same offers, names and mute buttons. `CallOfferTests` and `MeetingTitleTests` stay as they are, but for the renames of Task 2.
- **The author's `settings.json`** isn't written by code or tests. An old file reads Slack as Offer; nothing is written until the author changes something in Calls (`SettingsModel.setCallMode` writes every app).
- **No call content** in a log, a file or a message; `NSLog` gives no window title.
- **No network, no new permission:** Accessibility is the one Shepit has.
- **No schema change:** `stats.sqlite` and `meetings.sqlite` keep the app as its raw value, "Slack".

## Review focus

1. **The check before a call counts** (Task 2): Slack and a browser both wait for their look; the look asked is the source's kind; an app's call still beats a checked source that wasn't seen; the next holder after a call is an app before a checked source; Slack's take, release after 3 s and take again a second later (spec §4.1) gives one call; a transcript started by hand while Slack holds the microphone with no huddle is never stopped by it.
2. **The mute button** (Task 3): Slack's "Mute conversation" and "Mute my microphone" checkboxes never read as mute; Teams' and Zoom's controls, which may be checkboxes or menu items, read as before.
3. **The name** (Task 1): only the huddle window names a Slack call; Slack's main window never does; a Teams meeting chat open beside a huddle doesn't name it.
4. **Settings** (Task 1): an old file with `callModes` reads Slack as Offer; a file with only `callApps` keeps the apps it doesn't list Off; Settings → Calls writes all four.

## File structure

```
app/Sources/ShepitCore/CallOffer.swift            CallApp.slack (Task 1); CallSource.checked, the general check (Task 2)
app/Sources/ShepitCore/SettingsValidation.swift   Offer for an app the file doesn't name (Task 1)
app/Sources/ShepitCore/MeetingTitle.swift         slack, detect (Task 1)
app/Sources/Shepit/MeetingApps.swift              callApps, the button-only rule (Task 3)
app/Sources/Shepit/AppHost+Calls.swift            .lookFor (Tasks 2, 3)
app/Sources/Shepit/CallWatch.swift                CallWatchTest prints the source (Task 2, if its text changes)
app/Tests/ShepitCoreTests/CallOfferTests.swift, SettingsTests.swift, MeetingTitleTests.swift
docs/manual-test-checklist.md                     H1–H9 written with this plan; results in Task 4
README.md, examples/settings.json, docs/architecture.md, docs/future-ideas.md, app/Resources/Info.plist, docs/releases/0.11.0.md   (Task 5)
```

---

### Task 1: Slack as a call app: its settings and its name (spec §5, §7)

- **Tests first:**
  - **`SettingsTests`:**
    - a file with `callModes` `{"Teams": "auto", "Zoom": "off", "Meet": "offer"}` reads Slack as Offer and the rest as written;
    - `{"Slack": "off"}` reads Slack as Off and the three others as Offer; `{}` reads every app as Offer (the two lines at 320 and 322 change to match);
    - a file with only `callApps: ["Zoom"]` keeps Slack Off, as Teams and Meet (`callAutoStart` and `callOffer` lines at 285–292 get `.slack: .off`);
    - a new `Settings()` has Slack Offer; `callModes` and `callRules` accept "Slack" (the bad-value lists at 299, 327 and 331 drop "Slack" for another unknown app, "Webex").
  - **`MeetingTitleTests`:**
    - `detect([Window(app: "Slack", title: "Olena Kovalenko - Acme - Slack", inCall: true)])` is `("Olena Kovalenko", .slack)`;
    - the main window alone (`"Olena Kovalenko (DM) - Acme - 13 new items - Slack [Main]"`, not in call) is `(nil, nil)`;
    - a huddle window in call after a Teams meeting chat (`"Weekly sync | Microsoft Teams"`) gives the huddle;
    - a Teams call window in call still beats a Slack window that isn't;
    - a huddle window whose title has no name before " - " is `(nil, .slack)`.
- **The change:**
  - `CallApp.slack = "Slack"`, title "Slack".
  - `validateSettings`: when the file has `callModes`, every `CallApp` it doesn't name gets `.offer`. `Settings.callMode(for:)` keeps `?? .off` for settings made in code. The comment on `Settings.callModes` says so.
  - `MeetingTitle.slack = "Slack"`; in `detect`, after Teams' call window: `for window in windows where window.app == slack && window.inCall { return (slackCall(window.title), .slack) }`; `slackCall` is the title before the first " - ", trimmed, nil when empty.
- `make test` green. Commit `Calls: Slack as a call app, named by its huddle window; an old file reads Slack as Offer`.

### Task 2: The check before a call counts, for Slack as for Meet (spec §4) (risky)

- **Tests first** (`CallOfferTests`):
  - the renames: `.lookForMeet` → `.lookFor(.meet)`, `.meetFound` → `.found`; every existing test passes with them alone;
  - `bundleIDsOfTheProbedProcesses`: `com.tinyspeck.slackmacgap.helper` and `com.tinyspeck.slackmacgap` are `.checked(.slack)`;
  - `slackNeedsAHuddle`: `.took(.checked(.slack))` at 0, a tick at 3 asks `.lookFor(.slack)`; `.found(false)` gives nothing; a tick at 13 asks again; `.found(true)` gives `.lookForName`, and the offer says Slack;
  - `slacksTakeReleaseAndTakeAgainIsOneCall`: took at 0, released at 2.98, took at 3.98: one look at 6.98, one offer;
  - `slackWithoutAHuddleDoesNotHoldUpATeamsCall`: Slack holds from 0, `.found(false)` at 3.5, Teams takes at 5: the offer at 8 is Teams';
  - `slackSetToOffIsNotWatched`: Slack's mode Off, Slack holds: no look, no offer;
  - `aTranscriptStartedWhileSlackHoldsTheMicrophoneWithNoHuddleIsNeverStopped`, as the browser's test.
- **The change:**
  - `CallSource`: `case app(CallApp), checked(CallApp)`; `static let browser = CallSource.checked(.meet)`; `var app` gives the app of `.app` only; `var kind: CallApp` gives either. `init(bundleID:)` adds `bundleID.hasPrefix("com.tinyspeck.slackmacgap")` → `.checked(.slack)`.
  - `CallOffer`: `Call` keeps `source`; `.took`'s guard uses `source.kind`; `Phase.checking(next:)`; `.found(true)` sets `call?.app = call?.source.kind`; `advance` asks `.lookFor(current.source.kind)`; `Effect.lookFor(CallApp)`, `Event.found(Bool)`. `meetRetry` becomes `lookRetry` (10 s).
  - `AppHost+Calls`: `case .lookFor(.meet)` is today's look; `case .lookFor(let app)` for any other kind answers `.found(false)` until Task 3. `CallWatchTest` prints the source as now.
- `make test` green. Commit `Calls: a holder that counts only once its call is seen, for Slack as for Meet`.

### Task 3: Slack's windows scanned; its huddle and mute button (spec §4.2, §6)

- **Tests:** none in `ShepitCore` beyond Tasks 1–2: the scan reads Accessibility. Its rule is checked on the probe's findings at the gate (H5, H7).
- **The change:**
  - `MeetingApps.callApps = ["Microsoft Teams", MeetingTitle.zoom, MeetingTitle.slack]`. The header comment names Slack among the Electron apps.
  - `scan`: a mute control is taken from a checkbox or menu item only outside Slack's windows: `role == kAXButtonRole || (scan.windows[window].app != MeetingTitle.slack && (role == kAXCheckBoxRole || role == kAXMenuItemRole))`.
  - `AppHost+Calls`, `.lookFor(.slack)`: detached, `MeetingApps.scan(limit: 2, depth: .mute).windows.contains { $0.app == MeetingTitle.slack && $0.inCall }`, then `.found(…)` on the main actor.
- **Before the gate, Claude checks the rule itself** (no install): a short script on the probe's code path (`MeetingApps.scan`'s button rule, copied into the scratchpad as `axprobe` is) against the running Slack, outside a huddle: no mute control found in Slack's windows. The author's Slack only, shape only, as in spec §11.
- `make test` green. Commit `Calls: Slack's windows scanned; a huddle is its window's mute button, never a checkbox`.

### Task 4: GATE — real huddles on the installed app (spec §10)

- Ask the author, then `scripts/install.sh`. With the author on real huddles: H1–H9. Claude runs `Shepit call-watch` beside it and reads the note's `app:` and `title:` lines only.
- H2 (a channel huddle) and H4 (the huddle window closed) were not probed: if a channel huddle's window title isn't the channel's name, or the huddle goes on without its window and gets no offer, the fix is made here (spec §12's fallback: "Leave Huddle" in the main window).
- Remarks are fixed in this task, before the docs.

### Task 5: Docs and version (end of branch, `docs/process.md` §5)

- README: Slack among the call apps (the intro, the call panel, the mute state, Statistics' apps, the `callModes` row: Slack, and "an app left out is Offer"); Slack in a browser not yet.
- `examples/settings.json`: `"Slack": "offer"` in `callModes`.
- `docs/architecture.md`: Call offer (`CallSource.checked`, the look before a call counts, Slack's helper holds the microphone and keeps it muted), Meeting transcripts and names (Slack's huddle window), the part's row in the table.
- `docs/future-ideas.md`: Next item 1 to "Done lately"; "Slack calls" under "New ideas" marked done; "Slack calls: left open" with what the build leaves; the probes still to do under "Offer to record when a call starts" lose Slack.
- Version 0.11.0 in `Info.plist` and `docs/releases/0.11.0.md`.
- Then the end-of-branch reviews (`docs/process.md` §5), the author's thermo-nuclear review, and the question "open the PR?".

## Open questions

- Task 2: whether Slack's first look, 3 s after it takes the microphone, often comes before the huddle window's tree is built; then the offer waits 10 s for the next look. Seen at the gate (H1); a shorter retry for Slack only if it is.
- Task 4: a channel huddle's window title (H2), and whether closing the huddle window leaves the huddle (H4).

## Progress

- 2026-12-11: the spec approved by the author; this plan written; H1–H9 written in `docs/manual-test-checklist.md`.
