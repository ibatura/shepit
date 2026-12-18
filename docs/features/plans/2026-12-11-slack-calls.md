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
  - `CallOffer`: the check made general. `.lookForMeet` becomes `.lookFor(CallApp)`, `.meetFound(Bool)` becomes `.found(Bool)`, the phase `checkingMeet` becomes `checking`. The call keeps its source, and `.found(true)` makes it the source's app. A call taken again after a short release asks for its name again while it has none (spec §4.1).
  - `validateSettings`: every app the file doesn't name gets Offer (spec §2.1).
  - `MeetingTitle`: `slack = "Slack"`; `detect` takes a Slack window with the mute button as a Slack call, right after Teams' call window, named by its title's part before the first " - " (spec §5); `isMuteControl(role:app:)`, the rule of spec §6.
- **The app:**
  - `MeetingApps.callApps` gets `MeetingTitle.slack`, so Slack's windows are scanned and its tree kept built.
  - `MeetingApps.scan(…, only:)`: a look for a known call app walks only that app's windows (the look before a call counts, the name lookup, the mute watch of a transcript whose app is known).
  - `AppHost+Calls`: one look for every checked kind, `.lookFor(app)`: Meet's windows by their titles, Slack's down to the mute button, answered by `MeetingTitle.detect(…).app == app`.

**Spec:** `docs/features/specs/2026-12-11-slack-calls-design.md` ("the spec"; section numbers refer to it). Approved by the author on 2026-12-11; §4.1, §5 and §6 sharpened by the plan review the same day.

**Branch:** `slack-calls`, from `main` at `18917a0` (v0.10.0). Its docs commits so far: the meeting page merged as v0.10.0, the browsers-in-Settings note, the spec, this plan.

## Execution notes

**Task 2 is risky:** it changes `CallOffer`, which every call goes through. Its reviewer reads every use of `CallSource`, `.lookForMeet`, `.meetFound` and `checkingMeet` (the state machine, `AppHost+Calls`, `CallWatchTest`, the tests), and checks that Teams, Zoom and Meet go the same way as before: every existing `CallOfferTests` test passes with only the renames, or with a browser's case run for Slack too.

**Task 3 is risky:** it changes which windows each look walks. Its reviewer reads every caller of `MeetingApps.scan` (`startMeeting`, its `LaterScan`, `askMeetingName`, `MuteWatch`, `.lookFor`, `.lookForName`) and checks that a look with no known app walks every call app as before.

**The gate (Task 4) is on the installed app with real huddles.** A debug build beside the installed Shepit would fight it for the hotkeys, and the gate needs a real transcript. Claude asks before installing (`scripts/install.sh` quits Shepit, and a transcript may be running), and the author picks a time for a huddle. Claude runs `Shepit call-watch` beside it (Meet's source now prints as `checked(ShepitCore.CallApp.meet)`, Slack's as `checked(ShepitCore.CallApp.slack)`) and reads only the app and the name the panel shows.

**Real data:** nothing of a call is read. The note of a test huddle is checked for its `app:` and `title:` lines only (`grep -E '^(app|title):'`), and Statistics on screen.

**Test data** for settings lives in the tests' dictionaries and temporary folders, never `~/.config/dictation` (`docs/process.md` §4).

**What the plan review found** (2026-12-11; the critic and the improver), and was taken into the tasks below:
- **Slack's release and take again lost the name** (the critic): Slack lets the microphone go about 3–4 s after taking it, often after the first look. While it is released `current` is nil, so `.lookForName` returns at once, or a lookup already running is cancelled, and the retake asks for nothing. The huddle would always be "Slack call" and rules by name could never match. Now `CallOffer` asks for the name again when a confirmed call with no name is taken again; a test runs the release after the look.
- **Each look walks only its app's windows** (the critic): the walk is one breadth-first pass over every call app's windows and stops at the first mute control. With Teams open, a look for Slack's huddle (depth 12) walked Teams' tree first and could run out of its 2 s, and a Teams call's own button got slower to find with Slack's windows added. `scan` takes the app; the look before a call counts, the name lookup and a transcript's mute watch pass it. Start by hand, which doesn't know the app, walks all as before (H10).
- **One look for every checked kind** (the improver): `.lookFor(app)` scans that app's windows and asks `MeetingTitle.detect`, which holds the one rule "a Slack window with the mute button is a Slack call"; no stub between tasks, no second copy of the rule.
- **The mute rule in `ShepitCore`, tested** (the critic): `MeetingTitle.isMuteControl(role:app:)`; a Slack checkbox doesn't count, Teams' and Zoom's checkboxes and menu items still do.
- **Slack runs the browser's tests** (the improver): the existing tests of a checked source take `@Test(arguments:)` for Meet and Slack, so every rule is proved for both; new tests only for Slack's IDs and the release after the look.
- **Settings in one loop** (the improver): after the old-file block, every app with no choice gets Offer; a file without `callModes` is already filled there. `callMode(for:)` keeps `?? .off`: many tests use `callModes = [:]` for Off.
- **Tests that change** (the critic), listed in Task 1: `CallRulesTests` 13–25, `SettingsModelTests` 194, `SettingsTests` 273, 285–300, 320–331, 468, `StatisticsPageTests` 81.
- **A title with no " - "** names nothing (the critic).
- **Exact test times** (the critic): answers and ticks at stated seconds, whole seconds where it matters.
- **Docs** (the critic): README's "Slack … no panel yet", the permissions paragraph (Shepit asks Teams, Zoom, Slack and Chromium browsers to keep their tree built), the `callModes` row against the old-keys paragraph, the `{app}` placeholder.
- **H10** (the critic): Start by hand during a huddle, with Teams open.
- **Left as they are:** the axprobe check of the rule before the gate (the improver: the spec's probe already did it, and H7 tests the real code; dropped); merging Tasks 1–3 (each keeps its own review; Task 2 is the risky one); the fallback of spec §2.3, Slack's hold as the call (the author chose the check); "the main window alone names nothing", kept as a test for spec §5 though it follows from `inCall`.

## Global constraints

- **No change for Teams, Zoom and Meet** (spec §3, anti-goals): the same offers, names and mute buttons; their looks walk their own windows only, which is what they read already.
- **The author's `settings.json`** isn't written by code or tests. An old file reads Slack as Offer; nothing is written until the author changes something in Calls (`SettingsModel.setCallMode` writes every app).
- **No call content** in a log, a file or a message; `NSLog` gives no window title.
- **No network, no new permission:** Accessibility is the one Shepit has.
- **No schema change:** `stats.sqlite` and `meetings.sqlite` keep the app as its raw value, "Slack".

## Review focus

1. **The check before a call counts** (Task 2): Slack and a browser both wait for their look; the look asked is the source's kind; an app's call still beats a checked source that wasn't seen; the next holder after a call is an app before a checked source; Slack's release and take again gives one call that is still named; a transcript started by hand while Slack holds the microphone with no huddle is never stopped by it.
2. **The mute control** (Tasks 1, 3): Slack's "Mute conversation" and "Mute my microphone" checkboxes never read as mute; Teams' and Zoom's controls read as before.
3. **Which windows a look walks** (Task 3): a known app's look walks only it; Start by hand and a transcript with no app walk all; the Meet look's result is the same as today's.
4. **Settings** (Task 1): an old file with `callModes` reads Slack as Offer; a file with only `callApps` keeps the apps it doesn't list Off; Settings → Calls writes all four.

## File structure

```
app/Sources/ShepitCore/CallOffer.swift            CallApp.slack (Task 1); CallSource.checked, the general check, the name asked again (Task 2)
app/Sources/ShepitCore/SettingsValidation.swift   Offer for an app the file doesn't name (Task 1)
app/Sources/ShepitCore/MeetingTitle.swift         slack, detect, isMuteControl (Task 1)
app/Sources/Shepit/AppHost+Calls.swift            .lookFor (Task 2); the app passed to the looks (Task 3)
app/Sources/Shepit/MeetingApps.swift              callApps, scan(only:), isMuteControl used (Task 3)
app/Sources/Shepit/AppHost+Meetings.swift         MuteWatch gets the call's app (Task 3)
app/Tests/ShepitCoreTests/CallOfferTests.swift, SettingsTests.swift, MeetingTitleTests.swift, CallRulesTests.swift, StatisticsPageTests.swift
app/Tests/ShepitTests/SettingsModelTests.swift
docs/manual-test-checklist.md                     H1–H10 written with this plan; results in Task 4
README.md, examples/settings.json, docs/architecture.md, docs/future-ideas.md, app/Resources/Info.plist, docs/releases/0.13.0.md   (Task 5)
```

---

### Task 1: Slack as a call app: its settings, its name and its mute rule (spec §5–§7)

- **Tests first:**
  - **`SettingsTests`:**
    - a file with `callModes` `{"Teams": "auto", "Zoom": "off", "Meet": "offer"}` reads Slack as Offer and the rest as written;
    - `{"Slack": "off"}` reads Slack as Off and the three others as Offer; `{}` reads every app as Offer (the lines at 320 and 322 change to match);
    - a file with only `callApps: ["Zoom"]` keeps Slack Off, as Teams and Meet (285–292 get `.slack: .off`);
    - a new `Settings()` has Slack Offer (273, 468); the error texts at 298, 326 and 330 list Slack; the bad values at 299, 327 and 331 use "Webex" for an unknown app.
  - **`CallRulesTests`** 13–25: four apps; `callModesWinOverTheOldKeysAndAMissingAppIsOff` becomes `…AndAMissingAppIsOffer`. **`SettingsModelTests`** 194 and **`StatisticsPageTests`** 81 get Slack.
  - **`MeetingTitleTests`:**
    - `detect([Window(app: "Slack", title: "Olena K. - Acme - Slack", inCall: true)])` is `("Olena K.", .slack)`;
    - the main window alone (`"Olena K. (DM) - Acme - 13 new items - Slack [Main]"`, not in call) is `(nil, nil)`;
    - a huddle window in call after a Teams meeting chat (`"Weekly sync | Microsoft Teams"`) gives the huddle;
    - a huddle window titled `" - Acme - Slack"`, or `"Slack"` with no " - ", is `(nil, .slack)`;
    - `isMuteControl`: a button in Slack, Teams and Zoom counts; a checkbox or menu item counts in Teams and Zoom, not in Slack; a text never.
- **The change:**
  - `CallApp.slack = "Slack"`, title "Slack".
  - `validateSettings`: after the old-file block, `for app in CallApp.allCases where settings.callModes[app] == nil { settings.callModes[app] = .offer }`. The comments on `Settings.callModes` and `callMode(for:)` say a file's missing app is Offer, settings made in code Off.
  - `MeetingTitle.slack = "Slack"`; in `detect`, after Teams' call window: `for window in windows where window.app == slack && window.inCall { return (slackCall(window.title), .slack) }`; `slackCall` is the title's part before the first " - ", trimmed; nil when empty or with no " - ".
  - `MeetingTitle.isMuteControl(role: String, app: String) -> Bool`: `AXButton`, and `AXCheckBox` or `AXMenuItem` outside Slack (role names as strings, so `ShepitCore` needs no Accessibility import).
- `make test` green. Commit `Calls: Slack as a call app, named by its huddle window; an old file reads Slack as Offer`.

### Task 2: The check before a call counts, for Slack as for Meet (spec §4) (risky)

- **Tests first** (`CallOfferTests`):
  - the renames: `.lookForMeet` → `.lookFor(.meet)`, `.meetFound` → `.found`;
  - the browser's tests (`aBrowserNeedsAMeetTab` 105, `offersOffOrAppOffGivesNothing` 116, `aBrowserWithoutMeetDoesNotHoldUpAnAppsCall` 347, `aTranscriptStartedByHandBeforeMeetIsConfirmedBelongsToTheCall` 378, `aTranscriptStartedWhileABrowserWithoutMeetHoldsTheMicrophoneIsNeverStopped` 390, `theNextCallIsAnAppBeforeABrowser` 427) take `@Test(arguments: [CallApp.meet, .slack])`, with `.checked(app)`, `.lookFor(app)` and `"\(app.title) call"`;
  - `bundleIDsOfTheProbedProcesses`: `com.tinyspeck.slackmacgap.helper` and `com.tinyspeck.slackmacgap` are `.checked(.slack)`;
  - `slackTakenAgainAfterTheLookIsAskedItsNameAgain`: took at 0, tick at 3 asks `.lookFor(.slack)`; `.found(true)` at 3.2 gives `.lookForName`; released at 3.3; took at 4.3 gives `.lookForName` again; `.named("Olena")` at 5 shows it on the panel. The same with the release before the look (released at 2.9, took at 3.9, the look at 7): one look, one `.lookForName`;
  - a call that already has its name, taken again, asks nothing.
- **The change:**
  - `CallSource`: `case app(CallApp), checked(CallApp)`; `static let browser = CallSource.checked(.meet)`; `var app` gives the app of `.app` only; `var kind: CallApp` gives either. `init(bundleID:)` adds `bundleID.hasPrefix("com.tinyspeck.slackmacgap")` → `.checked(.slack)`.
  - `CallOffer`: `Call` keeps `source`; `.took`'s guard uses `source.kind`; `Phase.checking(next:)`; `.found(true)` sets `call?.app = call?.source.kind`; `advance` asks `.lookFor(current.source.kind)`; `Effect.lookFor(CallApp)`, `Event.found(Bool)`; `meetRetry` becomes `lookRetry` (10 s). In `.took`, for the call's own pid: when it was released, has an app and no name, and is naming or offered, `.lookForName` again.
  - `AppHost+Calls`, `case .lookFor(let app)`: detached, `MeetingApps.scan(limit: 2, depth: app == .meet ? .titles : .mute)`, its windows filtered to the call's kind as `.lookForName` does (one small helper for both), then `.found(MeetingTitle.detect(windows).app == app)` on the main actor. Slack's windows aren't scanned until Task 3, so Slack is never found before it.
- `make test` green. Commit `Calls: a holder that counts only once its call is seen, for Slack as for Meet`.

### Task 3: Slack's windows scanned; each look walks its own app (spec §4.2, §6) (risky)

- **Tests:** the rule is `isMuteControl` (Task 1); the walk reads Accessibility and is checked at the gate (H5, H7, H8, H10).
- **The change:**
  - `MeetingApps.callApps = ["Microsoft Teams", MeetingTitle.zoom, MeetingTitle.slack]`; the header comment names Slack among the Electron apps.
  - `scan(limit:depth:only: CallApp? = nil)`: with an app, `apps()` keeps only that app's names (Meet: the browsers; Teams, Zoom, Slack: their own); a mute control is taken only where `MeetingTitle.isMuteControl(role:app:)` says.
  - `.lookFor(app)` and `.lookForName` pass the call's app, in place of the window filter of Task 2. `startMeeting(title:app:mute:fromCall:)` passes its app to `MuteWatch`, whose looks pass it on; Start by hand's first look and its `LaterScan`, which don't know the app, walk all.
- `make test` green. Commit `Calls: Slack's windows scanned; each look walks only its call's app`.

### Task 4: GATE — real huddles on the installed app (spec §10)

- Ask the author, then `scripts/install.sh`. With the author on real huddles: H1–H10. Claude runs `Shepit call-watch` beside it and reads the note's `app:` and `title:` lines only.
- H2 (a channel huddle) and H4 (the huddle window closed) were not probed: if a channel huddle's window title isn't the channel's name, or the huddle goes on without its window and gets no offer, the fix is made here (spec §12's fallback: "Leave Huddle" in the main window).
- Remarks are fixed in this task, before the docs.

### Task 5: Docs and version (end of branch, `docs/process.md` §5)

- README: Slack among the call apps (the intro, the call panel, the list of what gives no panel yet, the mute state, Statistics' apps, the `{app}` placeholder's examples); the `callModes` row: Slack, and "an app left out is Offer", while the old-keys paragraph keeps "an app not in `callApps` is Off"; the permissions paragraph: Shepit asks Teams, Zoom, Slack and Chromium browsers to keep their accessibility tree built; Slack in a browser not yet.
- `examples/settings.json`: `"Slack": "offer"` in `callModes`.
- `docs/architecture.md`: Call offer (`CallSource.checked`, the look before a call counts, the name asked again after a release, Slack's helper holds the microphone and keeps it muted, each look walks its own app), Meeting transcripts and names (Slack's huddle window), the part's row in the table.
- `docs/future-ideas.md`: Next item 1 to "Done lately"; "Slack calls" under "New ideas" marked done; "Slack calls: left open" with what the build leaves; the probes still to do under "Offer to record when a call starts" lose Slack.
- Version 0.13.0 in `Info.plist` and `docs/releases/0.13.0.md` (0.11.0 and 0.12.0 are taken by `interface-language` and `next-meeting-language`; whichever merges later takes the next number after rebasing).
- Then the end-of-branch reviews (`docs/process.md` §5), the author's thermo-nuclear review, and the question "open the PR?".

## Open questions

- Task 2: whether Slack's first look, 3 s after it takes the microphone, often comes before the huddle window's tree is built; then the offer waits 10 s for the next look. Seen at the gate (H1); a shorter retry for Slack only if it is.
- Task 4: a channel huddle's window title (H2), and whether closing the huddle window leaves the huddle (H4).

## Progress

- 2026-12-11: the spec approved by the author; this plan written; H1–H10 written in `docs/manual-test-checklist.md`.
- 2026-12-11: the plan reviewed by the critic and the improver ("What the plan review found"); the spec's §4.1, §5 and §6 sharpened to match.
- 2026-12-11: the plan approved by the author. One rules file per call app is left for Next item 7 (`docs/future-ideas.md`), not this branch.
- 2026-12-11: Task 1 done: `CallApp.slack`, a file's `callModes` without an app reads it as Offer, the huddle window names the call, `isMuteControl`. From the task review: Settings → Calls' Accessibility warning names Slack too (Slack's huddle is found by its window, as a Meet tab is). Left as is: the `micMuted` lines for Slack's two labels stay in `slackMuteLabelsAndControls` (they pin spec §6's labels). `make test` green (798 tests).
- 2026-12-11: Task 2 done: `CallSource.checked`, one look `.lookFor(app)` for Meet and Slack, the name asked again when a confirmed call with no name is taken again (for every app: a Teams or Meet blip used to lose its name lookup too). From the task review: a checked holder whose call wasn't seen gives way to a holder of another kind (Chrome holding the microphone for a page that isn't Meet no longer blocks a Slack huddle, and the reverse); tests for the re-ask while naming, an answer that came during the release, a dismissed call, and the Off check by kind. Left as is: two unseen checked holders of different kinds take turns, so a stop countdown waits while both hold the microphone (Slack holds it without a huddle for 8–12 s at most). For Task 5: `docs/future-ideas.md` still names `.lookForMeet` and `CallSource.browser`. `make test` green (804 tests).
- 2026-12-11: Task 3 done: Slack's windows scanned (and its tree kept built), `scan(only:)` for the look before a call counts, the name lookup and a call panel transcript's mute watch; Start by hand walks every app; in Slack only a button is the mute control. From the task review: a transcript started by hand passes no app to `MuteWatch` (its app was only guessed from window titles), so its later looks walk every app as before. Left as is: Slack's tree is kept built even with Slack set to Off, as Teams' is; the time of a Slack look with no huddle (about 700 elements in the main window, at most 2 s) is checked at the gate (H1, H7). `make test` green (804 tests).
- 2026-12-14: Task 4 GATE, first part, on the installed build of 5962097. H1, H2, H6 and H9 pass. H5 passes for Home and "Call ended". H4: a closed huddle window leaves the huddle going and the transcript too; the mute state while the window is minimized or closed is still to check. H3, H7, H8 and H10 are not done yet.
- 2026-12-14: a defect at the gate: in a 9-minute DM huddle the other side's lines stopped after the first minute (8 call lines, all before 19:23:52; 46 of yours), and some of their words came out under your name. The call tap ran the whole huddle. At 19:23:36–19:23:56 the system log shows Bluetooth decode errors and IO overloads on the headset; over the huddle the tap lost about 63 s of frames. A second huddle (a private channel, a phone in it playing speech, video, mute, minimized and closed window) kept the other side to the end, with no glitch in the log. What was found: one sample that isn't sound (NaN, an infinity, or one far beyond full scale such as 70,000) breaks FluidAudio's Silero VAD for good, checked on the real model: every later frame reads as speech (0.97), silence too. The 48→16 kHz converter is not broken by them: it passes the bad samples once and recovers. Fixed: the session keeps every block to sound before the VAD, the WAVs and the recognizer (NaN and infinities become silence, the rest is held within full scale), and logs the first such block of each stream with its time and no content. The test feeds a burst of bad samples to a VAD that breaks the way Silero does. Not proven: that bad samples came in that huddle, since its call audio is gone. With the VAD stuck, 20-second chunks with the other side's speech should still have given lines, so the tap may also have heard silence after the glitch. The new log line tells the two apart on the next huddle. Why their words came out under your name: echoes are dropped from your side only when the call side has the same words; with the call side empty, the headset's leak into the MacBook microphone stayed.
- 2026-12-14: while reproducing it, macOS audio stopped for two minutes: every audio start, the built-in microphone's too, waited 14 s and failed (coreaudiod `StartIOThread … 0x3C`). It began when Slack switched the headset to call mode, while a diagnostic call tap (`Shepit tap-test`) sat idle and a probe polled the audio processes. It cleared when Slack was quit. The same tap and probe with Shepit's own microphone, with no Slack, were clean in two 15 s runs, so Slack's microphone start was part of it; not reproduced since. For diagnostics at the gate: start nothing before the huddle is up.
- 2026-12-18: Task 4 GATE, second part, on the installed build of d317e4e. H3, H7 and H10 pass. H4 passes: the mute state follows Slack with the huddle window minimized (Slack's ⌘⇧Space brings the window back up) and closed. H10's and H3's transcripts were empty (alone and silent), so they left no note, as designed; `app: Slack` from a panel start was seen at H6. H8 waits for a Teams call ("Need to test later"); a Meet call with Slack open the same day got Meet's offer, and its note and Statistics say Meet. No remarks to fix.
- 2026-12-18: Task 5 done: README (Slack among the call apps, what gives no panel, the mute state, `callModes` with an app left out as Offer, the permissions paragraph), `examples/settings.json`, `docs/architecture.md` (the part's row, `CallSource.checked`, the look before a call counts, the name asked again, each look walks its own app, the bad-sample guard), `docs/future-ideas.md` (Next item 1 to "Done lately", "Slack calls: left open", the probes, `.lookFor`; Next item 3 gets the panel's Start refused silently, from the next-meeting-language session), version 0.13.0.
- 2026-12-18: the end-of-branch reviews. The author picked three points, fixed: a checked holder of another kind is looked at as soon as it takes the microphone while the current unseen one only waits for its next look (before, a Slack huddle that started while Chrome held the microphone for another page was looked at up to about 13 s later, and the reverse); a look's answer names its app, and only the current call's answer counts; the made-up name "Olena Kovalenko" is "Olena K.", as in the rest of the tests. Left, as the author agreed: Slack's tree kept built with Slack set to Off (as Teams'), older builds refusing a file with Slack, an Auto rule matching a name others chose, a Slack button labelled "Mute…" outside a huddle, and the release note that already says old files read Slack as Offer. `make test` green (807 tests).
- 2026-12-18: the author's thermo-nuclear review, six points picked and done: a checked holder whose call is seen becomes `.app` (no separate `app` field beside its source); one `giveWay` for an unseen holder that waits, used when another kind takes the microphone and when a look finds nothing; `MeetingApps.sees(app)` owns how a call is seen; the list of call apps built from `names(of:)`; the log line says bad samples were made silent or cut to full scale; no `CallSource.browser` alias. Left: which apps are checked is known in `CallSource` and in Settings' Accessibility warning ("one rules file per call app", Next item 10), and an app missing from `callModes` in code is Off while a file gives it Offer. `make test` green (807 tests).
- 2026-12-18: main merged in twice (0.11.0, then 0.12.0): the one new string has its Ukrainian; Slack gets a language of its own and in its rules from `CallApp.allCases`. The reviews after the merge, all their points fixed at the author's word: a language picked in the 🎙 menu goes only to a call seen to be one; 0.13.0 in `CHANGELOG.md`; the release note says an app left out of `callModes` is Offer; a stale `.lookForMeet` in the docs; Slack's windows read only in the app whose bundle ID is Slack's; a call's name in the front matter on one line; two unseen holders of different kinds each looked at every 10 s at most while they keep the microphone. A last review of those fixes: its docs points are in, and a call's name is made one line where it comes in, so Home, the menu and `meeting-names.json` agree with the note; a pick in the menu for a transcript started before its call was seen is left ("Slack calls: left open").
