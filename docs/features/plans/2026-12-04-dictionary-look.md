# The Dictionary section's new look, and the dictionary in meetings: implementation plan

**Goal:**
- The Dictionary section looks as direction A: three rounded groups, each with its count and a line that says when and where it works, a top line that says where the dictionary applies, and Add word as the main button.
- A replace rule is edited in its row, with Cancel and Save.
- `meetingDictionary` (on by default) decides whether a meeting gets the style prompt, the terms and the replace rules; the author's own drop phrases stay out of meetings.
- Settings and the README say where each part applies.

**Architecture:**
- **`ShepitCore`:**
  - `Settings.meetingDictionary`, validated as a boolean; Settings → Meetings lists the key.
  - `MeetingDictionary` (in `Dictionary.swift`), pure: from the dictionary, the style prompt and the switch, the meeting's prompt, its English prompt and the `DictionaryFile` its segments are processed with (the replace rules or none, never the user's drop phrases).
  - `DictionaryPage`, new and pure: the section as data (the top line, each group's title, count, line and hint, the rules sorted by what is heard, how many terms fit, the built-in phrases), by the switch.
- **The app:**
  - `AppHost.meetingServices` takes the prompts and the file from `MeetingDictionary` at Start; dictation's `request` and `process` don't change.
  - `DictionarySection` redrawn from `DictionaryPage`: the top bar with the arrow to Settings → Meetings, the three groups, the rule rows that open in place, the built-in phrases folded.
  - `MeetingsSection` gets the switch; the Dictation page the style prompt's hint.

**Spec:** `docs/features/specs/2026-12-04-dictionary-look-design.md` ("the spec"; section numbers refer to it). Approved by the author on 2026-12-04.

**Branch:** `dictionary-look`. It holds the spec, its drawings and the backlog commit 71d89e8 from `ideas-2026-12-04` (the transcript format merged as `v0.8.0`, Next renumbered).

## Execution notes

**Looking without installing.** `scripts/install.sh` quits the running Shepit, so nothing before Task 4 uses it. At Task 3's gate the author looks at the debug build (`swift build --package-path app`, then `app/.build/debug/Shepit`) started with `DICTATION_HOME` on a test home, as the Dictations look's gates did. The installed Shepit must be quit first, as both would take the hotkeys: Claude asks the author to quit it, since a transcript may be running.

**The test home** is made in the scratchpad: `.config/dictation/settings.json` from `examples/settings.json`, and a `dictionary.json` of made-up words: about 20 terms (Latin script, one and two words), about 20 replace rules (most Cyrillic to Latin, some with two heard forms of one word, one heard phrase of two words) and two drop phrases. Never the author's own `~/.config/dictation` or `~/.local/share/dictation`.

**Two gates:** Task 3 (the section, the switch and the hints, on the debug build) and Task 4 (the installed app, every manual check). Claude asks before quitting or installing.

**Task 1 is risky:** it changes what every meeting is recognised with. Its reviewer reads every caller of `AppHost.request`, `DictionaryRules.buildPrompt` and `DictionaryRules.process`, and `MeetingLanguage.transcribe`'s use of the request's prompts.

## Global constraints

- **No change to the format of `dictionary.json`** (spec §3).
- **Dictation doesn't change:** `AppHost.request`, `AppHost.process` and the controller stay as they are.
- **The author's `settings.json`** isn't written by code or tests. A file without `meetingDictionary` reads as on; the key is written only when the author changes the switch.
- **No dictionary words and no meeting text** in a log, a file or `stats.sqlite`.
- **No new permission, no network.**

## Review focus

1. **A meeting gets what the switch says** (Task 1): on, the same prompts as today (whisper.cpp's English parts on Auto: the terms only); off, empty prompts for every engine (WhisperKit, Apple Speech and whisper.cpp each with an empty prompt) and no replace rules; built-in drop phrases in both; the values taken at Start, not read from settings later.
2. **Dictation unchanged** (Task 1): the user's drop phrases still apply to dictation, and nothing in dictation's path reads `MeetingDictionary`.
3. **The rule row in place** (Task 3): one row open at a time; a refused rule keeps its row open with the reason; Save of an unchanged rule; a hand edit of `dictionary.json` under an open row; leaving the section or closing the window drops the row; Enter in a new rule's heard field goes on to written.
4. **The settings key** (Tasks 1 and 3): an old file without it, a wrong type, the Settings page test, and the switch writing only its own key.

## File structure

```
app/Sources/ShepitCore/Settings.swift, SettingsValidation.swift   meetingDictionary (Task 1)
app/Sources/ShepitCore/Dictionary.swift           MeetingDictionary (Task 1)
app/Sources/ShepitCore/DictionaryPage.swift       new: the section as data (Task 2)
app/Sources/Shepit/AppHost+Meetings.swift         meetingServices from MeetingDictionary (Task 1)
app/Sources/Shepit/Settings/SettingsModel.swift   the key on the Meetings page (Task 1)
app/Sources/Shepit/Window/DictionarySection.swift the new look (Task 3)
app/Sources/Shepit/Window/MainView.swift          the arrow to Settings → Meetings (Task 3)
app/Sources/Shepit/Settings/MeetingsSection.swift the switch (Task 3)
app/Sources/Shepit/Settings/SettingsSections.swift the style prompt's hint (Task 3)
app/Tests/ShepitCoreTests/SettingsTests.swift, DictionaryTests.swift, DictionaryPageTests.swift (new)
app/Tests/ShepitTests/SettingsModelTests.swift
examples/settings.json (Task 1)
docs/manual-test-checklist.md (Task 4)
README.md, docs/architecture.md, docs/future-ideas.md, app/Resources/Info.plist, docs/releases/<version>.md   (Task 5)
```

---

### Task 1: The dictionary in meetings, behind `meetingDictionary` (spec §5, §7) (risky)

- **Tests first:**
  - **`SettingsTests`:**
    - the defaults test: `meetingDictionary == true` for a file without it;
    - the meetings keys test: `"meetingDictionary": false` is read;
    - the wrong types test: `"meetingDictionary": "yes"` gives `settings.json: "meetingDictionary" must be a boolean`;
    - `realUserSettingsFileLoadsAndUnknownKeysAreIgnored`: `examples/settings.json` has the key, and it reads as `true`.
  - **`SettingsModelTests.callAndMeetingKeysAreInTheMeetingsSection`:** `meetingDictionary` after `meetingLanguage`.
  - **`DictionaryTests`**, with a dictionary of two terms, a replace rule and a user drop phrase «Дякую», and a style prompt:
    - on: `prompt == DictionaryRules.buildPrompt(style:terms:)`, `englishPrompt == DictionaryRules.buildPrompt(style: "", terms:)`, `file.replace` is the dictionary's, `file.dropPhrases` is empty;
    - off: both prompts empty, `file == .empty`;
    - `DictionaryRules.process` with the meeting's file, on and off, removes a built-in phrase («Дякую за перегляд!» at the end);
    - «Добре. Дякую за допомогу.» keeps its last sentence with the meeting's file and loses it with the whole dictionary (dictation);
    - on, a replace rule fires with the meeting's file; off, it doesn't.
- **The change:**
  - `Settings.meetingDictionary: Bool`, default `true`, and `("meetingDictionary", boolean(\.meetingDictionary))` after `meetingLanguage`'s field.
  - `SettingsModel.Section.meetings.keys` gains `"meetingDictionary"` after `"meetingLanguage"`.
  - `examples/settings.json`: `"meetingDictionary": true` after `"meetingLanguage"`.
  - `public struct MeetingDictionary: Equatable, Sendable { prompt, englishPrompt, file }` with `init(_ dictionary: DictionaryFile, style: String, on: Bool)`, in `Dictionary.swift`.
  - `AppHost.meetingServices`: `let meeting = MeetingDictionary(dictionaryStore.dictionary, style: settings.stylePrompt, on: settings.meetingDictionary)` at Start; `template.prompt = meeting.prompt`, `template.englishPrompt = meeting.englishPrompt`; segments and text processed with `meeting.file`. Its doc comment says so.
- Until Task 3, the switch is only in the file; meetings behave as today except the user's drop phrases.
- `make test` green. Commit `Meetings take the style prompt, terms and replace rules behind meetingDictionary; the user's drop phrases stay out`.

### Task 2: The section as data (spec §4, §6, §7)

- **Tests first** (`DictionaryPageTests`, new):
  - **the top line:** "Used in dictation and meetings" on; "Used in dictation. Off for meetings" off;
  - **the groups' titles and counts:** "Terms" with "15"; "Replace" with "21 rules" and "1 rule"; "Drop" with "2" (the user's phrases only); a group with nothing in it has no count;
  - **the groups' lines**, on and off, as spec §6 words them; Drop's is the same in both;
  - **the Terms hint:** names whisper.cpp, WhisperKit, Apple Speech and Parakeet and the prompt limit;
  - **the rules:** sorted by what is heard, by `localizedStandardCompare`, so «Б» comes after «а» and a capital doesn't jump ahead;
  - **how many terms fit:** `DictionaryRules.fittingTerms` with the style prompt (all of them with a short one, fewer with a long one);
  - **the built-in phrases:** `DictionaryRules.builtinDrop`, and "8 built in".
- **The change:** `public struct DictionaryPage` in `DictionaryPage.swift`: `init(dictionary: DictionaryFile, style: String, meetings: Bool)`; `place: String`; `terms`, `replace` and `drop` as `Group` (`title`, `count: String?`, `line`, `hint`); `rules: [(heard: String, written: String)]`; `fitting: Int`; `builtIn: [String]` and `builtInTitle`.
- `make test` green. Commit `Core: the Dictionary section as data, with where each part applies`.

### Task 3: GATE — the new look, the switch and the hints (spec §4–§6) (the author looks at the debug build)

- **`DictionarySection`** draws `DictionaryPage(dictionary: model.dictionary, style: model.settings.stylePrompt, meetings: model.settings.meetingDictionary)`, and takes `openMeetings: () -> Void`, which `MainView` gives as `{ navigation.openSettings(.meetings) }`.
  - **Top bar:** `info.circle` and `page.place` in `.secondary`, then a borderless `arrow.forward.circle` button with "Open Settings → Meetings" as its help and VoiceOver label (as `MeetingsSection.goToEngines`); on the right, `Button("Add word", action: actions.addWord).buttonStyle(.borderedProminent)`.
  - **Under it,** a `ScrollView` with the three groups, each its title (`.headline`, then "· count" in `.secondary`, on one baseline as Dictations' `DayTitle`), its line in `.secondary` with the hint as `.help`, and its content on a `RoundedRectangle(cornerRadius: 8)` filled with `Color(nsColor: .quaternarySystemFill)`, as Dictations' groups.
  - **Terms:** today's `Flow`, `Chip`, drag and `AddChip`, dimmed from `page.fitting`. A chip's × shows on hover or when it has the keyboard focus.
  - **Replace:** a row per `page.rules`: heard in `.secondary`, `arrow.right`, written; on hover, a pencil and a trash (borderless, with help and labels). The trash removes the rule at once. The section keeps which row is open (`@State var open: Open?`, a rule's heard phrase or `.new`), so one is open at a time; opening another drops the first.
    - **An open row:** two fields, Cancel and Save. Save, or Enter in written, calls `model.changeDictionary { try $0.setRule(heard:written:replacing:) }`; on success the row closes, and when refused it stays open with `model.lastError` under it in red. Enter in a new rule's heard field goes on to written. Cancel and Esc close it. A row whose rule is gone from the file (a hand edit) closes.
    - **Add rule,** the last row, opens `.new`.
    - `.onDisappear` closes the open row, so leaving the section or closing the window drops it.
  - **Drop:** today's chips and `AddChip`; then a `DisclosureGroup(page.builtInTitle)`, folded, with the built-in phrases as grey chips without ×.
  - `.disabled(model.dictionaryIsReadOnly)`, as now.
- **`MeetingsSection`:** after Language, `Hinted(hint: "The style prompt and terms as hints, and replace rules, from the next meeting. Your drop phrases are for dictation only") { Toggle("Use the dictionary and style prompt", isOn: model.binding("meetingDictionary", \.meetingDictionary)) }`.
- **Settings → Dictation, Style prompt:** the hint gains " Also used in meetings while Use the dictionary and style prompt is on (Settings → Meetings)".
- **The gate:** Claude makes the test home, asks the author to quit the installed Shepit, and starts the debug build on it. The author looks in light and dark, next to drawing A: the groups, a rule edited, saved, refused and cancelled, Add rule, the built-in phrases, the arrow and the switch, and a long style prompt typed in Settings → Dictation to dim terms. Their remarks are fixed in this task.
- `make test` green. Commit `Shepit: the Dictionary section's new look, and the switch for meetings`, with the author's words in Progress.

### Task 4: GATE — the installed app and the manual checks

- Ask the author, then `scripts/install.sh`. The installed app uses the author's own dictionary: Claude doesn't read its words, and reports only what the author says.
- The manual checks of spec §8 go in `docs/manual-test-checklist.md` under "Main window: Dictionary section's look", as Y1–Y8, and the author goes through them.
- **Y6, meetings:** the author starts a transcript from Home with no call, says a word one of their replace rules catches and a sentence that ends with a drop phrase they add for the check, then stops. Once with the switch on, once off. The author removes the drop phrase afterwards. Claude reads only whether the rule fired and the phrase stayed, in counts or a word, not the note.
- Remarks are fixed in this task, before the docs.

### Task 5: Docs and version (end of branch, `docs/process.md` §5)

- README, as spec §6 says: "Where it applies" in the Dictionary section, the section's description (a rule edited in its row, with Save), the `terms` row naming all four engines, and `meetingDictionary` in the settings table.
- `docs/architecture.md`: the Dictionary part (`DictionaryPage`, `MeetingDictionary`, the switch at Start), and the part's row in the table.
- `docs/future-ideas.md`: "Next" item 1; "Dictionary look: left open" with spec §10 and what the build leaves; under "Dictations and Dictionary: left open", the replace row that may drop an edit and the chip's × unseen with Full Keyboard Access crossed out.
- The version, agreed with the author (the spec proposes 0.9.0); `Info.plist` and `docs/releases/<version>.md`.
- Then the end-of-branch reviews (`docs/process.md` §5).

## Open questions

- Task 3: whether the refused rule's reason also shows in the window's top bar, as `lastError` does today, or only under the row.
- Task 3: whether a `Form` with custom sections draws the groups better than a `ScrollView`; checked at the gate.
- Task 5: the version.

## Progress

- 2026-12-04: the spec approved by the author; this plan written.
