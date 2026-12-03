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

**Spec:** `docs/features/specs/2026-12-03-transcript-format-design.md` ("the spec"; section numbers refer to it). Approved by the author on 2026-12-03. While the plan was written, one rule was added to §5 and to My call 8: call lines still under `[Співрозмовники]` never join.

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
app/Sources/ShepitCore/MeetingNote.swift          LineTime, the headers, a key's date, Entry.shown (Task 1)
app/Sources/ShepitCore/Speakers.swift             header reads three shapes; setLabels keeps the time (Task 1)
app/Sources/ShepitCore/MeetingSession.swift       MeetingConfig.lineTime; write uses it (Task 1)
app/Sources/ShepitCore/MeetingStore.swift         add(note:) reads keys through MeetingNote (Task 1)
app/Sources/ShepitCore/NameImport.swift           timed through MeetingNote (Task 1); the sheet (Task 5)
app/Sources/ShepitCore/MeetingPage.swift          Row.time from Entry.shown (Task 1); paragraphs, copied (Task 3)
app/Sources/ShepitCore/Settings.swift, SettingsValidation.swift    meetingLineTime (Task 1)
app/Sources/Shepit/AppHost+Meetings.swift          the setting into MeetingConfig (Task 1)
app/Sources/Shepit/Settings/MeetingsSection.swift, SettingsModel.swift   the picker, the key (Task 1)
app/Sources/Shepit/Window/MeetingsView.swift       shown time (Task 1); paragraphs, the checkbox, Copy (Task 3)
app/Sources/Shepit/Window/MeetingsModel.swift      page with the start (Task 1); paragraphs, copyText (Task 3)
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
- **The writer:**
  - `MeetingNote.entry(label: "Me", at: at(14, 30, 5), sinceStart: 12.9, text: "hi", lineTime: …)` gives `[Me] 2026-07-31 14:30:05\nhi\n` for clock, `[Me] 2026-07-31 14:30:05 · 00:00:12\nhi\n` for both, and `[Me] 00:00:12\nhi\n` for start.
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
- **Defaults:** `Entry.init` without `shown` makes the last 8 characters of the timestamp the shown time, so the existing `==` tests hold.

`SpeakersTests`:
- `setLabels` on `[Співрозмовники] 2026-07-31 14:30:05 · 00:00:12` gives `[Person 1] 2026-07-31 14:30:05 · 00:00:12`, and on `[Співрозмовники] 00:00:12` gives `[Person 1] 00:00:12`, with CRLF kept.
- `relabel` on a note with times from the start only, with entries keyed `00:00:01`, `00:00:01` and `00:00:04`, relabels the call lines and leaves the edited ones alone, as the clock test at line 77 does.

`MeetingSessionTests` (`rig(change:)`):
- `bothStreamsReachTheNoteInTimeOrderWithLiveLabels` gets two siblings, with `lineTime = .both` and `.start`. The live body and the body after Stop carry the times from the start of the two lines, `00:00:00` and `00:00:01`, since the rig starts at 18:22:30.0.
- After Stop, `[Person 1]` keeps its time from the start, and `session.talk` keys equal what `MeetingNote.parse(r.note).entries` gives as `timestamp`.

`MeetingStoreTests`:
- `add(note:)` on a note with times from the start only, front matter `time: "10:00"`, and headers `00:00:05` and `00:02:00`:
  - starts at 10:00;
  - runs 115 s, from its start to the last header;
  - stores the keys `00:00:05` and `00:02:00`.
- With the session's `start:` it uses that start.
- Without front matter it throws `NotATranscript` (spec My call 4).
- An existing clock note is added as before.

`NameImportTests`:
- `timed` with `start` gives the same `Line`s for a clock key `2026-07-31 10:00:03` and for `00:00:03`.
- `aFileThatStartsLateIsFoundWhereItStarts` gets a sibling whose lines are keyed from the start, built with `String(format: "%02d:%02d:%02d", …)`. It lines up to the same shift.

`SettingsTests`:
- `meetingDefaults` adds `meetingLineTime == "clock"`.
- `meetingValuesAreAccepted` adds `"both"`.
- `meetingValuesAreRejected` adds `"none"`, which must be one of: clock, both, start.

`SettingsModelTests:172` lists the key.

**The change:**
- **`MeetingNote`:**
  - `public enum LineTime: String, CaseIterable, Sendable { case clock, both, start }`.
  - `entry(label:at:sinceStart:text:lineTime:calendar:)`, with `sinceStart: TimeInterval = 0` and `lineTime: LineTime = .clock`, so every existing caller is unchanged.
  - `header(label:at:sinceStart:lineTime:calendar:) -> (line: String, key: String)`, used by `entry` and by the session.
  - `elapsed(_ seconds:) -> String` formats `HH:MM:SS` after `max(0, seconds.rounded(.down))`.
  - `Entry` gets `public var shown: String`, with `init(label:timestamp:text:line:shown: String? = nil)` defaulting to `String(timestamp.suffix(8))`.
  - `parse` takes the key and the shown time from `Speakers.header`.
  - `date(key:start:calendar:)`: a clock key gives `date(_:)`; an `HH:MM:SS` key with a start gives the start plus its seconds; otherwise nil.
- **`Speakers.header(_:)`** returns `(label: String, key: String, shown: String, time: String)`, where `time` is everything after `"] "`. The one regex is `\[(.+)\] ((?<clock>\d{4}-\d{2}-\d{2} (?<hms>\d{2}:\d{2}:\d{2}))(?: · (?<both>\d{2}:\d{2}:\d{2}))?|(?<start>\d{2}:\d{2}:\d{2}))`, as a whole-line match. `setLabels` writes `"[\(name)] \(time)"`. Its other callers (`parse`) take `key` and `shown`.
- **`MeetingSession`:**
  - `MeetingConfig` gets `public var lineTime = MeetingNote.LineTime.clock`.
  - `write` makes the header once, with `MeetingNote.header(…, sinceStart: entry.wallStart.timeIntervalSince(startedAt), lineTime: config.lineTime, …)`.
  - It appends `line + "\n" + text`, through the existing escaping, by having `entry` take the header it built. It keeps the returned key as the entry's `timestamp`, and the shown time as `shown`.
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
- The author records three short meetings on the microphone alone, one with each setting. A call is better for T2, where a Person N is needed. Then they go through T1–T6.
- Claude reads the notes for the header shapes only, as counts and patterns, never the text.
- Remarks are fixed in this task.

### Task 3: Paragraphs in the window (spec §5)

**Tests first.**

`MeetingPageTests`, with a helper `timed(_ label:, _ second:, seconds:, text:)` that builds an entry and its line together. The rule goes through `MeetingPage.page(…, start:)` and its `paragraphs: [Range<Int>]`, the ranges of row indices:
- **The limits:**
  - two lines of one person 3 s apart, end to start, join;
  - 4 s apart (whole seconds in keys, so 3 is the last that joins) they don't;
  - a run that would pass 60 s from its first start to this line's end breaks before that line;
  - a run of exactly 60 s joins.
- **What breaks a paragraph:**
  - a change of person;
  - a ⚠ row;
  - an unpaired row;
  - `MeetingQueue.failedText`;
  - an entry whose text has a newline, on either side;
  - two `[Співрозмовники]` rows (the live label as `current`).
- **Timing:**
  - lines with no seconds use half a second per word, at least half a second;
  - a note with times from the start only, keys `00:00:01`, `00:00:03`…, joins as its clock twin does.
- **Giving a line away:** the middle line of three, given to another person (`current` changed), splits the paragraph into three.

`MeetingPage.copied(_ note: String, lines: [Line], start: Date) -> String`:
- a note of five entries in two paragraphs gives the first entry's header line as written, then the texts joined with one space;
- a continuation's escaped text `\- item` is unescaped where it follows;
- text before the first header, blank lines and a ⚠ line stay as they are;
- a CRLF note keeps CRLF;
- the front matter is left out, as `stripFrontMatter` does.

`MeetingsModelTests`:
- `paragraphs` is true at first, and false after it is set. A second model on the same suite reads false.
- `copyText(meeting)` gives `copied` when paragraphs are on, and the note without front matter when they are off.

**The change:**
- **`MeetingPage`:**
  - `page(people:lines:you:entries:start:)`. The one caller in `MeetingsModel` passes `meeting.start`, and tests pass a fixed date.
  - It computes `paragraphs` with a private `paragraphs(_ entries:, _ paired:, start:) -> [Range<Int>]`, which walks once. A row can continue a paragraph when it is joinable (labelled, paired, not `failedText`, no newline in its text, `current != MeetingNote.callLabel`), its `current` equals the paragraph's, `start - previousEnd <= 3` and `end - paragraphStart <= 60`.
  - Line times come from one helper shared with `NameImport.timed`: `MeetingNote.span(of: Line, start:) -> (start: TimeInterval, length: TimeInterval)?`. It gives the start from the meeting's start and the length as `max(seconds ?? words / 2, 0.5)`. `timed` is rewritten on it, so the two never drift.
  - The limits are `static let paragraphPause = 3.0, paragraphLength = 60.0`.
  - `copied` parses `note`, pairs it with `lines`, takes `paragraphs`, and drops each continuation's raw lines, from its header to the next entry. It appends `" " + text` to the last non-blank raw line before it.
- **`MeetingsModel`:**
  - `var paragraphs: Bool`, read from `defaults` key `meetingParagraphs` (missing means true) and written in `didSet`;
  - `func copyText(_ meeting: MeetingStore.Meeting) -> String?`, which reads the note and the store's lines.
- **`MeetingsView.FinishedMeeting`:**
  - **The checkbox:** `Toggle("Paragraphs", isOn: …)` sits in the caption row before Only highlighted people. The caption reads "Transcript · click a line to give it to someone else or delete it", as today.
  - **Paragraphs off:** rows as today.
  - **Paragraphs on:** a `ForEach` over `page.paragraphs`, filtered by person for Only highlighted people.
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
- **`clashes`** with a ticked rename to the name another person has now: a clash. With that other person merged away by a ticked merge: none.

**The change:**
- **`NameImport.Row`** gets `public var fileSays: String? = nil`: the file's name when the person's name now disagrees with it.
- **`Merge`** gets `ticked` in `init`, with default true.
- **`sheet`:**
  - the holder branch sets `fileSays = match.speaker` where it sets the name unticked today;
  - the merge branch drops `now == nil`. The text names the person by `now ?? key` and ends with `" (\(match.seconds) s)"`, and `ticked = now == nil`.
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
- **Task 4:** picking a line inside a flowing paragraph, or lines stacked under one caption (spec My call 6).
- **Task 7:** the version.

## Progress

- 2026-12-03: branch `transcript-format` cut from `ideas-2026-12-03`. The spec was written in three rounds with the author (8e72a3f) and approved (64c3304). This plan was written.
