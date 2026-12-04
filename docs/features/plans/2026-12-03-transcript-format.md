# The transcript: time on each line, paragraphs in the window, names that get corrected: implementation plan

**Goal:**
- A new note writes the time the setting asks for: the clock, both, or the time from the start.
- A finished meeting in the window reads as paragraphs.
- Import names… offers to correct names already set, and to merge named people.

**Architecture:**
- **`ShepitCore`:**
  - `MeetingNote` learns the three header shapes. It writes them, and reads each into a key, a shown time and, given the meeting's start, a date.
  - `Speakers.setLabels` keeps the time part of a header.
  - `MeetingPage` groups a page's rows into paragraphs and builds Copy's text.
  - `NameImport.sheet` marks a row whose name disagrees with the file, and offers merges of named people.
  - `Settings` gets `meetingLineTime`.
- **The app:**
  - Settings → Meetings gets a picker.
  - `MeetingsModel` gets the Paragraphs checkbox and Copy.
  - `MeetingsView` draws paragraphs, and picks a line inside one.
  - `ImportNamesSheet` shows the correction.
- **Unchanged:**
  - `meetings.sqlite`: its schema, its keys and what it stores;
  - the voices;
  - Statistics;
  - `NameImport.align`, and Apply names' one `MeetingStore.change`.

**Spec:** `docs/features/specs/2026-12-03-transcript-format-design.md` ("the spec"; section numbers refer to it). Approved by the author on 2026-12-03. Three things were added while the plan was written and reviewed:
- call lines still under `[Співрозмовники]` never join (§5, My call 8);
- an entry with no text never joins (§5);
- §4 says the time from the start is exact to the second, and can differ from the clock's second by one (the plan review).

**Branch:** `transcript-format`, cut from `ideas-2026-12-03`. It carries that branch's three docs commits, the spec and this plan.

## Execution notes

- **Test data** is made up, with the names `MeetingPageTests` and `NameImportTests` already use: Olena K., Marko D., Petro S. No note, name or text of the author's.
- **The author's data** is read only from copies, in counts:
  - `meetings.sqlite` was measured from a copy with `python3 -I` (spec §5; the script is in the session notes folder, `transcript-format-tools/runs.py`).
  - No scratch test opens the real file through `MeetingStore`: its upgrades write.
- **Three gates:** Tasks 2, 4 and 6, each in the installed app. Claude asks before every install, because `scripts/install.sh` restarts Shepit and a transcript may be running.
- **Task 1 is risky.** It changes the line every reader of a note matches. Its reviewer reads every caller of these:
  - `Speakers.header`, `setLabels` and `relabel`;
  - `MeetingNote.parse` and `pair`;
  - `MeetingStore.add(note:)`;
  - `NameImport.timed`;
  - `MeetingPage.relabelled` and `removing`.
- **Task 3 has the one uncertain piece of UI:** picking a line inside a paragraph drawn as one `Text`. If it can't be made to work, the paragraph falls back to its lines stacked under one caption (spec, My call 6), and Progress says so.

**What the plan review found** (2026-12-03, the critic and the improver), and was taken into the tasks below:
- **A wrong expectation.** `add(note:)` on a note from 10:00 with its last header at `00:02:00` runs 120 s, not 115 (both).
- **Clashes after a merge of a named person.** `Sheet.clashes` counts every name of the meeting, including the name of someone a ticked merge takes away. Until now only unnamed people were merged, so it never mattered. With named merges, ticking a rename to a name together with the merge of the person who has it would keep Apply names off. `clashes` now leaves out the people ticked merges take away (Task 5; the critic).
- **The key, by construction.**
  - `MeetingSession.write` reads back the entry it just wrote, with `MeetingNote.parse`. Its `timestamp` and `shown` then come from the same reader as every later read, so review focus 2 holds by construction.
  - `MeetingNote.header(…)` is dropped.
  - `Speakers.header` returns `(label, key, time)`, and `shown` is the time without its date.
  - The regex is a plain alternation (the improver; the critic found `header` gave no shown time).
- **The time from the start** comes from `entry.offsets.lowerBound`, which already holds it, instead of subtracting two dates (the critic).
- **Tests on every shape:**
  - The session's and Import names' tests take `@Test(arguments: MeetingNote.LineTime.allCases)`, one body for the three shapes.
  - A new parametrized `MeetingPageTests` test runs `pair`, `relabelled` and `removing` on a note of each shape: the spec's "Pairing, Give and Delete on a note of each shape" had no task.
  - The session test checks that `liveEntries` equals what `parse` gives for the written note.
  - The keyed Import names test goes through `align(_: [MeetingStore.Line], start:, _:)`, so it runs `timed` (both).
- **`page(…, start:)` defaults to nil**, so its five existing callers compile as they are (the critic).
- **Copy's join, made safe** (both). `copied` parses and slices the same string, and leaves out the front matter at the end. It appends `" " + entry.text`, which is already unescaped, before a trailing `\r`. It drops only the continuation's header and its one text line, so blank lines stay. An entry with no text never joins.
- **Paragraph tests on real boundaries.** Fractional `seconds` on the previous line give 3.0 s and 3.1 s pauses. Keys from the start cross a minute and an hour (the improver). Keys are whole seconds, so on real meetings a pause is known to about a second (the critic).
- **Task 3 starts with the UI piece**, a short spike of a paragraph whose lines are links:
  - the text keeps its colour (`.tint(.primary)`) with no underline;
  - the URL's index is read from `absoluteString`;
  - the popover opens.
  If any of these fails, the stacked lines are chosen then, not at the gate. Also: `Toggle` through `@Bindable`, `ForEach` over ranges by `\.lowerBound` (both).
- **Tests dropped as already covered:**
  - `Entry.init`'s default shown time, which the existing `==` tests prove;
  - an old clock note added as before (the improver).
- **Gate 2 doesn't wait for a call:** T1 and T3–T6 run on short microphone-only meetings. T2 needs a call and moves to "Need to test later" if none comes (the improver).

Not taken:
- **`@AppStorage` for the checkbox.** The window's models take an injected `UserDefaults` (`DictationsModel`, `StatisticsModel`), which tests can use.
- **`oneOf` over `LineTime.allCases`.** It follows the `Settings.languages` pattern.
- **A warning on renaming a voice-recognised person.** It starts unticked, and a rename can be undone by naming again, a merge by Reset.
- **Reordering so corrections come before paragraphs.** The order is the spec's My call 14.
- **The date-less shape in old notes.** A line typed as a whole `[TODO] 10:30:00` in an old note now reads as a header, as `[TODO] 2026-01-01 10:30:00` already does. It is rare, and is named under "left open" at the end of the branch.

## Global constraints

- **Old notes read as before.** Every existing test of `MeetingNoteTests`, `SpeakersTests`, `MeetingPageTests`, `MeetingStoreTests`, `MeetingSessionTests` and `NameImportTests` passes as it is, except the sheet tests that §6 changes on purpose.
- **Paragraphs write nothing:** not the note, the store, a sample or a setting. The checkbox's value goes to the window's `UserDefaults`.
- **Nothing in Import names is applied without a tick**, and Apply names stays one `MeetingStore.change`.
- **The new setting has the default `clock`.** It is validated with `oneOf`, and the author's `settings.json` is not changed.
- No network, no new permission, and no new file or folder.

## Review focus

1. **The header shapes** (Task 1):
   - every place that reads or rewrites a header accepts all three shapes and keeps the time part;
   - a label holding `] `;
   - CRLF;
   - a text line escaped by `escapeLeadingMarker`;
   - `00:00:12` as a whole header line typed in Obsidian.
2. **The key is the same everywhere** (Task 1): what `write` stores in `written` is what `parse` gives back as `timestamp`, for each line time. That way `relabel`, `talk`, `samples`, `MeetingStore.add` and `pair` still meet.
3. **The paragraph rule's edges and Copy** (Task 3): the 3 s and 60 s limits, the lines that never join, old lines without seconds, a times-from-the-start note, and Copy keeping everything but the joined headers.
4. **The sheet** (Task 5):
   - a merge of a named person is never ticked;
   - the seconds in every merge's text;
   - a row's correction and clashes when that row is merged away;
   - You.

## File structure

```
app/Sources/ShepitCore/MeetingNote.swift          LineTime, the headers, a key's date, Entry.shown (Task 1); span (Task 3)
app/Sources/ShepitCore/Speakers.swift             header reads three shapes; setLabels keeps the time (Task 1)
app/Sources/ShepitCore/MeetingSession.swift       MeetingConfig.lineTime; write uses it (Task 1)
app/Sources/ShepitCore/MeetingStore.swift         add(note:) reads keys through MeetingNote (Task 1)
app/Sources/ShepitCore/NameImport.swift           timed through MeetingNote (Task 1); timed on span (Task 3); the sheet, clashes (Task 5)
app/Sources/ShepitCore/MeetingPage.swift          Row.time from Entry.shown (Task 1); paragraphs, copied (Task 3)
app/Sources/ShepitCore/Settings.swift, SettingsValidation.swift    meetingLineTime (Task 1)
app/Sources/Shepit/AppHost+Meetings.swift          the setting into MeetingConfig (Task 1)
app/Sources/Shepit/Settings/MeetingsSection.swift, SettingsModel.swift   the picker, the key (Task 1)
app/Sources/Shepit/Window/MeetingsView.swift       shown time (Task 1); paragraphs, the checkbox, Copy (Task 3)
app/Sources/Shepit/Window/MeetingsModel.swift      page with the start, paragraphs, copyText (Task 3)
app/Sources/Shepit/Window/ImportNamesSheet.swift   the correction on a row, "matches the file" (Task 5)
app/Tests/ShepitCoreTests/  MeetingNoteTests, SpeakersTests, MeetingSessionTests, MeetingStoreTests, NameImportTests,
                            MeetingPageTests, SettingsTests
app/Tests/ShepitTests/      SettingsModelTests (Task 1), MeetingsModelTests (Task 3)
examples/settings.json (Task 1); docs/manual-test-checklist.md (Tasks 1, 3, 5)
README.md, docs/architecture.md, docs/future-ideas.md, app/Resources/Info.plist, docs/releases/<version>.md   (Task 7)
```

---

### Task 1: The time on each line (spec §4)

**Tests first.**

`MeetingNoteTests`, with its calendar (Europe/Kyiv) and `at(_:_:_:)`:
- **The writer**, one `@Test(arguments: MeetingNote.LineTime.allCases)` test:
  - `MeetingNote.entry(label: "Me", at: at(14, 30, 5), sinceStart: 12.9, text: "hi", lineTime: …)` gives `[Me] 2026-07-31 14:30:05\nhi\n` for clock, `[Me] 2026-07-31 14:30:05 · 00:00:12\nhi\n` for both, and `[Me] 00:00:12\nhi\n` for start;
  - `parse` of that string gives back the key and shown time below.
  - `sinceStart` 0 gives `00:00:00`, 3725.99 gives `01:02:05`, and a tiny negative gives `00:00:00`.
  - The old call without `sinceStart` and `lineTime` still gives today's header.
- **Reading:** a note with one header of each shape parses into:
  - keys `2026-07-31 14:30:05`, `2026-07-31 14:30:09` and `00:00:12`;
  - `shown` values `14:30:05`, `14:30:09 · 00:00:13` and `00:00:12`.
- **What is not a header:**
  - `[Me] 2026-07-31 14:30:05 · 0:00:12` (one-digit hour);
  - `[Me] 00:00:12 extra`;
  - `[Me] 14:30` (no seconds);
  - a body line `\[Me] 00:00:12`, which stays text and unescapes to `[Me] 00:00:12`. A text line written by `entry` that starts with `[` is escaped, so it never reads as a header.
- **A key's date:** `MeetingNote.date(key:start:calendar:)`:
  - a clock key gives what `date(_:)` gives;
  - `00:01:02` with a start gives the start plus 62 s;
  - `00:01:02` with no start gives nil;
  - a key of neither shape gives nil.

`SpeakersTests`:
- `setLabels` on `[Співрозмовники] 2026-07-31 14:30:05 · 00:00:12` gives `[Person 1] 2026-07-31 14:30:05 · 00:00:12`, and on `[Співрозмовники] 00:00:12` gives `[Person 1] 00:00:12`, with CRLF kept.
- `relabel` on a note with times from the start only, with entries keyed `00:00:01`, `00:00:01` and `00:00:04`, relabels the call lines and leaves the edited ones alone, as the clock test at line 77 does.

`MeetingSessionTests` (`rig(change:)`):
- `bothStreamsReachTheNoteInTimeOrderWithLiveLabels` and `stopDetectsSpeakersRelabelsAndReportsTheMeeting` take `@Test(arguments: MeetingNote.LineTime.allCases)`. Each expected header is built from the line time, so clock keeps today's strings. The two lines are at `00:00:00` and `00:00:01` from the start, since the rig starts at 18:22:30.0. After Stop, `[Person 1]` keeps its time.
- In the same tests:
  - `session.talk`'s keys equal the `timestamp`s that `MeetingNote.parse(r.note).entries` gives;
  - `session.liveEntries` equals those entries, `line` aside.

`MeetingStoreTests`:
- `add(note:)` on a note with times from the start only, front matter `time: "10:00"`, and headers `00:00:05` and `00:02:00`:
  - starts at 10:00;
  - runs 120 s, from the front matter's start to the last header, as the clock test at line 304 does;
  - stores the keys `00:00:05` and `00:02:00`.
- With the session's `start:` it uses that start.
- Without front matter it throws `NotATranscript` (spec My call 4).

`NameImportTests`:
- `timed` with `start` gives the same `Line`s for a clock key `2026-07-31 10:00:03` and for `00:00:03`.
- A new `@Test(arguments: MeetingNote.LineTime.allCases)` builds `MeetingStore.Line`s from the helper `turns`. Each is keyed by `MeetingNote.parse(MeetingNote.entry(…, lineTime:)).entries[0].timestamp`, with its seconds. They go through `align(_:start:_:)` and `timed` with a fixed start, and give the same shift and matches as `aFileThatStartsLateIsFoundWhereItStarts`.

`MeetingPageTests`, a new `@Test(arguments: MeetingNote.LineTime.allCases)`:
- a note of four entries written with `MeetingNote.entry` (two in one second), and its `Line`s keyed as `parse` reads them;
- `pair` pairs all four;
- `relabelled`, after one line is given to Person 2, changes only that header's label and keeps its time part;
- `removing` takes out exactly that entry, and the other headers stay byte for byte.

`SettingsTests`:
- `meetingDefaults` adds `meetingLineTime == "clock"`.
- `meetingValuesAreAccepted` adds `"both"`.
- `meetingValuesAreRejected` adds `"none"`, which must be one of: clock, both, start.

`SettingsModelTests:172` lists the key.

**The change:**
- **`MeetingNote`:**
  - `public enum LineTime: String, CaseIterable, Sendable { case clock, both, start }`.
  - `entry(label:at:sinceStart:text:lineTime:calendar:)`, with `sinceStart: TimeInterval = 0` and `lineTime: LineTime = .clock`, so every existing caller is unchanged. The time from the start is `String(format: "%02d:%02d:%02d", …)` of `max(0, sinceStart.rounded(.down))`.
  - `Entry` gets `public var shown: String`, with `init(label:timestamp:text:line:shown: String? = nil)` defaulting to `String(timestamp.suffix(8))`.
  - `parse` takes the key and the time from `Speakers.header`. `shown` is the time with a leading `YYYY-MM-DD ` removed.
  - `date(key:start:calendar:)`: a clock key gives `date(_:)`; an `HH:MM:SS` key with a start gives the start plus its seconds; otherwise nil.
- **`Speakers.header(_:)`** returns `(label: String, key: String, time: String)`, where `time` is everything after `"] "`. The regex is `\[(.+)\] ((\d{4}-\d{2}-\d{2} \d{2}:\d{2}:\d{2})(?: · \d{2}:\d{2}:\d{2})?|(\d{2}:\d{2}:\d{2}))` as a whole-line match, with key = group 3 ?? group 4. `setLabels` writes `"[\(name)] \(time)"`.
- **`MeetingSession`:**
  - `MeetingConfig` gets `public var lineTime = MeetingNote.LineTime.clock`.
  - `write` makes the text with `MeetingNote.entry(…, sinceStart: entry.offsets.lowerBound, lineTime: config.lineTime, …)` and appends it as today.
  - For `written`, it takes `MeetingNote.parse(text).entries[0]` with `line` set to `written.count`, in place of the separate `MeetingNote.timestamp(…)` call. The key and shown time are then what every later read gives.
  - `relabel`, `talk`, `places` and `lineSamples` need no change: they use those keys.
- **`MeetingStore.add(note:)`:** `let anchor = start ?? parsed.start`, and the times are `MeetingNote.date(key: $0.timestamp, start: anchor, calendar: calendar)`. `begin = anchor ?? first`, as today. A note with no anchor and keys from the start only finds no time and throws `NotATranscript`.
- **`NameImport.timed`:** `MeetingNote.date(key: line.place.timestamp, start: start)` in place of `date(_:)`.
- **`MeetingPage.page`:** a row's `time` is `entry.shown`, not `suffix(8)`.
- **`RunningMeeting`** in `MeetingsView` shows `entry.shown`.
- **`Settings`:**
  - `meetingLineTime: String = "clock"`, with the field, init and `defaults`;
  - `static let lineTimes: [Choice] = [("clock", "Clock (14:05:12)"), ("both", "Clock and from the start"), ("start", "From the start (00:00:12)")]`;
  - `("meetingLineTime", oneOf(\.meetingLineTime, Settings.lineTimes.map(\.value)))`.
- **`MeetingsSection` → Transcript**, after Language: `Hinted(hint: "The time in each line's header of new notes. From the start counts from Start") { ChoicePicker(title: "Time on each line", …) }`. The `.meetings` key list gets `"meetingLineTime"`.
- **`AppHost+Meetings`:** `config.lineTime = MeetingNote.LineTime(rawValue: settings.meetingLineTime) ?? .clock`.
- **`examples/settings.json`** gets `"meetingLineTime": "clock"` after `meetingLanguage`.
- **The checklist** gets a section "Main window: Transcript format" with T1–T6, the spec's time checks:
  - T1: each setting's headers;
  - T2: Person N keeps the time after Stop;
  - T3: a name given in the window keeps it;
  - T4: Import names, then Remove from list and Add notes…, on a note with times from the start only;
  - T5: the setting changed mid-meeting;
  - T6: an old note.

`make test`, the task reviewer (risky: every caller), then commit `Notes: the time on each line is a setting (clock, both, from the start)`.

### Task 2: GATE — the time in the installed app (spec §8)

- Ask the author, then run `scripts/install.sh`.
- The author records three short meetings on the microphone alone, one with each setting, and goes through T1 and T3–T6.
- T2 needs a call, for a Person N. If none comes during the gate, it moves to "Need to test later" and Task 3 starts.
- Claude reads the notes for the header shapes only, as counts and patterns, never the text.
- Remarks are fixed in this task.

### Task 3: Paragraphs in the window (spec §5)

**First, the UI spike** (not committed): a paragraph of three runs in `FinishedMeeting`, each a link. Check four things:
- the text keeps its colour (`.tint(.primary)`) with no underline;
- a click on a run gives its index, read from `url.absoluteString`, since `shepit-line:12` has no path;
- the picked run's background shows;
- the popover opens beside the paragraph.

If one fails, the paragraph is its lines stacked under one caption (spec My call 6), each row clickable as today, and Progress says so.

**Tests first.**

`MeetingPageTests`, with a helper `timed(_ label:, _ second:, seconds:, text:)` that builds an entry and its line together. The rule goes through `MeetingPage.page(…, start:)` and its `paragraphs: [Range<Int>]`, the ranges of row indices:
- **The limits:**
  - with the previous line at key second 0 with `seconds: 2.0` and the next at 5, the pause is 3.0 s, and they join;
  - with `seconds: 1.9`, the pause is 3.1 s, and they don't;
  - a run that would pass 60 s from its first start to this line's end breaks before that line;
  - a run of exactly 60 s joins.
- **What breaks a paragraph:**
  - a change of person;
  - a ⚠ row;
  - an unpaired row;
  - `MeetingQueue.failedText`;
  - an entry with no text;
  - an entry whose text has a newline, on either side;
  - two `[Співрозмовники]` rows (the live label as `current`).
- **Timing:**
  - lines with no seconds use half a second per word, at least half a second;
  - a note with times from the start only joins as its clock twin does, with keys across a minute and an hour (`00:59:59`, `01:00:01`).
- **Giving a line away:** the middle line of three, given to another person (`current` changed), splits the paragraph into three.

`MeetingPage.copied(_ note: String, lines: [Line], start: Date) -> String`:
- a note of five entries in two paragraphs gives the first entry's header line as written, then the texts joined with one space;
- a continuation's escaped text `\- item` follows unescaped, since it is `entry.text`;
- text before the first header, blank lines and a ⚠ line stay as they are;
- a CRLF note keeps CRLF on every line, the joined one included;
- a note with front matter, LF and CRLF, gives the same body as a note without it;
- the front matter is left out.

`MeetingsModelTests`:
- `paragraphs` is true at first, and false after it is set. A second model on the same suite reads false.
- `copyText(meeting)` gives `copied` when paragraphs are on, and the note without front matter when they are off.

**The change:**
- **`MeetingPage`:**
  - `page(people:lines:you:entries:start: Date? = nil)`. The caller in `MeetingsModel` passes `meeting.start`. The five existing calls in tests compile as they are.
  - It computes `paragraphs` with a private `paragraphs(_ entries:, _ paired:, start:) -> [Range<Int>]`, which walks once. A row can continue a paragraph, and a paragraph can be continued, only when the row is joinable:
    - it is labelled and paired;
    - its text is neither empty nor `failedText`;
    - its text has no newline;
    - `current != MeetingNote.callLabel`.
  - It joins when its `current` equals the paragraph's, `start - previousEnd <= 3` and `end - paragraphStart <= 60`. A row with no time (a key from the start with no start) doesn't join.
  - Line times come from one helper shared with `NameImport.timed`: `MeetingNote.span(of: Line, start:) -> (start: TimeInterval, length: TimeInterval)?`. It gives the start from the meeting's start and the length as `max(seconds ?? words / 2, 0.5)`. `timed` is rewritten on it, so the two never drift.
  - The limits are `static let paragraphPause = 3.0, paragraphLength = 60.0`.
  - `copied` works on one string:
    - it splits `note` into lines as `parse` counts them;
    - it takes `paragraphs` from `parse(note)` and `lines`;
    - for each continuation, it drops its header line and its one non-blank text line, and appends `" " + entry.text` to the previous kept text line, before that line's `\r` if it has one;
    - last, it removes the front matter: the lines up to the second `---`, CRLF or not.
- **`MeetingsModel`:**
  - `var paragraphs: Bool`, read from `defaults` key `meetingParagraphs` (missing means true) and written in `didSet`;
  - `func copyText(_ meeting: MeetingStore.Meeting) -> String?`, which reads the note and the store's lines.
- **`MeetingsView.FinishedMeeting`:**
  - **The checkbox:** `Toggle("Paragraphs", isOn: $model.paragraphs)` through `@Bindable var model`, in the caption row before Only highlighted people. The caption reads "Transcript · click a line to give it to someone else or delete it", as today.
  - **Paragraphs off:** rows as today.
  - **Paragraphs on:** a `ForEach(…, id: \.lowerBound)` over `page.paragraphs`, filtered by person for Only highlighted people.
    - A paragraph of one row is today's row.
    - A paragraph of several rows draws one caption, the first row's name and shown time, then one `Text(AttributedString)`. Each row's text is a run with `.link = URL(string: "shepit-line:\(index)")` and a space between runs.
    - `.environment(\.openURL, OpenURLAction { giving = index from the URL; return .handled })` picks the line, `.tint(.primary)` keeps the text's colour, and the picked run gets the accent's 15% background.
  - **The popover** is today's, moved into a function `givePopover(row:index:)` and anchored to the paragraph. Its title is "Give this line (\(row.time)) to".
  - **Copy** calls `model.copyText`.
- **The checklist:** T7–T12, the spec's paragraph checks:
  - T7: paragraphs and where they break;
  - T8: picking and giving a line inside one;
  - T9: off, and remembered after a restart;
  - T10: Copy on and off;
  - T11: an old meeting from before Voices;
  - T12: the live transcript.

`make test`, the task reviewer, then commit `Meetings: one person's lines read as paragraphs in the window`.

### Task 4: GATE — paragraphs in the installed app

- Ask, then install.
- The author goes through T7–T12 on their own meetings.
- If picking a line inside a paragraph doesn't feel right, the stacked fallback is decided here.
- Remarks are fixed in this task.

### Task 5: Import names that corrects (spec §6)

**Tests first,** in `NameImportSheetTests`:
- **`eachRowIsTickedOnlyForSomeoneWithNoName`:**
  - Person 3 (Marko, matched to Marko D.) gets `fileSays: "Marko D."`, still unticked;
  - Person 2 (OLENA K., matching) keeps `alreadyNamed`, with `fileSays` nil;
  - Person 1, with no name, has `fileSays` nil.
- **`aSpeakerMatchedTwice…`:**
  - the texts gain their seconds: `Merge Person 1 into you: that's you in the file (20 s)`, `Merge Person 3 into Olena: both are Olena K. in the file (30 s)`;
  - Person 5 (Marko), tied with Person 4 on Petro S., is offered `Merge(person: "Person 5", into: "Person 4", text: "Merge Marko into Person 4: both are Petro S. in the file (40 s)", ticked: false)`.
- **New test:** a named person who is you in the file gets `Merge Marko into you: that's you in the file (25 s)`, unticked.
- **`applyTakes…`:** an unticked merge of a named person is not in `changes` until it is ticked. Once ticked, it goes first, and that person's row name is dropped (`gone`).
- **`clashes`** with a ticked rename to the name another person has now: a clash. With that other person merged away by a ticked merge: none. Unticking the merge brings the clash back.

**The change:**
- **`NameImport.Row`** gets `public var fileSays: String? = nil`: the file's name when the person's name now disagrees with it.
- **`Merge`** gets `ticked` in `init`, with default true.
- **`sheet`:**
  - the holder branch sets `fileSays = match.speaker` where it sets the name unticked today;
  - the merge branch drops `now == nil`. The text names the person by `now ?? key` and ends with `" (\(match.seconds) s)"`, and `ticked = now == nil`.
- **`Sheet.clashes`** leaves out of `names` the people that ticked merges take away, as `typed` already does.
- **`ImportNamesSheet.personRow`:**
  - "already named" becomes "matches the file";
  - a row with `fileSays` shows `Image(systemName: "arrow.right")` between the label and the field, and under the field the caption `Named \(label) here; the file says \(fileSays).` in `.secondary`. The clash caption keeps its place.
- **The checklist:**
  - I15: a name that disagrees;
  - I16: a merge of named people;
  - I17: "matches the file" and Apply off;
  - I5 is marked "replaced by I15".

`make test`, the task reviewer, then commit `Import names: offers corrections to names already set and merges of named people`.

### Task 6: GATE — corrections in the installed app

- Ask, then install.
- The author takes a meeting that has its `.vtt` or Meet `.txt`:
  - names one person wrongly on purpose and checks I15 (then fixes it by Apply names);
  - names two people as two names of one speaker and checks I16;
  - checks I17 on a meeting named as its file says.
- Claude reports only counts.
- Remarks are fixed in this task.

### Task 7: Docs and version (end of branch, `docs/process.md` §5)

- **README:**
  - the settings table gets `meetingLineTime`;
  - the note example gets a sentence on the three shapes;
  - "Edit the note freely…" says the time part of a header is kept;
  - the Meetings window part gets paragraphs, the checkbox and Copy;
  - the Import names… paragraph gets the corrections.
- **`docs/architecture.md`:** the meeting note's header shapes and key, paragraphs in `MeetingPage`, and the sheet's corrections.
- **`docs/future-ideas.md`:**
  - "Next" item 1 done;
  - a new "Transcript format: left open" (Obsidian still shows lines; no "none"; ⚠ lines on the clock; what the gates leave).
- **The version**, agreed with the author: `Info.plist` and `docs/releases/<version>.md`.
- Then the end-of-branch reviews (`docs/process.md` §5).

## Open questions

- **Task 2:** whether the author has a call to hand for T2, or T2 waits for the next one ("Need to test later").
- ~~**Task 4:** picking a line inside a flowing paragraph, or lines stacked under one caption~~: neither; a paragraph's lines are not picked (spec §2, round 5).
- ~~**Task 7:** the version~~: 0.8.0 (the author, 2026-12-04).

## Progress

- 2026-12-03: branch `transcript-format` cut from `ideas-2026-12-03`. The spec was written in three rounds with the author (8e72a3f) and approved (64c3304). This plan was written (c68a9fb) and reviewed by the critic and the improver (see "What the plan review found").
- 2026-12-04: the author asked why 60 s if paragraphs are only in the window, and kept 3 s and 60 s after the counts (spec §2, round 4; 1b49c19).
- 2026-12-04, Task 1 done. The setting `meetingLineTime` (Settings → Meetings → Transcript, "Time on each line") makes new notes write the clock, both, or the time from the start. Every reader takes the three shapes, `setLabels` keeps the time part, and the window shows a line's time without the date. `make test` green, 738 tests.
  - Came out differently from the plan: the session's written text is now the note's own read-back (one line, escapes removed), so the live window shows what the finished one will. A name that breaks the header (a line break in it) keeps today's clock entry instead of crashing.
  - The task reviewer found no bug. Taken: the fallback takes the first labelled entry; tests for a label holding `] `, a note mixing the shapes with a bare `00:00:20` line, and a name that breaks the header.
  - Left: a note with times from the start only, added again without the session (Add notes…, recovery), counts from the front matter's minute, as a clock note's start already did (the spec accepts it; Import names' search absorbs it). A whole line `[x] 12:30:45` typed in a note now reads as a header ("left open" at the end).
- 2026-12-04, Task 2: installed (c33f266). The author set Clock and from the start, then put the time checks off to go on with paragraphs; T1–T6 are in "Need to test later" (no note had been recorded with the new setting yet; T2 needs a call). Next: Task 3.
- 2026-12-04, Task 3 done. With Paragraphs on (the transcript's caption row, on by default, remembered in the window's `UserDefaults`), a finished meeting reads one person's neighbouring lines as one paragraph, at most 3 s apart and 60 s long. A click on a line inside picks it for Give and Delete, and Copy follows the checkbox. The note, the store and the live transcript are unchanged. `make test` green, 748 tests.
  - The UI spike: a paragraph of link runs rendered with `ImageRenderer`, in light and dark. With `.tint(.primary)` the text keeps its colour, has no underline, and the picked run's background shows, so the flowing paragraph stays (spec My call 6). A click on a run, and the popover, are seen at the gate.
  - The task reviewer found no data bug. Taken:
    - the paragraph's popover keeps its line while it closes (`picked`), so its content doesn't empty;
    - a line that starts before its run widens the run from the front, so the 60 s hold for an edited note;
    - Copy gives nothing when the store can't be read, rather than text without paragraphs;
    - tests for these, a blank line before an entry's text, no store lines, and an unclosed front matter.
  - Left:
    - Copy with Paragraphs off removes the front matter as today, which misses a CRLF one; with Paragraphs on it is removed either way.
    - The popover's arrow points at the paragraph's middle, not at the picked line (to judge at the gate).
- 2026-12-04, Task 4: installed (34c792c). The author's remarks (spec §2, round 5):
  - Giving one line out of a paragraph "is somehow wrong": a paragraph of several lines now gives nothing. A click shades it and opens a hint to untick the checkbox; a line alone in its row is given as before. The link runs, the picked line and the time in the popover's title are gone, and with them the arrow question.
  - "Paragraphs" is renamed "Join lines", with a tooltip that only the window joins them. The internal names and the window's `UserDefaults` key keep "paragraphs".
  - Two ideas went to `future-ideas.md` (Next 15 and 16): a main language with another for one meeting, and Shepit in English or Ukrainian.
  - T7 and T9–T12 got no remark and aren't marked; they are checked again, with T8 as changed, at the Task 6 install.
- 2026-12-04, Task 4 fix committed (04beb3e), `make test` green, 748 tests.
- 2026-12-04, Task 5 done. Import names… now:
  - offers the file's name to a person named otherwise, unticked, as "name now → field" with "Named … here; the file says …";
  - reads "matches the file" for a name that agrees;
  - offers a named person as a merge into the speaker's holder, unticked, and gives every merge its seconds.
  A ticked merge also lifts a clash with the merged person's old name. `make test` green, 750 tests.
  - The task reviewer found no bug. Taken: one `gone` for the ticked merges, and tests for a named person merged into a named holder and for a name typed for someone merged away.
  - Checked with it: a named person merged away keeps a `people` row with no lines, as the window's Merge into already leaves one, and People counts a meeting only through lines (`speaks`), so that meeting leaves the person's list.
  - Left: when a person is named exactly as the speaker another person holds, the holder's row shows the clash until that person's merge is ticked; the red caption doesn't point at the merge.
- 2026-12-04, Task 6: installed (029d7c1), with the Task 4 fix; the author checks T7–T12 again and I15–I17.
- 2026-12-04, Task 6: the author: "everything works, all good"; T7–T12 and I15–I17 pass. Remarks, fixed here:
  - "Join lines" stays ("it explains more or less"), with a hover that says what it means. It already had one; its text now names the pause and the minute.
  - Time on each line: Clock and from the start moves to the end and gets its example, "(14:05:12 · 00:00:12)", as the others have.
  Committed as 6133921, `make test` green.
- 2026-12-04, Task 7: README, `docs/architecture.md` and `future-ideas.md` ("Transcript format: left open") (246eda9); the version 0.8.0, the author's choice, with `docs/releases/0.8.0.md`. Next: the end-of-branch reviews.
- 2026-12-04, the end-of-branch reviews: no bug that loses data or breaks an old note, setting or database. The author picked:
  - README no longer says every meeting's exact start is kept: a note added with Add notes… or recovered after a crash has only the front matter's minute.
  - Ticking or unticking Join lines closes an open popover, so a paragraph's hint can't turn into a row's Give.
  - Left, as Claude advised: a hand-typed `[word] HH:MM:SS` line read as a header ("left open"); a start-form note without front matter refused by Add notes… (spec My call 4); the pause from whole seconds; a text starting with `⚠` empty in the live window; a header time that is infinite (offsets come from the audio and are finite).
- 2026-12-04, after the reviews, the author:
  - Only highlighted people stayed ticked (greyed) after the last highlight was removed; it was so on `main` too. It now unticks when nobody is highlighted, so the next highlight doesn't hide the others at once.
  - Join lines and Only highlighted people move to the row with Reset people, so the transcript's caption row holds only its caption.
- 2026-12-04, installed (a31dc1b): the author: "everything is fine", but Join lines still showed no hover, and Only highlighted people should have one too. A `Toggle`'s checkbox is an AppKit button over SwiftUI's view, so its `.help` never showed; both are now `HintedCheckbox` (Controls.swift), an `NSButton` checkbox with its own tooltip, which shows when it is greyed too. Checked offscreen: the tooltip is on the button, `.disabled` reaches it, a click sets the value.
- 2026-12-04, the thermo-nuclear review (no file past 1,000 lines, no structural regression). The author picked all six cleanups:
  - The transcript has one `ForEach` over runs: with Join lines off every row is a run of its own.
  - Copy always goes through `MeetingPage.copied`, with no lines when Join lines is off; it takes the front matter's end from `parse` (`Parsed.body`). `stripFrontMatter` is gone, and with it the CRLF front matter Copy kept (removed from "left open").
  - `Speakers.header` gives the time the window shows, so `parse` needs no second pattern.
  - Your name is written on one line: `Settings.myName` folds it as the headers do, so you are the same person in the note and in the store, and `entry` writes any label on one line. Before, a line break in `meetingMyName` broke the header.
  - `span` moves to `MeetingStore.Line.span(start:)`.
  - The window's Join lines is `joinLines`, kept under `meetingJoinLines` (the old key never shipped).
  - Kept, as Claude advised: `meetingLineTime` as a String with `oneOf`, `HintedCheckbox`, and the session reading each line back with `parse`.
