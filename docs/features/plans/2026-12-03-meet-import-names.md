# Import names from a Google Meet transcript: implementation plan

**Goal:** Import names… reads the `.txt` that the Chrome extension Meet Caption Saver saves of a Meet call, as well as a Teams or Zoom `.vtt`, and offers the names in the same sheet.

**Architecture:**
- **`ShepitCore`:** `SpeakerTranscript.cues(_:)` tells the two layouts apart by the text. A file that starts with `WEBVTT` is read as today; any other goes to a new Meet reader. Both give the same `Cue`s (start, end, speaker). `Problem.notWebVTT` becomes one error for a file of neither layout, with the spec's message.
- **The app:** the file picker takes `.vtt` and `.txt`; its message and the button's hint name Meet.
- **Unchanged:** `NameImport` (lining up, matching, the sheet, what Apply changes), `ImportNamesSheet`, `MeetingsModel.applyNames`, the store.

**Spec:** `docs/features/specs/2026-12-03-meet-import-names-design.md` ("the spec"; section numbers refer to it). Approved by the author on 2026-12-03. It builds on `2026-11-20-import-names-design.md` ("the `.vtt` spec").

**Branch:** `meet-import-names`, cut from `main` at `v0.6.0`. It holds the merge dates of the last two parts and the spec.

## Execution notes

- **Test data:** Meet lines in tests are made up (the names of `NameImportTests`: Olena K., Marko D.…); no name, time or text from the author's file.
- **The author's sample** stays in Downloads and is never copied into the repository or the scratchpad. It was measured read-only with `python3 -I` scripts, in counts only (spec §5; the scripts are in the session notes folder, `meet-import-names-tools/`). In the app it is read only at Task 2's gate.
- **No scratch test on the author's `meetings.sqlite`:** opening it through `MeetingStore` can run its upgrades, which write. The Python script already settled the numbers; the gate checks the app on the real meeting.
- **One gate:** Task 2, the installed app with the sample. Claude asks before installing.
- No task is risky: Task 1 adds a reader beside one that stays as it is, and nothing else in the import changes.

## Global constraints

- **The `.vtt` reading doesn't change:** every existing `SpeakerTranscriptTests` case passes as it is, except the renamed error.
- **Nothing of the file is kept** (the `.vtt` spec §8): the Meet reader counts a line's words and drops its text; the path and text are not stored or logged; the notice names only the file.
- **`NameImport`, the sheet and Apply names are not touched.**
- No network, no new permission, no new setting.

## Review focus

1. **The Meet reader's edges** (Task 1): a colon later in the text, `]` in the text, a line with a time but no `: `, blank lines, a BOM and CRLF, a one-digit hour, the passage of midnight, the "half the non-empty lines" rule on a file with a few cues among other text.
2. **Telling the layouts apart** (Task 1): a `.vtt` without `WEBVTT` now reaches the Meet reader and must come out with the new message, not a crash or an empty sheet; a `.txt` that happens to start with `WEBVTT` is read as a `.vtt`.
3. **Privacy** (Tasks 1 and 2): the text never leaves the reader; nothing new is logged.

## File structure

```
app/Sources/ShepitCore/SpeakerTranscript.swift            the Meet reader, one error for neither layout (Task 1)
app/Tests/ShepitCoreTests/SpeakerTranscriptTests.swift    Meet lines; the renamed error (Task 1)
app/Tests/ShepitCoreTests/NameImportTests.swift           a made-up Meet file lined up with a meeting (Task 1)
app/Tests/ShepitTests/MeetingsModelTests.swift            the new message (Task 1)
app/Sources/Shepit/Window/MeetingsModel.swift             the picker takes .vtt and .txt, its message (Task 2)
app/Sources/Shepit/Window/MeetingsView.swift              the button's hint (Task 2)
docs/manual-test-checklist.md                             I11–I14 (Task 2)
README.md, docs/architecture.md, docs/future-ideas.md, app/Resources/Info.plist, docs/releases/<version>.md   (Task 3)
```

---

### Task 1: Read a Meet Caption Saver .txt (spec §4, §7)

- **Tests first** in `SpeakerTranscriptTests`, for `SpeakerTranscript.cues(_:)` on made-up Meet text:
  - `[HH:MM:SS] Olena K.: text` lines give cues whose start counts from the first line (0, then 31…), whose end is the start plus half a second a word of the text, and at least half a second for one word or none; the speaker trimmed and as written ("Marko D. (Guest)" stays).
  - The speaker ends at the first `: `, so "Olena K.: the plan: first" is Olena K.; `]` in the text changes nothing.
  - A BOM, CRLF line ends, blank lines, and a one-digit hour (`[9:05:00]`) are read.
  - Lines of another shape are skipped (a line with a time and no `: `, a header line); a file where fewer than half the non-empty lines are cues is refused.
  - Midnight: `[23:59:50]` then `[00:00:10]` gives starts 0 and 20.
  - Refused with `Problem.notATranscript` (renamed from `notWebVTT`): the empty file, plain text, and a `.vtt` body without `WEBVTT` (today's test case); its message is the spec's §6 text, "Shepit reads the .vtt that Teams and Zoom save and the .txt that Meet Caption Saver saves; this file is neither."
  - The `.vtt` cases stay as they are; `noSpeakers` stays for a WebVTT file with too few names.
- **Test first** in `NameImportTests`: a made-up Meet file built from `turns(seed: 1)` (one line per turn from 15 minutes on, as many words as the turn's seconds times two, times written as the clock from 10:00:00) goes through `SpeakerTranscript.cues` and `NameImport.align`: the shift is the first such turn's start, and every person is matched to their speaker.
- **The change:** `cues` checks for `WEBVTT` and calls today's code (moved into a private `webVTT(_:)`) or a private `meet(_:)` of about 20 lines: one regex per line, the time with a day added when it goes back more than 12 hours, the words counted and the text dropped. `Problem.notWebVTT` is renamed `notATranscript` with the new message. The doc comments name Meet.
- `MeetingsModelTests.importNamesOpensTheSheetOrSaysWhyNot` expects the new message.
- `make test`, the task reviewer, commit `Shepit: read speakers and times from a Meet Caption Saver .txt`.

### Task 2: GATE — the picker, the texts, and the sample in the installed app (spec §6, §8)

- `MeetingsModel.choose` takes a list of extensions (`types: [String] = ["md"]`); Import names… passes `["vtt", "txt"]`, with the message "Choose the transcript Teams, Zoom or Google Meet saved of this meeting". The doc comment of `importNames` names Meet.
- `MeetingsView`'s hint: "Name the people from the transcript Teams or Zoom (.vtt) or Meet Caption Saver (.txt) saved of this call".
- The manual checks I11–I14 go into `docs/manual-test-checklist.md` under "Main window: Import names", with the spec's §8 texts; I8 gets a line for a `.txt`.
- `make test`, the task reviewer, commit `Shepit: Import names… takes a Meet Caption Saver .txt`.
- **GATE:** ask the author, then `scripts/install.sh`. The author goes through I11–I13 and I8 with the sample on the installed app; Claude reports only counts. I14 waits for a Meet call where the author speaks ("Need to test later" if it can't be done now). Remarks are fixed in this task.

### Task 3: Docs and version (end of branch, `docs/process.md` §5)

- README: Import names… names Meet and Meet Caption Saver.
- `docs/architecture.md`, "Import names": `SpeakerTranscript` reads both layouts.
- `docs/future-ideas.md`: "Next" item 4; under "Import names: left open" the Meet item crossed out; a new "Meet import names: left open" (a Meet file of a few minutes may be refused; how the extension names the author, until I14; other Meet layouts).
- The version, agreed with the author; `Info.plist` and `docs/releases/<version>.md`.
- Then the end-of-branch reviews (`docs/process.md` §5).

## Open questions

- Task 2: whether I14 can be done on this branch or goes to "Need to test later".
- Task 3: the version (0.7.0 proposed: a new kind of file to import).

## Progress

- 2026-12-03: the merge dates of the last two parts committed (9e0809c); the spec written, round 1 answered and approved by the author (c4fe58d); this plan written.
