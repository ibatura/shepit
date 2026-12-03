# Import names from a Google Meet transcript: implementation plan

**Goal:** Import names… reads the `.txt` that the Chrome extension Meet Caption Saver saves of a Meet call, as well as a Teams or Zoom `.vtt`, and offers the names in the same sheet.

**Architecture:**
- **`ShepitCore`:** `SpeakerTranscript.cues(_:)` tells the two layouts apart by the text. A file that starts with `WEBVTT` is read as today; any other goes to a new Meet reader. Both give the same `Cue`s (start, end, speaker). `Problem.notWebVTT` becomes one error for a file of neither layout, with the spec's message.
- **The app:** the file picker takes `.vtt` and `.txt`; its message and the button's hint name Meet.
- **Unchanged:** `NameImport` (lining up, matching, the sheet, what Apply changes) but for where its length guard sits, `ImportNamesSheet`, `MeetingsModel.applyNames`, the store.

**Spec:** `docs/features/specs/2026-12-03-meet-import-names-design.md` ("the spec"; section numbers refer to it). Approved by the author on 2026-12-03. It builds on `2026-11-20-import-names-design.md` ("the `.vtt` spec").

**Branch:** `meet-import-names`, cut from `main` at `v0.6.0`. It holds the merge dates of the last two parts and the spec.

## Execution notes

- **Test data:** Meet lines in tests are made up (the names of `NameImportTests`: Olena K., Marko D.…); no name, time or text from the author's file.
- **The author's sample** stays in Downloads and is never copied into the repository or the scratchpad. It was measured read-only with `python3 -I` scripts, in counts only (spec §5; the scripts are in the session notes folder, `meet-import-names-tools/`). In the app it is read only at Task 2's gate.
- **No scratch test on the author's `meetings.sqlite`:** opening it through `MeetingStore` can run its upgrades, which write. The Python script already settled the numbers; the gate checks the app on the real meeting.
- **One gate:** Task 2, the installed app with the sample. Claude asks before installing. Task 1 holds the whole change, so the gate is a look only.
- **Task 1 is risky in one place:** any plain-text file can now be picked, and the reader must refuse it cheaply. Its reviewer reads `NameImport.align` and `owners`, which the cues go to.

**What the plan review found** (2026-12-03), and was taken into the tasks below:
- **A text file could take all the memory.** `align` makes an array with an entry per second of the file before it checks the file's length (`maxFileSeconds`, 6 hours). A `.txt` log with `[HH:MM:SS] name: text` lines out of order would add a day at each jump back, reach billions of seconds, and Shepit would be killed. The guard moves before the arrays (the critic). This is the one change to `NameImport`; it also covers a `.vtt` with a broken time far out.
- **A BOM hid the first line.** `\s` doesn't match U+FEFF, so a BOM before the first cue would drop it and move every start; the BOM is stripped before the split, and the test puts it right before the first cue (both).
- **The tests pin exact cues.** One layout test with exact inputs and outputs, a midnight test with a third line after midnight (a reader that adds a day only once would pass two lines), the exact-half boundary, a header before the first cue, and times out of range (`[25:00:00]`) skipped. The Meet file built from `NameImportTests`' turns must equal its `cues` exactly, as a wrong end would still line up (both).
- **The order:** the picker and the texts go into Task 1, so the gate comes one review sooner; the existing helpers `seconds(_:)` and `cues(_:from:)` are reused (the improver).
- Not taken: a size limit before reading a file (a mis-picked large `.txt` is read off the main thread and refused; noted under "left open"); checking the extension after the pick (`.txt` lets the picker show `.md` and other plain text, which the reader refuses with the spec's message); another message for a `.vtt` without `WEBVTT` (rare, and the message still says what Shepit reads).

## Global constraints

- **The `.vtt` reading doesn't change:** every existing `SpeakerTranscriptTests` case passes as it is, except the renamed error.
- **Nothing of the file is kept** (the `.vtt` spec §8): the Meet reader counts a line's words and drops its text; the path and text are not stored or logged; the notice names only the file.
- **The sheet and Apply names are not touched;** `NameImport` changes only where its length guard sits.
- No network, no new permission, no new setting.

## Review focus

1. **The Meet reader's edges** (Task 1): a colon later in the text, `]` in the text, a line with a time but no `: `, blank lines, a BOM and CRLF, a one-digit hour, times out of range, the passage of midnight more than once, the "half the non-empty lines" rule on a file with a few cues among other text.
2. **Any text file is refused cheaply** (Task 1): a long log with times out of order, a `.vtt` without `WEBVTT`, a Markdown note; a `.txt` that happens to start with `WEBVTT` is read as a `.vtt`.
3. **Privacy** (Task 1): the text never leaves the reader; nothing new is logged.

## File structure

```
app/Sources/ShepitCore/SpeakerTranscript.swift            the Meet reader, one error for neither layout (Task 1)
app/Tests/ShepitCoreTests/SpeakerTranscriptTests.swift    Meet lines; the renamed error (Task 1)
app/Sources/ShepitCore/NameImport.swift                   the length guard before the per-second arrays (Task 1)
app/Tests/ShepitCoreTests/NameImportTests.swift           a made-up Meet file lined up with a meeting; a cue far out (Task 1)
app/Tests/ShepitTests/MeetingsModelTests.swift            the new message (Task 1)
app/Sources/Shepit/Window/MeetingsModel.swift             the picker takes .vtt and .txt, its message (Task 1)
app/Sources/Shepit/Window/MeetingsView.swift              the button's hint (Task 1)
docs/manual-test-checklist.md                             I11–I14 (Task 1), results (Task 2)
README.md, docs/architecture.md, docs/future-ideas.md, app/Resources/Info.plist, docs/releases/<version>.md   (Task 3)
```

---

### Task 1: Read a Meet Caption Saver .txt, and the picker takes it (spec §4, §6, §7)

The whole feature in one commit, so the author sees it after one review.

- **Tests first** in `SpeakerTranscriptTests`, for `SpeakerTranscript.cues(_:)`. All values are multiples of 0.5, so `==` is exact.
  - **One test for the layout:** the input `"\u{FEFF}[9:05:00] Olena K.: one two three\r\n\r\nMeet Caption Saver\r\n[9:05:31] Marko D. (Guest): the plan: first [draft]\r\n[9:05:40] no colon here\r\n[25:00:00] Olena K.: out of range\r\n[9:05:41] Olena K.: ok\r\n"` gives exactly `Cue(start: 0, end: 1.5, speaker: "Olena K.")`, `Cue(start: 31, end: 33, speaker: "Marko D. (Guest)")`, `Cue(start: 41, end: 41.5, speaker: "Olena K.")`. It covers the BOM right before the first cue, CRLF, a blank line, a header line, a line with no `: ` and a time out of range skipped, a one-digit hour, the speaker ending at the first `: `, `]` in the text, and the end from the text's words (at least half a second). Six non-empty lines and three cues: exactly half, which passes.
  - **Midnight, and a header first:** `"Meet Caption Saver\n[23:59:50] Olena K.: a\n[00:00:10] Marko D.: b\n[00:00:40] Olena K.: c\n"` gives starts 0, 20 and 50: the origin is the first cue, and the day added at midnight stays for the lines after it.
  - **Refused:** the existing test at lines 66–70 takes `notATranscript` for `notWebVTT` (the empty file, and a `.vtt` body without `WEBVTT`) and the new message, "Shepit reads the .vtt that Teams and Zoom save and the .txt that Meet Caption Saver saves; this file is neither."; one more case, `"[10:00:00] Olena K.: hi\nhello\nworld\n"` (one cue in three lines).
  - The other `.vtt` cases stay as they are; `noSpeakers` stays for a WebVTT file with too few names.
- **Test first** in `NameImportTests`, with its helpers: `first = turns.first { $0.start >= 900 }!.start`; the text has one line per turn from `first` on, `String(format: "[%d:%02d:%02d] ", …)` of 10:00:00 plus its start, the speaker, `": "`, and `Int(length * 2)` words `"w"`. Turns are whole seconds, so `#expect(try SpeakerTranscript.cues(text) == cues(turns, from: first))`; then `NameImport.align(lines(turns), thoseCues)` has `shift == Int(first)` and the four people matched with share 1.
- **The change** in `SpeakerTranscript.swift`:
  - Strip a BOM once, before the split: `text.trimmingPrefix("\u{FEFF}")` (U+FEFF is not whitespace for `\s`, so a BOM left on a first cue line would lose it). `split` never gives an empty array, so the `guard let first` becomes `guard lines[0].hasPrefix("WEBVTT") else { return try meet(lines) }`, and the WebVTT loop below stays where it is.
  - A private `meet(_ lines: [String]) throws -> [Cue]`:
    - one regex, `/^\s*\[((?:[01]?\d|2[0-3]):[0-5]\d:[0-5]\d)\]\s+(.+?): (.*)$/`; a line that doesn't match is skipped, and so is a name that is empty once trimmed of `.whitespaces`;
    - the clock from the existing `seconds(_:)`;
    - midnight and the origin, with `day` kept from line to line and compared in adjusted time: `var time = clock + day; if let last, time < last - 43_200 { day += 86_400; time += 86_400 }; last = time; origin = origin ?? time`; start `time - origin`;
    - end: start plus `max(Double(words) / 2, 0.5)`, words `text.split(whereSeparator: \.isWhitespace).count`; the text goes no further;
    - refused unless `!cues.isEmpty && cues.count * 2 >= nonEmpty`, `nonEmpty` the lines not all whitespace: the WebVTT rule's `>=`.
  - `Problem.notWebVTT` is renamed `notATranscript`, with the new message. The type's doc comment names Meet.
- **The length guard in `NameImport.align`:** test first in `NameImportTests`, a cue at 10¹² s is refused with `NotLinedUp` (today it would make the array first and crash). Then the guard on the file's last second (`cues.map(\.end).max()` against `maxFileSeconds`) moves before the two `owners` arrays are made; the guard on empty owners stays where it is.
- **The app:**
  - `MeetingsModel.choose` takes `types: [String] = ["md"]` and sets `allowedContentTypes = types.map { .init(filenameExtension: $0)! }`; the other two callers pass nothing. Import names… passes `types: ["vtt", "txt"]` with the message "Choose the transcript Teams, Zoom or Google Meet saved of this meeting"; the doc comment of `importNames` names Meet.
  - `MeetingsView`'s hint: "Name the people from the transcript Teams or Zoom (.vtt) or Meet Caption Saver (.txt) saved of this call".
  - `MeetingsModelTests.importNamesOpensTheSheetOrSaysWhyNot` expects the new message. No model test for a `.txt`: `importNames(from:)` doesn't look at the extension, and the reader is tested in ShepitCore.
- **The checklist:** I11–I14 under "Main window: Import names", with the spec's §8 texts; the section's first line names the Meet `.txt` too, and I8 says "no file name and no `Downloads/` path" for any file, not a new row.
- `make test`, the task reviewer, commit `Shepit: Import names… reads a Meet Caption Saver .txt`.

### Task 2: GATE — the sample in the installed app (spec §8)

- Ask the author, then `scripts/install.sh`. The author goes through I11–I13 and I8 with the sample; Claude reports only counts.
- I14 waits for a Meet call where the author speaks ("Need to test later" if it can't be done now).
- Remarks are fixed in this task.

### Task 3: Docs and version (end of branch, `docs/process.md` §5)

- README: the Import names… paragraph (line 146) names Meet and Meet Caption Saver.
- `docs/architecture.md`, "Import names" (line 107: "reads a Teams or Zoom `.vtt`"): it also reads a Meet `.txt`, and `SpeakerTranscript` reads both layouts.
- `docs/future-ideas.md`: "Next" item 4; under "Import names: left open" the Meet item crossed out; a new "Meet import names: left open" (a Meet file of a few minutes may be refused; how the extension names the author, until I14; other Meet layouts; no size limit before a picked file is read; the picker also shows other plain-text files).
- The version, agreed with the author; `Info.plist` and `docs/releases/<version>.md`.
- Then the end-of-branch reviews (`docs/process.md` §5).

## Open questions

- Task 2: whether I14 can be done on this branch or goes to "Need to test later".
- ~~Task 3: the version~~: 0.7.0 (the author, 2026-12-03).

## Progress

- 2026-12-03: the merge dates of the last two parts committed (9e0809c); the spec written, round 1 answered and approved by the author (33fb369); this plan written (91327a3) and reviewed by the critic and the improver (see "What the plan review found").
- 2026-12-03, Task 1 done. `SpeakerTranscript` reads a Meet Caption Saver `.txt` beside a `.vtt`, the picker takes both, and `NameImport.align` checks the file's length before its per-second arrays; `make test` green, 726 tests. The task reviewer found no bug; it ran empty, whitespace-only and BOM-only files, a tab after `]`, `[7:5:00]`, names with `: `, Unicode and U+2028, and a 200,000-line file going back and forth over midnight (refused before any array). Taken: the name must start with a non-space, as `\s+(.+?): ` backtracked quadratically on a long run of spaces (32 s at 16,000 spaces; now 0.04 s at 200,000); tests that fail if the half-second floor, the 12-hour threshold, a second midnight or the trimming of a name were wrong; `origin` set once and `count(where:)`. Not taken: a limit on the number of speakers (a log with thousands of names is slow in `align`, as a `.vtt` would be; for "left open" with the size limit). As planned, a `.vtt` whose `WEBVTT` isn't on the first line now gets the new message.
- 2026-12-03, Task 2 done. Installed (`64de8a9`; built as `b9c08b3` before the history was rewritten for the masking, the same code); the author on the sample: "everything works". I11–I13 passed; afterwards all 5 people of the Meet meeting belong to a named person (1 before, by voice). I8 for a `.txt`, read-only: no file name and no `Downloads/` path in the three databases, the JSON files, Shepit's preferences, the 102 notes or the last hour of Shepit's log. I14 went to "Need to test later": it needs a Meet call where the author speaks. Next: Task 3, the docs and the version.
- 2026-12-03, Task 3 done. README, `docs/architecture.md` (the Import names part, and the part's row), `docs/future-ideas.md` ("Next" items 1 and 4, the Meet item under "Import names: left open" crossed out, "Meet import names: left open"); version 0.7.0, agreed with the author (first 0.6.1, then 0.7.0), and `docs/releases/0.7.0.md`. Next: the end-of-branch reviews.
- 2026-12-03, the end-of-branch reviews. The code reviewer found no bug, four low points; the security reviewer nothing above low, three points and the call's metadata in the docs. The author picked four, fixed: the release note no longer promises more than the code does; the Import names write-up under "New ideas" names the Meet `.txt`; a file over 10 MB is refused before it is read (`SpeakerTranscript.cues(contentsOf:)`, with a test on a sparse file; `resourceValues` was dropped, as a URL keeps the size it read first); the call's time of day and date are masked in the spec, the checklist and the architecture (`[HH:MM:SS]`), and the made-up Meet file in the tests starts at 10:00. Left, in "Meet import names: left open": an empty caption with no space after its colon is skipped; many lines or speakers under 10 MB are slow; a name has no length limit. `make test` green, 727 tests. Next: the author's `/thermo-nuclear-code-quality-review`.
- 2026-12-03, the branch's history rewritten before its first push (the author's yes): the same ten commits with the call's time of day and date masked in each, as the last one masks them in the files; the final tree is the same byte for byte. Commit ids above are the new ones.
- 2026-12-03, the author's `/thermo-nuclear-code-quality-review`: no structural regression (the Meet reader feeds the same `Cue` as a `.vtt`, so nothing after the reading branches; no file near 1000 lines). The author picked all three points, fixed: `cues(_:)` only tells the layouts apart, by the text rather than `lines[0]`, and calls `webVTT(_:)` or `meet(_:)`; `cues(contentsOf:)` is one bounded read (`FileHandle.read(upToCount:)`) instead of the size then the whole file, so it never reads past 10 MB, has no cast or fallback, and a file that isn't UTF-8 gets "this file is neither" (tested); `align`'s length guard is `allSatisfy` on the cues' ends. Left: `origin!` in `meet`, and the size refusal's message. `make test` green, 727 tests.
