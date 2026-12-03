# Import names from a Google Meet transcript: design

- **Date:** 2026-12-03
- **Status:** approved by the author on 2026-12-03. Round 1 answered the same day (§2). The plan review added one guard to §7.
- **Place in the build order:** "Next" item 4 in `docs/future-ideas.md` (the author, 2026-12-03: top priority after the Dictations section). Branch `meet-import-names`.
- **Builds on:** the import names design, `2026-11-20-import-names-design.md` ("the `.vtt` spec"): lining up by time (§5), the sheet (§6), applying (§7), privacy (§8) and the numbers settled on the author's meetings (§11). This part adds a reader for one more file layout and changes none of them.
- **The sample:** the author's Meet transcript of a call that Shepit also recorded, described in §4 in counts and the shape of a line only. Its name, text and time of day stay out of this file: the repository is public and call content is confidential.

## 1. Intent

Import names… reads the `.vtt` files Teams and Zoom save of a call (release `v0.2.0`). Meet calls still end with Person 1 to Person N, which the author names by hand, because Meet saves no `.vtt`. The author saves Meet's captions with a Chrome extension, Meet Caption Saver, as a `.txt` with a time and a name on every line.

This part teaches Import names… to read that file. Everything after the reading is the `.vtt` part's, unchanged: the search for where the file sits in the meeting, the sheet, and Apply names.

On the sample, the existing search placed the file 1 second from where the file's own clock puts it. All five people matched a different speaker of the file, at 84–100% of their time (§5).

## 2. Decided by the author

Earlier (the `.vtt` spec §2, 2026-11-11 and 2026-11-20):
- Import the same meeting's transcript to take the participants' names from it; the Meet `.txt` written by a browser plugin is done last, from a sample the author sends.
- Import takes names only; a sheet with suggestions, not names applied at once; names exactly as the file writes them.

2026-12-03:
- **This part is next**, top priority after the Dictations section.
- **The sample** is the author's Meet transcript of a Meet call Shepit also recorded; the author confirmed the file and the meeting.
- **The file comes from the Chrome extension Meet Caption Saver** (Chrome Web Store), the author's answer.

Round 1 (2026-12-03), both recommendations taken:
- **One Import names… for every file** (recommended): the file picker takes `.vtt` and `.txt`, and Shepit tells the layouts apart by what is in the file. The other way was a second item, Import names from Meet…, beside it.
- **Where the file sits is found by the search, as for `.vtt`** (recommended). The Meet file has the time of day on every line, so it could instead have been placed by its clock, with the search only checking a minute either way. The search alone is the code and the numbers that exist, and it found the clock's place on the sample (§5). Placing by the clock would also have accepted a file of a few minutes, which the search may refuse (a part of 5–7 minutes scored 79–89% against the limit of 90%), but it relies on the extension writing the Mac's own time, and adds a second way to line up.

## 3. Goals, non-goals, anti-goals

Goals:
- Name a Meet meeting's people from a Meet Caption Saver `.txt` of that meeting, in the same sheet as a `.vtt`.
- Say plainly when a file is neither layout, or is of another meeting.

Non-goals:
- Google's own Meet transcript (a Google Doc), and other extensions' layouts: there is no sample. A file in another layout is refused (§6) until a sample comes.
- Teams `.docx` (a later part).
- Any change to the lining up, the sheet or applying. "Import names that also checks the names already set" ("Next" item 5) changes the sheet later; it reads the same cues, so it covers Meet files with nothing more.
- Reading the captions' text into the note or the store.

Anti-goals:
- No network. Shepit doesn't install, call or depend on the extension; it reads a file the author picks.
- Nothing of the file is kept: as the `.vtt` spec §8 says, its path and text are not stored or logged, and only the names the author applies are written.

## 4. The file

### The sample, in counts

- Plain UTF-8 text, LF line ends, no BOM, 18.7 KB in 69 lines, none blank. No header: the first line is already speech.
- **Every line has its own time.** All 69 lines have the shape `[HH:MM:SS] Aaa Aaa: яяя яяя …` (time and letters masked): the time in brackets, the speaker's name, `: `, and the text.
- The time is the time of day, 24-hour, not seconds from the file's start. The first line is about 15 minutes into the meeting as Shepit recorded it; the last is 13 min 52 s later. The lines carry no date; the file's name has the date and the first line's time to the minute.
- The times never go back. Four pairs of lines share a second. The next line comes 0–34 s later (median 7 s).
- A line is a block of captions: a new one when the speaker changes, and about every 30 s while one speaker goes on (11 of the 17 lines that follow the same speaker came 29–35 s after it). The time is the block's start (§5).
- No end time. The text is 2–430 characters a line, 1,643 words in all, in Ukrainian.
- Five speakers, each a two-word name in Latin letters (the name of the Google account), none with a colon; 27, 15, 14, 8 and 5 lines.
- The author didn't speak in this call: Shepit has no line of You in the meeting, and no speaker in the file has the author's name. How the extension names the author's own speech ("You" or their name) is not known yet (§8, I14).

So the file fits the `.vtt` part's lining up by time as it is; nothing needs matching by text.

### How it is read

- A line `[HH:MM:SS] name: text` is a cue. Its speaker is what comes between `] ` and the first `: `, trimmed and as written. A one-digit hour is read too.
- **Start:** the line's time less the first line's time, so the file's 00:00 is its first line, as in a `.vtt`. A time more than 12 hours earlier than the line before has passed midnight and gets a day added.
- **End:** the start plus half a second a word of the text, at least half a second. It is the rule the `.vtt` spec §5 uses for Shepit's own lines that have no seconds. The words are counted and the text is dropped as the line is read.
- Lines of another shape are skipped. A file is a Meet transcript when at least half of its non-empty lines are cues.
- A BOM and CRLF line ends are read, as in a `.vtt`.

## 5. Lining up and matching: the `.vtt` spec's, checked on the sample

The search and its numbers are the `.vtt` spec's §5 and §11: every whole-second shift, the best must score at least 10% more than every shift more than a minute away, a match at 50% and 5 s. On the sample, read-only, in counts (a script in Python that does what `NameImport.align` does):

| | The sample's meeting | 7 other meetings of that day and the day before |
|---|---|---|
| Best shift | 915 s; the file's clock says 916 s | |
| Best a minute away, of the best | 69% | 93–99%: all refused |
| People matched | 5 of 5, each to a different speaker, 84–100% | |

How a line's length was chosen (the same search each time):

| A line lasts | Best a minute away | People matched |
|---|---|---|
| Half a second a word (§4) | 69% | 5, at 84–100% |
| 8, 10, 12 or 15 characters a second | 69% | 5, at 84–100% |
| Half a second a word, cut at the next line | 68% | 5, at 76–100% |
| Until the next line | 73% | 4; the fifth at 36% |
| From the line before to its own time (the time as the end) | 90%: refused | 4, at 52–84%; shift 11 s off the clock |

So the time is a line's start, and its length from its words; the result hardly moves with the rate.

**Parts of the file** of 5–7 minutes found the clock's place (±1 s) and matched everyone in them, at 79–89% a minute away: near the 90% limit, as the `.vtt` spec §11 found for files of 5 minutes or less. The file's clock is not used to place it (§2); a short file that gets refused goes under "left open".

**Speed:** the same search as for `.vtt`; the sample, 14 minutes against 30, took a fraction of a second in Python.

## 6. The app

- **Import names…** stays where it is. Its file picker takes `.vtt` and `.txt` and opens in Downloads: "Choose the transcript Teams, Zoom or Google Meet saved of this meeting". The hint: "Name the people from the transcript Teams or Zoom (.vtt) or Meet Caption Saver (.txt) saved of this call".
- **The sheet and Apply names** are unchanged. Its line "From `<file>` · the file starts 15:15 into the meeting" counts from the file's first line.
- **A file of neither layout:** "Shepit reads the .vtt that Teams and Zoom save and the .txt that Meet Caption Saver saves; this file is neither." It replaces "This isn't a WebVTT transcript." A file of another meeting: "This transcript doesn't line up with this meeting.", as today.
- **README:** Import names… names Meet and the extension the file comes from. Its privacy line already covers any file.

## 7. Structure

- **ShepitCore `SpeakerTranscript.cues(_:)`** tells the layouts apart by the text: a file that starts with `WEBVTT` is read as today, any other by the new Meet reader, and the same `Cue`s come out (start, end, speaker). `Problem` gets the message of §6 for a file of neither layout.
- **`NameImport`, `ImportNamesSheet` and `MeetingsModel.applyNames`** are unchanged, but for one guard: `NameImport.align` refuses a file whose last second is more than 6 hours out before it makes its per-second arrays, not after. With `.txt` allowed, a log picked by mistake could otherwise run out of memory (the plan review, 2026-12-03).
- **`MeetingsModel.importNames`:** the picker takes both extensions (`choose` takes a list of types) and its message names Meet; the hint in `MeetingsView` names it too.

## 8. Tests and manual checks

**Tests (ShepitCore, made-up files):** Meet lines read into cues: the start from the first line, the end from the words and at least half a second, the speaker trimmed and as written, a colon later in the text; a BOM and CRLF; lines of another shape skipped; a file where fewer than half the lines are cues refused; the passage of midnight; a `.vtt` read as before; a file of neither layout refused with §6's message. With `NameImport`: a made-up Meet file that starts 15 minutes into a meeting is placed there and its people matched.

**Manual checks,** numbered on in the checklist's Import names section:
- I11 The sample's meeting, Import names… with its `.txt`: five names suggested, "the file starts" about 15 minutes in; the author checks a few lines, then Apply names.
- I12 The same `.txt` with another meeting of that day: "doesn't line up".
- I13 A `.txt` that isn't a transcript: refused with §6's message.
- I14 At a Meet call where the author speaks: how the file names them, and that You is left as you are (counts only).
- I8 again, for a `.txt`: its path and text are in no database, setting or log.

## 9. My calls (not confirmed one by one)

- Which reader is chosen by the file's content, not its extension.
- A line lasts half a second a word, Shepit's own rule, chosen on the sample (§5).
- The date in the file's name is not read: the search needs none.
- Only the Caption Saver layout. A file of another layout gets §6's message, and its reader is added from a sample.
- No rule yet for the author's own speech in a Meet file. The `.vtt` rule holds: You is never renamed or merged. I14 checks it on a real call.
- The checks go on Import names' numbers (I11–I14) rather than a letter of their own: the sheet and the feature are the same.
- No drawing: nothing on screen changes but the texts.

## 10. The state today

- `SpeakerTranscript.cues` refuses any file that doesn't start with `WEBVTT` (`SpeakerTranscript.swift`).
- The picker takes `.vtt` only (`MeetingsModel.importNames` and `choose`, `MeetingsModel.swift`), and the button's hint names Teams and Zoom (`MeetingsView.swift`).
- The README's Import names… paragraph names Teams and Zoom only.
