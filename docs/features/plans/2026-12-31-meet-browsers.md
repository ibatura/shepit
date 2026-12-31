# Google Meet in Canary, Safari, Firefox and Opera: implementation plan

**Goal:** a Google Meet call in Chrome Canary, Safari, Firefox or Opera gets the offer, the name, the mute state and the end that it gets in Chrome; the author chooses in Settings which browsers count; and a browser that holds the microphone without Meet is looked at less and less often. Teams, Zoom, Slack and Meet in Chrome stay as they are, but for the three faults of §7.

**Architecture:**
- **`ShepitCore`:**
  - `Browser` (new, `Browsers.swift`): a bundle ID and a name; the supported ones in one list, in place of `CallSource.browsers` and `MeetingTitle.browsers`; which app a program's path lies in; the tiles Settings shows.
  - `CallSource`: made from the holder's own bundle ID and the app its program is in. `.checked` carries that app for a Meet holder, whatever app it is.
  - `CallOffer`: follows a Meet holder only while its app is a browser that is on; that is the one place that decides it. The browser goes with each look, its answer and the current call; two browsers are two calls; the pause between looks grows.
  - `MeetingTitle`: a window knows whether it is a browser's; its title loses that browser's name only; the home page is no call; the name on Meet's page.
  - `MuteFollow`: keeps the last state while Meet's tab is behind another one.
  - `Settings.callBrowsers`.
- **The app:** `CallWatch` tells the app a holder's program is in. `MeetingApps` takes browsers by bundle ID, only those that are on, and only the one asked for; reads tab buttons wherever they are; takes the mute control and the name from inside the page only. `CallsSection` gets the row that opens.

**Spec:** `docs/features/specs/2026-12-27-meet-browsers-design.md` ("the spec"; cited as §N). Approved by the author on 2026-12-31.

**Branch:** `claude/meet-in-other-browsers-1b240d`, with `main` at 0.15.1 in it.

## Execution notes

- **Tasks 1 to 4 are risky:** every call goes through them.
  - Task 1 changes what a look reads. Its reviewer checks each app's way through `MeetingApps.scan`: Teams, Zoom and Slack must read what they read today.
  - Task 2 changes the state machine. Its reviewer checks that every existing `CallOfferTests` and `CallOfferTwoCallsTests` test passes with the same expectations, but for those the task names.
  - Task 3 changes when "not muted" is told. Its reviewer looks for a way to stay "muted" after the call: words lost without a word are worse than words too many.
  - Task 4 decides what is never read. Its reviewer looks for a way to a browser that is off.
- **The look itself has no tests** (it reads Accessibility). It is tried in the author's browsers before Task 1's commit, with no call, by a throwaway command that isn't committed: it runs `MeetingApps.scan` for one browser and prints counts only (windows, tabs, whether Meet and a mute button were found, the time). Its patch is kept in the notes folder: at the gate it shows, through the app's own code, which step fails in a browser. Run with `DICTATION_HOME` set to an empty folder, as `call-watch` was.
- **One gate,** Task 6, with real calls: `scripts/try.sh --calls`. The author quits their Shepit themselves, and opens it again afterwards. Claude runs `Shepit call-watch` beside it, and reads of the test note only its `app:` and `title:` lines and counts.
- **Strings:** Task 5 adds its Ukrainian (`make strings`, `scripts/strings.py todo` and `fill`).
- **Test data:** invented names only, in tests, logs and commits.

**What the plan review found** (2026-12-31; the critic, 10 points, and the improver, 9), and was taken into the tasks:
- **An added browser never became a call** (the critic): no task gave the added ones to `CallSource`. Now every app's microphone may be a browser's, and `CallOffer.follows` alone asks the settings whether it is one (the improver). Switched on, off or added in the middle of a call works by the same rule, and three helpers aren't needed.
- **The mute watch goes with the call** (the critic): bound to the browser a transcript began in, it would never have found the button of a call joined again in another one.
- **"No Meet tab" is asked of the button's own window** (both found the fault): a look sees no window on another Space, and would have said "not muted" to someone who is muted. What can't be read leaves the state as it is.
- **A browser that is off, at launch** (both): the request to build the trees ran before the settings were read.
- **A name that begins with the browser's** (the critic): "Meet - Arc - planning" in Arc would have become no call at all.
- **Tabs don't count against the 600 elements** (the critic): today's look reads Chrome's tabs without counting them.
- **Numbers in `callBrowsers`** (the improver, tried): Swift reads 1 and 0 as true and false.
- **`browser:` comes in Task 1** (the improver): the look is tried there, one browser at a time.
- **The tests that change are named** (both), and what a wrong `callBrowsers` gives is said right.
- **The hint is built in `ShepitCore`** (the improver), so all, one and none are tests.
- **Two more checks** (the critic): Z12, a browser added during a call; Z13, a call joined again in another browser.
- **Chrome Beta and Dev** (the critic): today they pass for Chrome; after this they have to be added. The release notes and the README say so.

Left as it is:
- One gate, after the settings (the improver would try the calls before them): the author sits down once, and the four browsers were already seen on calls.
- An added browser that is later uninstalled isn't shown, as §8 says (the critic would show its ID); its line in the file does nothing, and it is back when the app is.
- A broken `settings.json` at launch reads as the defaults, so a browser that is off counts as on until the file is mended (the critic): so does every other setting, Google Meet's own Off too, and Shepit says that the file is broken.
- Leaving a muted call and going to another tab within 3 s, while another page of that browser keeps the microphone (the critic): the state stays muted until Meet's tab is in front or closed. Nothing tells this from a call that goes on.

## Global constraints

- **Nothing is read of a browser that is off:** no window, no tab, no request to build its tree, also in the middle of a transcript.
- **The author's `settings.json`** isn't written by code or tests. An old file reads as every supported browser on.
- **No call content** in a log, a file or a message; `NSLog` gives no title.
- **No network, no new permission, no schema change:** notes, databases and statistics keep `Meet`, not the browser.

## Review focus

1. Whose microphone it is (Task 2): Canary's helper has Chrome's bundle ID; Safari's holder is in no app; a path that can't be read; a holder of an app that is no browser.
2. Two browsers at once (Task 2): one with Meet and one without, both with Meet, an answer for the wrong one, a name found for the wrong one.
3. The mute state while Meet's tab is behind (Task 3): back again, the tab closed, the call ended or joined again in another browser, its window on another Space, Meet's small window opened and closed.
4. A browser switched off, or added, while it holds the microphone or a transcript records (Task 4).

## File structure

| File | What |
|---|---|
| `ShepitCore/Browsers.swift` (new), `MeetingTitle.swift`, `Shepit/MeetingApps.swift` | Task 1 |
| `ShepitCore/Browsers.swift`, `CallOffer.swift`, `Shepit/CallWatch.swift`, `AppHost+Calls.swift`, `AppHost+Meetings.swift`, `AppHost.swift`, `MeetingApps.swift` | Task 2 |
| `ShepitCore/MuteFollow.swift`, `Shepit/MeetingApps.swift`, `AppHost+Calls.swift` | Task 3 |
| `ShepitCore/Settings.swift`, `SettingsValidation.swift`, `Browsers.swift`, `CallOffer.swift`, `Shepit/AppHost.swift`, `MeetingApps.swift`, `Settings/SettingsModel.swift`, `examples/settings.json` | Task 4 |
| `ShepitCore/Browsers.swift`, `Shepit/Settings/CallsSection.swift`, `Settings/SettingsModel.swift`, `Settings/InstalledBrowsers.swift` (new), `Localizable.xcstrings` | Task 5 |
| Tests: `BrowsersTests` (new), `MeetingTitleTests`, `CallOfferTests`, `CallOfferTwoCallsTests`, `CallOfferMachine`, `MuteFollowTests`, `SettingsTests`, `SettingsModelTests` | Tasks 1–5 |

## Tasks

### Task 1: What is read in a browser (§5, §7) (risky)

- **Tests first** (`MeetingTitleTests`, `BrowsersTests`):
  - each browser's window title as seen on the calls, with invented names: Canary's "Meet - Weekly sync – Microphone recording – Google Chrome Canary"; Chrome's with a profile after its name; Safari's, Firefox's and Opera's with nothing added;
  - "Design - Architecture review" and "Weekly - Operations" keep their whole name in every browser, also in Arc and Opera; a name with the browser's own in it ("Google Chrome - rollout") loses only the last one, and in a title that adds nothing ("Meet - Arc - planning" in Arc) none;
  - "Google Meet" alone, with and without the browser's name, is no call; "Meet - Google Meet training" is one; a code alone still is one, with no name;
  - the name on the page: a name; a code (none); Safari's "Your microphone is off." between the clock and the name (the name), and between the clock and a code (none); a separator before the name;
  - a window that is no browser's never gives Meet, whatever its title;
  - the tests' helper `w` marks browsers' windows as such; the tests of today keep their expectations.
- **The change, `ShepitCore`:**
  - `Browser(bundleID:name:)` and `Browser.supported`: the nine of §5, in its order.
  - `MeetingTitle.Window` gets `browser: Bool` (false by default): `detect` looks for Meet in those windows only, and `MeetingTitle.browsers` goes. `app` is then the browser's name.
  - `meet(_:browser:)` cuts the last " - ", " – " or " — " with that name, when the title ends there or goes on with another separator (the profile), and only where something of the page's title is left before it: after "Meet - " the cut is made in the name alone. "Google Meet" is no longer a call.
  - `meetPageName`: a code anywhere after the clock means no name; a text that ends with a full stop is Meet's message to a screen reader, and is passed over.
- **The change, `MeetingApps`:**
  - A browser is a running regular app whose bundle ID is in the list, by the whole ID. Teams, Zoom and Slack are found as now. The name of a supported browser is the list's.
  - `scan` and `sees` get `browser:`, a bundle ID; nil: every browser.
  - `tabTitles`: a tab is an element with the subrole `AXTabButton`, wherever it is, or a child of an `AXTabGroup` as now (Edge, Brave and Arc can't be looked at here). The walk goes on through tab groups, for Opera's islands, and stops at tabs and at `AXWebArea`. The limit of depth goes; 600 elements and the time stay, and a tab isn't counted among the 600. It also says whether it read them all.
  - In a browser's window the mute control and the clock count only below an `AXWebArea`: Safari's toolbar has a "Mute microphone" of its own.
- Tried with the throwaway command in Chrome, Canary, Safari, Firefox and Opera: the number of tabs against the browser's own, and the time.
- `make test` green. Commit `Meet: tabs, titles and the mute button read in every browser, each by its own rules`.

### Task 2: Whose microphone it is, and the look in that browser (§6, §7 "No Meet tab") (risky)

- **Tests first:**
  - **`BrowsersTests`:** the app of a program's path, the outermost: Canary's and Chrome's helper, Opera's, Firefox's own, a path moved by macOS (App Translocation), WebKit's (none);
  - **`CallOfferTests`,** `CallSource`: `com.google.Chrome.helper` in Canary is Canary's, in Chrome Chrome's, in Chrome Beta Beta's; Opera's helper; Firefox; `com.apple.WebKit.GPU` with Safari running and without (nothing); the path unknown: the supported browser whose ID the holder's own begins with, the longest, else nothing; Teams, Zoom and Slack by their own ID as now, whatever the app;
  - a holder in an app that is no browser (Chrome Beta, Claude, Shepit itself) gets no look and no tick, also while a transcript records;
  - the pause: looks at 3, 6, 9, 12, 22, 42, 82, 142, 202 for Meet and Slack, and still 60 s apart after an hour; for Teams after a screen left before joining, every 10 s as now;
  - two browsers: Chrome without Meet and Firefox with it, each look and answer with its browser; an answer for a browser that has let go meanwhile changes nothing for the other; a Meet call in each: the newer is offered, the older comes back; a second process of the same browser is the same call;
  - what changes in the tests of today: `bundleIDsOfTheProbedProcesses` (the browser in the source), the two with the 10 s pause, and the three places that take `.lookFor` apart (`CallOfferMachine`, `CallOfferTwoCallsTests`), which answer with the browser.
- **The change, `ShepitCore`:**
  - `CallSource.checked(CallApp, browser: String? = nil)`, the bundle ID of the holder's app. `init?(bundleID:app:safariRuns:)`: Teams, Zoom and Slack by `bundleID` as now; WebKit's process is Safari's while Safari runs; else `app`, whatever it is; with no `app`, the prefix rule.
  - `follows` also asks whether the holder's browser is one that counts: here the supported ones, from Task 4 on those that are on.
  - `Effect.lookFor(CallApp, browser: String? = nil)`, `Event.found(CallApp, Bool, browser: String? = nil)`, `Current.browser`. `.found` answers only the holder it was asked for. "The same call" is the same app and the same browser.
  - `lookRetry(after:of:)`: 3 s for the first three; then 10, 20, 40 and 60 s (`min(60, 10 << min(looks - 4, 3))`: the shift itself is limited, as a browser can be looked at for hours); Teams keeps 10 s.
- **The change, the app:**
  - `CallWatch.Change.took` gets the bundle ID of the app the program is in: `proc_pidpath` (a buffer of `4 * MAXPATHLEN`, as Swift doesn't see its own constant), then the outermost `.app`'s `Bundle`. `call-watch` prints it, and still says "ignored" where nothing would be looked at.
  - `AppHost+Calls` makes the source, asking `NSWorkspace` whether Safari runs; the look, the name lookup and a start by hand during a followed call pass the browser on. The name lookup is dropped when the call's app or browser changes.
  - `MuteWatch` looks in the browser of the call as it is now: `callEvent` tells it the current call's, so a call joined again in another browser during the same transcript is followed there (Z13).
- `make test` green. Commit `Meet: the browser that holds the microphone is the one looked at; one without Meet less and less often`.

### Task 3: Muted, with Meet's tab behind another one (§7) (risky)

- **Tests first** (`MuteFollowTests`; the test's control gets a browser, and whether its window has a Meet tab):
  - muted, the window then shows another tab: nothing is told for 10 minutes; back: a look at the next step, and its button is followed, with no "not muted" between;
  - back, but the button isn't there for 3 s: "not muted";
  - while behind, its window has no Meet tab any more: "not muted"; whether it has one can't be read (too many tabs, the browser too busy), or a look sees no window at all (another Space): nothing is told;
  - behind a second time: looks come every 3 s again;
  - while behind, a look finds Meet's small window: its button is followed; that window closes: a look at the next step;
  - left the call: the title is still Meet's, the button is gone: "not muted" after 3 s, as now;
  - the call ends while behind: "not muted";
  - the browser is switched off while behind: "not muted";
  - Teams, Zoom and Slack: every test as it is.
- **The change:**
  - `MuteControl` gets `browser: String?`, the name the window's title may end with (nil for an app), and `meetTab: Bool?`, whether its own window still has a Meet tab (nil: not known). `scan` gives the `MuteButton` its browser where it makes it.
  - `MuteFollow.step`, in the branch of a control that doesn't read; no state beside the control itself:
    - a browser's, in a window whose title is another page's: it is behind. Nothing is told and no miss counted. Every 3 s for a minute, then every 30 s, counted anew each time: a look, whose control is followed if it finds one; if not, and `meetTab` is false, the control is dropped with "not muted";
    - a browser's that was behind, or whose window closed: a look at each step, until one finds a control or the 3 s are over;
    - any other: as now.
  - `MuteFollow.callEnded()`: drops a control that is behind, with "not muted". `AppHost.callEvent` calls it while the panel says "Call ended": after Keep recording the author's words must not be left out by a call that is over. `MuteWatch` keeps its `MuteFollow` as a property, touched on its own queue only.
- `make test` green. Commit `Meet: muted stays muted while its tab is behind another one`.

### Task 4: Browsers on and off (§8, "In the file" and "Off") (risky)

- **Tests first:**
  - **`SettingsTests`:** `callBrowsers` missing, `{}`, `{"com.apple.Safari": false, "com.google.Chrome.beta": true}`; wrong (a list, a number for a value): the error, as for any wrong key;
  - `Settings.browsersOn` for each: the supported ones but those that are off, and the added ones that are on;
  - **`CallOfferTests`:** a browser that is off gives no look, no offer and no end, also while a transcript records; switched off during its call: the panel goes, and a transcript goes on with no countdown; switched on again, or a new one added, while it holds the microphone: looked at and offered;
  - **`SettingsModelTests`:** off writes only `false` for that browser; on again takes it out, and the last one takes `callBrowsers` out; an added one is written on, off, and taken out; `callBrowsers` is among the Meetings section's keys.
- **The change:**
  - `Settings.callBrowsers: [String: Bool]`, empty by default; its line in `examples/settings.json`. Each value is checked with `isBoolean`.
  - `CallOffer.follows` asks `browsersOn`.
  - `MeetingApps.browsers`, behind a lock: the browsers that are on, none until the settings are read; every look and `keepAccessibilityBuilt` take them from there. An added browser's name is the running app's. A `MuteButton` of a browser that is off reads nothing: no label, no title, its window closed.
  - `AppHost.reloadConfig` sets it at the start and on each change, then asks for the trees (the request at launch moves there), and on a change sends a `.tick`, so a browser that holds the microphone already is looked at, or its panel goes.
  - `SettingsModel.setBrowser(_:on:)` and `removeBrowser(_:)`.
- `make test` green. Commit `Settings: which browsers count for Google Meet; one that is off is never read`.

### Task 5: Google Meet's row opens (§8)

- **Tests first** (`BrowsersTests`): `Settings.browserTiles(installed:)`: the supported ones that are installed, in the list's order, then the added ones by name; each on or off; one that isn't installed isn't there; the others that open web pages, by name, without those shown; two copies of one app once. The closed row's hint: all on, one, none; English and Ukrainian joined by their own "and".
- **The change:**
  - `InstalledBrowsers`: the apps macOS lists for `https`, and the supported ones by bundle ID, each with the name in its `Info.plist`. Read when the row appears.
  - The row: the name with an arrow after it is a button that opens and closes it; closed, the hint ends with " · in Google Chrome, Safari and Firefox", and with " · in no browser" when none is on. The tiles are `Toggle`s with a style of their own, grey when on, as drawn (round 2, "Tiles 2"); lines of three, or of two where three have no room (`ViewThatFits`, as in the rows beside it), each filled to the edge. Add browser… is a `Menu` in the last tile. An added one's × is a button with its name for VoiceOver. "Shepit wasn't tried with Comet." under the tiles.
- `make test` green. Commit `Settings: Google Meet's row opens, its browsers are tiles`.

### Task 6: GATE: the settings, and real calls in the browsers (§10)

- Z1–Z5 in Shepit Check, and its pictures to the design reviewer; what Claude advises to fix is fixed first. Shepit Check is quit after it.
- With the author: `scripts/try.sh --calls`, Z6–Z13. If a browser misbehaves, Claude looks with Task 1's command and `meetprobe` (masked), both kept outside the repository.
- Remarks are fixed in this task.
- Afterwards: the tried build quit, `rm -rf build/home`.

### Task 7: Docs (end of the branch)

- `README.md`: the browsers in the intro of the call panel, its known limits (a mute changed in Opera's small window; an offer up to a minute late in a browser that already holds the microphone; an added browser built on WebKit), Chrome Beta, Chrome Dev and Vivaldi (its Meet name at a start by hand) to be added from now on, `callBrowsers`, the permissions paragraph.
- `docs/architecture.md`: Call offer and Meeting transcripts and names. `docs/future-ideas.md`: the task's section and its line in Next go; what is left open is written down.
- Version, release notes (Chrome Beta and Dev, and Vivaldi, among them) and `CHANGELOG.md` at the pull request step (`docs/process.md` §6).

## Open questions

- Task 1: how long a look takes in a Safari window with several hundred tabs, and whether Opera's tabs, the deepest, come within the 600 elements; seen when the look is tried.
- Task 6: whether the author uses Safari's profiles. The Task 1 reviewer believes that a window's title then begins with the profile ("Work — …"), which wouldn't read as Meet's: the offer would come by the tab, but with no mute state. In the windows seen the title was the page's alone.
- Task 6: a meeting's name with " - " in it, on a real call; and whether Opera's title is ever Meet's in its small window.

## Progress

- 2026-12-31: the spec approved by the author; this plan written; Z1–Z11 written in the two checklists.
- 2026-12-31: the plan reviewed by the critic and the improver ("What the plan review found"); Z12 and Z13 added.
- 2026-12-31: the plan approved by the author.
- 2026-12-31: Task 1 done. Tried without a call in the five open browsers, counts only: every tab with a title is seen in each, against a count of its own; a look takes 0.01–0.2 s, the first in Safari 0.6 s (315 tabs). Different from the plan: a browser says whether its windows' titles name it (Safari's, Firefox's and Opera's don't), and only then is the name cut. It is needed for "Meet - Google Chrome - Ivan", Chrome's page while loading, which reads just as a meeting called "Google Chrome - Ivan" would in Safari. Arc is taken to name itself, as until now, so "Arc - planning" in Arc is still no call. The mute button and the clock are looked for from the page itself, not from the window. Whether all tabs were read comes with Task 3, which needs it. `make test` green (979 tests).
- 2026-12-31: Task 1's review: a hanging browser could hold the tab walk past its time (fixed, with Task 3's commit); a name that ends with a full stop, on a page whose title has none, could become the number after it (now no name); a test for "Arc" inside "Architecture" with nothing added. Safari's profiles: see the open questions.
- 2026-12-31: Task 2 done. A holder's program is traced to its app on the running Canary, Chrome, Firefox and Opera; WebKit's process is in none. Different from the plan: `Settings.browsersOn` and `canBeCall` are here already, with the supported browsers.
- 2026-12-31: Task 3 done. Different from the plan: `MuteControl.tabs` gives the titles, and `MuteFollow` decides whether one is Meet's; a flag says that the button is behind. `make test` green (993 tests).
- 2026-12-31: Task 2's review: a Teams, Zoom or Slack call that takes over a Meet transcript would have let the mute state be looked for in every browser (fixed: the watch keeps the browser it had). Not fixed, for the gate: the `Info.plist` of each microphone holder's app is read now, and for an app run from Downloads or a removable disk macOS might ask about that folder.
- 2026-12-31: Task 4 done. `make test` green (997 tests).
- 2026-12-31: Task 3's review, two faults fixed: a muted Meet call whose transcript went on with a Teams or Zoom call stayed "muted" (the end of the call was told only by the panel); and Meet's small window closed, with the tab still behind, told "not muted". Also fixed: a button looked for only every 30 s after a long wait, and a browser too busy to answer taken for one without Meet's tab. Not fixed: another tab in front whose title reads as Meet's (a call left earlier) still tells "not muted" after 3 s, as before: words too many, and telling the two apart by name could lose words when a call's title changes. To see at the gate: Safari's tab groups and Opera's workspaces, which may take the tab out of the window. For the known limits: Meet unmuted by a headset's button while its tab is behind (the reviewer believes Meet can do it).
- 2026-12-31: Task 5 done. Different from the plan: three browsers read "Google Chrome, Safari, and Firefox", macOS's own way in English. `make test` green.
- 2026-12-31: Task 4's review: `call-watch` asked the default browsers and not the settings (fixed). Task 5's review and that of Task 3's fixes: an unmute could be swallowed as Meet's small window went (fixed, with a test); a press on a tile lost the keyboard's and VoiceOver's place (fixed); a title that can't be read told "not muted" (fixed). Not fixed: a second small window that takes the first one's place tells "not muted" when it goes; nobody has seen Meet do that. `make test` green (1004 tests).
- 2026-12-31: Task 6, before the gate: Z1–Z5 gone through in Shepit Check (results in the auto list). Found and fixed there (7f12dbd): a tile did nothing when VoiceOver pressed it, because of an accessibility representation of ours that macOS doesn't need; and × answered as its tile.
- 2026-12-31: the design review, taken (225b179): the tiles' and Add browser…'s edges didn't show on the card, so an off tile looked disabled; more room and a tooltip for a long added name; a browser's name isn't broken across lines in the hint; with Meet Off the hint names no browsers (not in the plan). Left for the author at the gate: the pressed tiles are grey, as they chose, while the pressed Auto, Offer or Off is blue in the window in front; "+ Add browser…" is in the text's colour, as "+ Add rule" is, and in the drawing it was in the accent colour; "· in no browser" after "Shows a panel…". `make test` green (1004 tests).
- 2026-12-31: Task 7 begun while the review ran: README and `architecture.md` (f071559); `future-ideas.md` after the gate.
- 2026-12-31: Task 6, the gate, with the author, in the build of 6a09700 (results in the manual list). The four browsers, a quick meeting in Safari, a browser switched off, Comet added during its call: as expected, against `call-watch` and the notes. In Firefox the words said on another tab were in the note because the microphone was on then; muted, they weren't. Not done, by the author's choice: a call joined again in another browser, and Slack (later). Safari's profiles weren't answered. No remarks to fix.
- 2026-12-31: Task 7 done but for the version, the release notes and the changelog, which come with the pull request.
- 2026-12-31: the end-of-branch reviews: code, everyday, Swift, security, and the quality review. Fixed: many tabs could leave no time for the mute button, so that muted words were written (all but the security review saw it); the 0.3 s Accessibility limit held for few of the reads; a browser switched off during its call left the transcript running after the call's end (Task 4 had it so on purpose; the author's words after a call matter more, and the end reads nothing in the browser); a transcript begun with Meet's tab behind saw the mute state up to 30 s after the tab was back; "Google Chrome Canary" was cut off in a window a little narrower than the default; Settings read every web app's `Info.plist` on the main thread, now only for the open row and off it; Firefox's private windows add "— Private Browsing"; a call app put into `callBrowsers` by hand stopped being that app; a meeting code from a call in a comment and three tests. `make test` green (1007 tests).
- Advised to leave (in `future-ideas.md`): a second meeting's lobby followed as Meet's small window; the offer up to a minute late for a call on another Space; collapsed tab groups, not tried. Not written there: no line in the log when a program's path can't be read (its bundle ID then decides).
- 2026-12-31: the review of those fixes: no more bugs of weight. Fixed: elements read around the meeting's name had macOS's own limit, not 0.3 s; a window that shows no Meet is no longer read past 600 elements. Left, in `future-ideas.md`: a transcript started by hand whose app the mute watch isn't told still sees the state up to 30 s late.
- 2026-12-31: the auto checks once more after the last fix (944b433), in Shepit Check: Z1, Z2, Z3 and Z5 as before, in Ukrainian and light. English, dark and Z4 weren't repeated: no text, colour or accessibility changed since.
- 2026-12-31: the author, shown the nine findings advised to leave: leave them all. Zoom's mute state counts as not checked on a call (Z9).
- 2026-12-31: the quality review once more, on the fixes, as the author asked: no blocker. Simplified, with nothing to see: one Accessibility limit for the whole process in place of seven for single elements (tried on a frozen app: 0.3 s for its window and controls too, where they had 1.5 s; it can be set before the permission is given); what a browser adds to its titles is one field, so Firefox's private windows are no special case; a look carries its window along instead of finding it again by number; the tiles have a file of their own. Left for "One rules file per call app": the app and its browser as one type. `make test` green (1007 tests). Tried on an invented Meet page in Canary, with a profile of its own: the name and the mute button are found, also among 80 tabs. Found there: Chrome tells nothing of tabs that don't fit in its row (`future-ideas.md`).
- 2026-12-31: the author said yes to the pull request; it goes out as 0.16.0. `main` had nothing new.
