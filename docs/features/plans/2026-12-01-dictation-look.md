# Dictation's new look: implementation plan

**Goal:**
- The dictation panel becomes a card like the call panel. It is drawn in SwiftUI on the system material, light or dark with macOS, and the menu bar's rhombus is its meter.
- A second style, Minimal, is a capsule with the rhombus and the time.
- Every notice has its SF Symbol, and the emoji leave the texts.
- `overlayStyle` keeps three keys: `position`, `showTimer` and `look`.

**Architecture:**
- **`ShepitCore`:**
  - `OverlayLayout` loses the hand-drawn geometry and colours. It keeps `tailText`, `formatElapsed`, `margin`, `frameSeconds`, `fftSamples` and `Rect`. `panelFrame` takes a size, and the module gains the meter's column scales: from four bands, or a wave in time.
  - `OverlayStyle` is `position`, `showTimer` and `look`: `"card"` or `"minimal"`, a string like `position`.
  - `Settings.liveDraft` says whether a draft is wanted: Live draft on and the look Card.
  - The dictation controller doesn't change: spec §6 gives all its notices one symbol, so the app sets it.
- **The app:**
  - **`OverlayPanel`** keeps its `NSPanel`. It ignores the mouse, is never key, sits at the `.statusBar` level and joins every Space.
    - Its `NSView` drawing is replaced by an `NSHostingView` with a SwiftUI view, either the card or the capsule, with the rhombus meter. The meter is drawn with `Canvas` from the menu bar icon's own bars.
    - The host is a subview of a plain content view, as in the call panel, so the window never resizes itself.
    - After every change, the panel lays the host out, then reads its size and moves the window only if that size changed.
  - **`NoticeSymbol`** (the SF Symbols) lives beside the panel.
  - **A debug command, `Shepit overlay-test [light|dark] [card|minimal]`,** shows every state from the debug build, without installing.

**Spec:** `docs/features/specs/2026-12-01-dictation-look-design.md` ("the spec"; section numbers refer to it). Approved by the author on 2026-12-01, and this plan with it. The plan review changed four of its "My calls", noted in its §10.

**Branch:** `dictation-look`. It holds the spec, its drawings and two earlier docs commits: the colleagues' ideas, and the check for new versions set aside.

## Execution notes

**A build is an install.** `scripts/build-app.sh` builds, signs and installs, and it quits the running Shepit. So nothing before the gate uses it.
- The panel is seen with `app/.build/debug/Shepit overlay-test`, after `swift build`. It runs as a process of its own and leaves the running Shepit alone. Without Accessibility, it shows on the main screen.
- After Task 2, the author looks the same way, before the settings change.
- A screenshot from the terminal needs Screen Recording, which only the author grants. Claude doesn't ask for it: the author looks with `overlay-test`.

**One gate,** in Task 5, with one install. Claude asks first, as an install may stop a running transcript.

**Test data:**
- Validation tests use dictionaries, and `SettingsModelTests` use their temporary files (`makeFile`). Nothing reads or writes `~/.config/dictation` or the databases.
- At the gate, the author's own `settings.json` loads in the new Shepit; its `overlayStyle` has only defaults. Code doesn't rewrite it. The old keys stay until the author changes a panel setting, and even then `setStyle` writes only its own key.

**Task 4 is risky:** it removes settings keys that an old file still has. Its reviewer reads `SettingsValidation.swift`, `SettingsModel.setStyle` and every test of `overlayStyle`.

**What the plan review found** (2026-12-01): checked by the critic with small SwiftUI programs.
- **`fittingSize` is stale until `layoutSubtreeIfNeeded()`.**
- **The host can't be the window's content view.** As the content view, it resizes and moves the window by itself, and that breaks Top and Center.
- **Head truncation over two lines is unusable.** `.truncationMode(.head)` on two lines cuts the second line in the middle of a word.

## Global constraints

- **No new permission, no network.**
- **The panel never takes the focus or the mouse** (spec §3). Pasting into the app you dictated into must keep working with the panel on screen.
- **What dictation does doesn't change:**
  - the controller, its states, sounds and pasting;
  - when the live draft runs under Card;
  - the panel's times: Done 1 s, a notice 2.5 s, or 5 s with a detail.
- **An old `settings.json` loads with no error.** The keys this part removes stay in the file until a panel setting is changed, and `setStyle` keeps the keys it doesn't know, as today.
- **The call panel and the menu bar icon stay as they are.** The meter reuses the icon's bars and doesn't copy them.

## Review focus

1. **The window's size** (Task 2):
   - the host is a subview of a plain content view;
   - every change (state, draft, clock, notice) ends in `refit()`, which calls `layoutSubtreeIfNeeded()` before it reads `fittingSize`;
   - the screen is kept from the first show;
   - the shadow is redrawn after a resize.
2. **The states and their timers** (Task 2):
   - the level ticker and the clock run only while recording;
   - a quick hold-tap (recording, then `.hide` within 0.3 s) leaves nothing on screen;
   - a recording that starts during the 0.15 s fade-in shows fully;
   - Minimal's missing-microphone notice never comes back after its recording ends, and never shows with Show panel off.
3. **Old files** (Task 4):
   - every one of today's 15 keys loads with no error, even with values the old rules refused;
   - `look` and `position` are validated;
   - `setStyle` writes `look` as a string.
4. **The card's text** (Task 2):
   - the longest real notice, "Text copied — allow Accessibility for Shepit to paste it", shows whole;
   - a long Ukrainian draft keeps its newest words on two lines.

## File structure

```
app/Sources/ShepitCore/OverlayLayout.swift        meter and wave scales (Task 1); panelFrame by size, old geometry out (Task 2); color out (Task 4)
app/Sources/ShepitCore/Settings.swift             look (Task 1); OverlayStyle of three keys, Settings.liveDraft (Task 4)
app/Sources/ShepitCore/SettingsValidation.swift   look (Task 1); three overlayFields, number/color/decimalString out (Task 4)
app/Sources/ShepitCore/HomeModel.swift            the draft's model only when liveDraft (Task 4)
app/Sources/Shepit/OverlayPanel.swift             SwiftUI card, capsule and meter; NoticeSymbol; OverlayTest (Task 2)
app/Sources/Shepit/MenuIcon+Image.swift           bars no longer private (Task 2)
app/Sources/Shepit/main.swift                     overlay-test (Task 2)
app/Sources/Shepit/AppHost.swift, AppHost+Meetings.swift, AppHost+Calls.swift   symbols at each message (Task 3); liveDraft, preload (Task 4)
app/Sources/Shepit/Settings/DictationPanelSections.swift   one Panel part (Task 4)
app/Tests/ShepitCoreTests/OverlayLayoutTests.swift, SettingsTests.swift, HomeModelTests.swift
app/Tests/ShepitTests/OverlayPanelTests.swift (new), SettingsModelTests.swift
docs/manual-test-checklist.md (Task 5)
examples/settings.json (Task 4)
README.md, docs/architecture.md, docs/future-ideas.md, CLAUDE.md, app/Resources/Info.plist, docs/releases/0.5.0.md   (Task 6)
```

---

### Task 1: The meter and `look` in ShepitCore (spec §4, §5, §7)

- **Tests first:**
  - **`OverlayLayoutTests`,** with one private helper that checks a list is mirrored and within a range:
    - **`meterScalesAreMirroredAndInRange`:**
      - `[0, 0, 0, 0]` gives seven 0.45s;
      - `[1, 1, 1, 1]` gives seven 1s;
      - `[2, -1, 0.5, 0]` is clamped;
      - column 3 follows band 0.
    - **`waveScalesAreMirroredInRangeAndMove`:** at several times, every scale lies between 0.55 and 1, and the middle column at t = 0 differs from the middle column at t = 0.3.
  - **`SettingsTests`:** one line in each of two tests that exist today:
    - `overlayStyleDefaultsAndCustom` reads `"look": "minimal"`;
    - `overlayStyleRejectsBadValuesAndWrongShape` gets `settings.json: "overlayStyle.look" must be one of: card, minimal` for `"big"`.

    `defaults?.overlayStyle.look == "card"` goes beside line 84.
- **The change:**
  - `OverlayStyle` gains `look: String`, with `"card"` as its default.
  - `overlayFields` gains `("look", oneOf(\.look, ["card", "minimal"]))`.
  - `OverlayLayout` gains:
    - `meterScales(_ bands: [Float]) -> [Double]`: four bands mirrored into seven columns, each `0.45 + 0.55 × level`;
    - `waveScales(at seconds: Double) -> [Double]`: a 1.2 s sine per pair, 0.15 s apart from the middle out, between 0.55 and 1.
- `make test` green. Commit `Core: the rhombus meter's scales and overlayStyle.look`.

### Task 2: The new panel, in both styles (spec §4, §5) (the author looks with `overlay-test`)

- **`MenuIcon+Image.swift`:** `bars` becomes `static let` rather than private, with a comment that the dictation panel's meter draws it too.
- **`OverlayLayout`:**
  - `panelFrame(screen:width:height:position:)` replaces `panelFrame(screen:_:position:)`, and its test changes the same way, on a screen whose y is 25.
  - These go, with their tests: `geometry`, `Geometry`, `Bars`, `barHeight`, `recordingTitle`, `pad`, `meterGap`, `minText`, `barWidth`, `barGap` and `minBar`.
  - `color` and `RGBA` stay until Task 4, as the settings' colour pickers still use them.
- **`NoticeSymbol`,** in `OverlayPanel.swift`:
  ```swift
  /// The SF Symbol beside a notice in the dictation panel (dictation look design §6).
  enum NoticeSymbol: String, CaseIterable {
      case copied = "doc.on.clipboard", reloaded = "arrow.clockwise", cleared = "trash", dictionary = "book"
      case started = "record.circle", ready = "checkmark.circle", info = "info.circle", warning = "exclamationmark.triangle"
  }
  ```
  **Test first** (`app/Tests/ShepitTests/OverlayPanelTests.swift`): `NSImage(systemSymbolName:accessibilityDescription:)` isn't nil for any case. A misspelt name would otherwise draw nothing, with no error.
- **`OverlayPanel.swift`, rewritten:**
  - **`OverlayModel: ObservableObject`,** `@MainActor`, holds:
    - **`content`:** `.recording`, `.transcribing`, `.done(String)` or `.notice(title, detail, NoticeSymbol)`;
    - **`aside`:** a notice shown over a running recording;
    - **`look` and `showTimer`;**
    - **`time`:** the clock's text, empty for a notice;
    - **`draft`;**
    - **`scales`:** the meter's.
  - **The view:**
    - `aside ?? content` decides what is drawn;
    - a notice is always the card;
    - anything else is the card or the capsule, by `look`.
  - **The card:**
    ```swift
    VStack(alignment: .leading, spacing: 6) {
        HStack(spacing: 8) { mark; Text(title).font(.headline).lineLimit(isNotice ? 3 : 1); Spacer(minLength: 8); if showsTime { time } }
        if !body.isEmpty { Text(body).foregroundStyle(.secondary).lineLimit(2) }
    }
    .padding(14).frame(width: 420, alignment: .leading)
    .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 12))
    ```
    - **The titles:** "Listening", "Transcribing…" and "Done", or the notice's text, on up to three lines so its end isn't cut.
    - **The body:** the draft (`tailText(_, 85)`, two lines at 13 pt with room to spare), the tail of the done text, or the notice's detail.
    - **No time on a notice.**
  - **The capsule:** `HStack(spacing: 7) { mark; if showTimer { time } }`, with 7 pt of padding top and bottom and 12 pt at the sides, and `.regularMaterial` in a `Capsule()`.
  - **The time:** `Text(model.time).monospacedDigit().foregroundStyle(.secondary)`.
  - **The mark:**
    - **recording:** `RhombusMeter(scales:)` in `Color(nsColor: .systemRed)`;
    - **transcribing:** a `TimelineView(.animation(paused: reduceMotion))` around `RhombusMeter(scales: waveScales(at:))`, in `.secondary`; all 1 under Reduce motion;
    - **done:** `Image(systemName: "checkmark")` in the accent colour;
    - **notice:** `Image(systemName: symbol.rawValue)` in `.secondary`.
  - **`RhombusMeter`:** a `Canvas` of 20 × 20 pt, or 18 in the capsule, scaled from the bars' 18-unit square.
    - Each bar of `MenuIcon.bars` is scaled about y = 9 by its column's scale. Its column is the index of its x among the seven.
    - Corners are 0.4.
    - The meter is hidden from VoiceOver.
  - **`OverlayPanel`** keeps its API, with the symbol added to `message`:
    - `recording(_:)`, `preview(_:)`, `transcribing()`, `done(_:)` and `hide()`;
    - `message(_:detail:symbol:)`. The symbol defaults to `.warning` until Task 3 removes the default.
  - **`ensurePanel()`** is today's, unchanged, except that its content view is a plain `NSView` with the host as a subview.
  - **`refit()`,** after every change:
    1. `host.layoutSubtreeIfNeeded()`;
    2. on the first show:
       - keep the screen (`focusedScreen()`, as today);
       - set the frame from `fittingSize` and `OverlayLayout.panelFrame`;
       - set `alphaValue = 0`, call `orderFrontRegardless`, and animate to 1 over 0.15 s, unless Reduce motion is on;
    3. later, set the frame again only when `fittingSize` changed, then `invalidateShadow()`.

    An already visible panel gets `alphaValue = 1`, so a recording that starts during a fade-in shows fully.
  - **Recording** keeps the 0.06 s level ticker, which runs `Spectrum.bands(tail, count: 4)`, `smooth` and `meterScales`. It also keeps the 1 s clock, which runs `formatElapsed` and `refit()`.
  - **Transcribing** keeps the recording's length, and Done shows it in the capsule.
  - **`hide()`** is `orderOut` at once, as today, with no fade-out.
  - **The done and notice times** are private constants in the panel: 1 and 2.5 s.
  - **A missing microphone** (spec §10): `AppHost.recordingStarted` calls `panel.recordingNotice(text)`.
    - It does nothing unless the panel's state is recording. With Show panel off, there is no recording state.
    - Under Card, it is `preview(text)`, as today.
    - Under Minimal, it sets `aside` and clears it after 2.5 s. The recording, its timers and its clock go on underneath. `transcribing()`, `done()`, `message()`, `recording()` and `hide()` each clear `aside`.
- **`Shepit overlay-test [light|dark] [card|minimal]`** (`main.swift`, and `OverlayTest` beside `OverlayPanel`) has the shape of `CallPanelTest`: `.accessory`, a list of `(name, seconds, action)` steps, and a `Task` that prints each name.
  - **Appearance:** light or dark sets `NSApp.appearance`.
  - **The look:** with one named, the tour of that look repeats until Ctrl-C. Without one, both run once.
  - **The meter** is fed a 220 Hz sine that swells and fades.
  - **The steps:**
    - a draft that grows from nothing to two lines, at the bottom;
    - the widest Ukrainian draft (a 400-character sentence);
    - transcribing, then done;
    - the Accessibility notice, and a notice with a detail;
    - Done followed by a new recording within 100 ms;
    - a hold-tap: recording, then `hide()` within 0.2 s;
    - in Minimal, the missing-microphone notice, with the recording stopped after 1 s.
- **The old drawing goes:** `OverlayView`, its `color(_:)` and `rect(_:)`.
- **Checked:**
  - `make test` green;
  - Claude runs every step of `overlay-test` and reads its output;
  - the author runs `app/.build/debug/Shepit overlay-test dark card`, and the other three, and looks. Their remarks, and the card's width (open question 2), are settled in this task.
- Commit `Shepit: the dictation panel as a card or a capsule, with the rhombus meter`.

### Task 3: Every notice with its symbol (spec §6)

- `message(_:detail:symbol:)` loses its default, so the compiler lists every call site. Each gets its symbol, and its text loses its emoji:

  | Call site | Symbol |
  |---|---|
  | `AppHost.swift:145`, Config reloaded | `.reloaded` |
  | `:284`, Statistics cleared | `.cleared` |
  | `:325`, Copied | `.copied` |
  | `:356`, Could not clear history | `.warning` |
  | `:359`, History cleared | `.cleared` |
  | `:381`, the add word dialog's error | `.warning` |
  | `:386`, `wrong → right` | `.dictionary` |
  | `:439`, Could not write history | `.warning` |
  | `:459`, the controller's notices | `.warning` (spec §6) |
  | `AppHost+Meetings.swift:24`, interrupted | `.warning` |
  | `:47`, not added | `.warning` |
  | `:97`, finishing | `.info` |
  | `:98`, not started | `.warning` |
  | `:210`, ready | `.ready` |
  | `:221`, the session's notices | `.warning` |
  | `:230`, started | `.started` |
  | `:239`, empty removed | `.info` |
  | `AppHost+Calls.swift:88`, not started | `.warning` |

- **The two silent notices** (open question 3, the author: fix them in this branch), in a commit of their own: `Controller.hotkeyDown` and `finishRecording` use the private `notify`, so their notices reach the panel. The test is one more `#expect` on `overlayEvents` in `blockedDictationDoesNotStartAndSaysWhy`, and one in the recorder-loss test.
- `make test` green. Commit `Shepit: every notice with its symbol, without emoji`.

### Task 4: The settings: one Panel part, and the draft under Minimal (spec §5, §7) (risky)

- **Tests first:**
  - **`SettingsTests`:**
    - **`overlayStyleDefaultsAndCustom`** keeps `position`, `showTimer` and `look`.
    - **`overlayStyleRejectsBadValuesAndWrongShape`:** its dictionary keeps today's old-key values, which the old rules refused (`"opacity": 5`, `"bars": 99`, `"backgroundColor": "red"`, `"doneSeconds": -1` and so on). Now the only errors are for `position`, `showTimer` and `look`, which proves the old keys are no longer read.
    - Lines 41 and 431 check `look == "card"` in place of `opacity` and `bars`.
    - **New `liveDraftNeedsTheSettingAndTheCard`.**
  - **`SettingsModelTests.aStyleChangeKeepsTheOtherStyleFields`:**
    - `setStyle("look", "minimal")` on `{"width":700,"custom":1}`;
    - the expected value is compared as `[String: Any]` key by key, as `"look"` is a string;
    - `colorsRoundTripThroughHex` goes, with `Color(hex:)`.
  - **`HomeModelTests`:** the draft's model isn't asked for with `look = "minimal"`, as when Live draft is off.
- **The change:**
  - **`OverlayStyle`** is `position`, `showTimer` and `look`, and `overlayFields` has those three. The validators `number`, `color` and `decimalString` go if nothing else uses them.
  - **`Settings.liveDraft`:**
    ```swift
    /// A draft is made and shown: Live draft is on and the panel is the card (dictation look design §5).
    public var liveDraft: Bool { livePreview && overlayStyle.look == "card" }
    ```
  - **`OverlayLayout.color` and `RGBA`** go.
  - **`DictationPanelSections`** is one Panel part:
    - Show panel;
    - Style, a segmented Card · Minimal on `styleBinding("look", \.look)`;
    - Live draft, disabled under Minimal, with the hint "Minimal shows no draft.";
    - Position, segmented;
    - Timer;
    - Preview.

    `DeferredSlider` and the `Color` hex extension go.
  - **`AppHost`:**
    - `draftWanted` uses `settings.liveDraft`;
    - the launch preload is `[.dictation] + (settings.liveDraft ? [.preview] : [])`.
  - **`HomeModel.missingModels`** uses `settings.liveDraft`.
  - **`examples/settings.json`:** `overlayStyle` is `position`, `showTimer` and `look`. Its test at `SettingsTests:418` checks that it loads.
- `make test` green. Commit `Settings: the panel's look is Card or Minimal; thirteen look keys go`.

### Task 5: GATE: the author dictates with the new panel

1. The spec's manual checks (§9) go into `docs/manual-test-checklist.md` as P1–P10, with no results, and P11 for the two notices that now show (a blocked dictation, a microphone lost mid-dictation). M18, marked ✅ although its notice never showed, goes back to open. Commit `Docs: the dictation look's manual checks`.
2. Claude asks first, then runs `scripts/install.sh`.
3. With the author, each check is marked, or moved to "Need to test later" with its reason.
4. Their remarks are fixed in this task, each with its own commit.

### Task 6: Docs and version

- **`README.md`:**
  - the `overlay` and `livePreview` lines say what Minimal does;
  - "Panel look — `overlayStyle`" has the three keys and says the old ones are ignored.
- **`docs/architecture.md`:** the panel's part: SwiftUI, the two looks, the meter from the icon's bars, `overlay-test`.
- **The old panel's texts in the docs:** README's line on "🔴 Слухаю" and "⏳ Розпізнаю…", and the checklist's N12, L14 and D2, which quote the old emoji notices.
- **`docs/future-ideas.md`:**
  - Next item 3: the panel is done;
  - the Dictations section is next;
  - "Dictation look: left open".
- **"Now" in `CLAUDE.md`.**
- **The version:** if the author agrees (open question 1), `Info.plist` says 0.5.0, with notes in `docs/releases/0.5.0.md`.
- **The end-of-branch reviews** (process §5).
- Commit `Docs: the dictation panel's new look; version 0.5.0`.

## Open questions

1. **The version** (asked at Task 6): 0.5.0 (proposed: 13 settings keys go, and dictation looks different), or 0.4.3. **Answered (2026-12-02): 0.5.0.**
2. **The card's width** (asked at Task 2's look): 420 pt, or what the author prefers after `overlay-test`.
3. **Two notices that never show** (asked before Task 3), found while planning.
   - With "Block dictation" on during a meeting, the hotkey does nothing and says nothing.
   - When the microphone is lost mid-dictation, the "audio kept" notice is lost too.

   Both go only to `host.notify`, which `AppHost` leaves empty. **Answered (2026-12-01): fixed in this branch** (Task 3).

## Progress

- 2026-12-01: the spec is approved; this plan is written and reviewed by the critic and the improver. The author approved it: "we take everything, with the most fixes", and the two silent notices are fixed here.
- 2026-12-01, Task 1: done. The reviewer found no bug; its four test gaps are fixed: the wave's period and the pairs' delay are pinned, a short list of bands counts as silence, the outer band has a value of its own, and the mirror check stops cleanly on a wrong count. `make test`: 684 tests pass.
- 2026-12-01, Task 2: done. The author ran `overlay-test`: "It looks good"; the card stays 420 pt wide (open question 2). Claude checked every step by the frames `overlay-test` prints: the card grows upwards from 48 to 70 and 86 pt with the draft, the longest notice takes three lines, the capsule is 78×32, and the missing microphone's notice doesn't come back after its recording. From the reviewer, beyond the plan: a notice's detail may take three lines, the frame is recomputed when Position changes and not only the size, the shadow is redrawn after SwiftUI draws, and a test checks that a draft or a recording notice alone never shows the panel. `overlay-test` flushes each line and prints each step's frame. `make test`: 681 tests pass.
- 2026-12-01, Task 3: done, in two commits. Every notice names its symbol and the emoji left the texts; the controller's own notices take the warning one (spec §6). The two silent notices now reach the panel; "Microphone disconnected" comes after the stop. From the reviewer: its 2.5 s would have hidden the panel while the transcription went on, so a notice that comes while transcribing is shown over it, as Minimal's missing microphone is over a recording, and the panel goes back to transcribing (`overlay-test` shows it: the capsule, the notice's card, the capsule). A test covers the lost microphone on a too-short recording. For Tasks 5 and 6: M18 back to open, a check for the two notices, the old texts in README and the checklist. `make test`: 682 tests pass.
- 2026-12-01, Task 4: done. One Panel part (Show panel, Style, Live draft, Position, Timer, Preview); `overlayStyle` keeps `position`, `showTimer` and `look`, and the validators, colour helpers and slider only the old keys used are gone. `Settings.liveDraft` decides the draft in `AppHost`, the launch preload and Home. From the reviewer: a test of an old file with all 15 keys at valid values, and going from Minimal to Card (or turning Live draft on) loads the draft's model at once rather than on the first dictation. `make test`: 682 tests pass.
- 2026-12-02, Task 5: done. Installed with the author's OK. The author went through P1–P11 with both styles: all passed, and M18 with P11; `stats.sqlite` (read-only) shows no draft requests under Minimal. A Zoom call on Offer showed the started notice; R7 (Zoom set to Off) and I3 and I7 (no `.vtt`: the author's Zoom has no cloud recording) moved to "Need to test later". The author's one question, an opacity setting, is set aside in `docs/future-ideas.md`.
- 2026-12-02, Task 6: docs and version. README (the panel, `livePreview`, `overlayStyle`'s three keys), `docs/architecture.md` (the Dictation panel part, `overlay-test`, the missing parts in the table), the checklist's old emoji texts (N1, N12, L14, D2), `docs/future-ideas.md` and CLAUDE.md. Version 0.5.0 (open question 1), with `docs/releases/0.5.0.md`. `make test`: 682 tests pass.
- 2026-12-02, end-of-branch reviews: the author picked three points. (1) "Nothing recognized" and a failed or timed-out transcription left the panel on "Transcribing…" for good, as every notice while transcribing went over it: the controller's notices now end the dictation (`endsDictation`), and only the lost microphone's is an `.aside`. (2) The app's notices during a recording go over it too, so the panel no longer vanishes while you speak. (4) The failed audio's path is shown from home (`~/…`). `overlay-test` has steps for both; a test pins the path. Left as they were: a hand edit changing the engines and Live draft at once (the models' actor takes the engines first), VoiceOver reading the panel, the panel in screen shares. P12 checks it with the author. `make test`: 683 tests pass.
- 2026-12-02, the author's thermo-nuclear review: two points picked. (1) `ControllerHost.notify` went: `AppHost`'s was empty, and the two notices this branch fixed were silent because they went only there; every notice of the controller is now an `overlay` event, and the test host collects `notes` from them. (2b) `recordingNotice` went: the missing microphone is a notice like any other, over the recording for a while in both styles and alone with Show panel off (the card showed it as the draft's first text). Left: `look` as a string like `position`, the `endsDictation` flag, the file's size (456 lines, with its tour as `CallPanel.swift` has `panel-test`). P13 checks it with the author.
