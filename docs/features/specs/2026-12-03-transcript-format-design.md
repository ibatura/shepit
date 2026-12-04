# The transcript: time on each line, paragraphs in the window, names that get corrected: design

- **Date:** 2026-12-03
- **Status:** approved by the author on 2026-12-03 ("if the files don't change, then yes, everything is approved": paragraphs touch no file, old notes never change, and new notes change their headers only when the time setting is changed). Three rounds of questions answered the same day (§2).
- **Place in the build order:** "Next" item 1 in `docs/future-ideas.md` (the author, 2026-12-03: "one of the highest priorities"). Its write-up is "The transcript: time, corrections and paragraphs" under "New ideas". Branch `transcript-format`.
- **Builds on:** the meetings design (the note, its headers and their pairing with `meetings.sqlite`), the voices design (seconds and voice samples per line), the import names design `2026-11-20-import-names-design.md` (lining up, the sheet, Apply names) and the Meet import names design `2026-12-03-meet-import-names-design.md`.
- **The data:** counts from the author's `meetings.sqlite`, read from a copy. No note was opened and no text read (§5).

## 1. Intent

A meeting note is a list of short entries, like subtitles. Each entry is a header `[label] YYYY-MM-DD HH:MM:SS` and one line of text, and the time is always the clock. This part changes three things:

1. **The time on each line becomes a setting.** It can be the clock as today, the time from the meeting's start (`00:00:12`), or both.
2. **The window joins one person's consecutive lines into paragraphs.** It does this only when it shows them. The note file and the database stay as they are, and a checkbox turns paragraphs off.
3. **Import names… also checks the names already set.** When the file disagrees, it offers to change a name, or to merge two people the file calls one speaker, even when they already have names.

## 2. Decided by the author

Round 1 (2026-12-03):
- **All three ideas in one part** (the author's choice). Claude had recommended time and paragraphs now, with the corrections as a part of their own afterwards.
- **The time on each line first** (recommended).
- **The setting offers the clock, both, and the time from the start** (recommended). There is no "none". The time in a header is the key that pairs the entry with its row in the store. Without it, one entry deleted in Obsidian would unpair the whole meeting.
- **The default is the clock, as today** (recommended). Nothing changes until the setting is changed. It is read at Start, so one note has one format.

Round 2 (2026-12-03):
- **The date stays in every header** (recommended). The clock stays the key it is today, so old and new notes are read the same way. The time from the start is told apart by having no date.
- **A paragraph ends at a pause longer than 3 s, or before it would last more than 60 s** (recommended). With no length limit, the longest paragraph in the author's meetings would be 54 minutes long (§5).
- **A switch, on by default** (recommended). The numbers stay in code. It was asked for the note; in round 3 it became the window's checkbox.
- **Joined only once the meeting is finished** (recommended). Until Stop, every call line has the same label. Asked for the note too; in the window it means a finished meeting's transcript, not the live one.

Round 3 (2026-12-03, by message):
- **Paragraphs only in the window.** The author asked whether a paragraph could be split again when part of it was said by someone else. Claude answered that it is needed, because giving one line to another person is what the window does today. A split is exact only if the store keeps every line under a paragraph. The author then proposed: "Can we just join these lines visually? Leave the file as it is and the database as it is, and join them visually. And it can be turned on and off, with a checkbox." Claude agreed. The author: "Yes, we move to joining only in the window. We don't touch the notes; they stay, so that the link stays." Splitting needs nothing of its own: a paragraph is only how the window groups lines, so a line given to someone else leaves it by itself (§5).
- **The rest as Claude proposed** (the author: "what you proposed, probably yes"):
  - Import names offers name corrections and merges of whole people, not single lines given away (recommended).
  - A name correction shows on the person's row. Merges are listed below the people, as today. Corrections start unticked (recommended).
  - Next item 12, "Entries cut mid-sentence", stays a part of its own (recommended). Paragraphs in the window already join the two halves of one person's phrase. When the end lands under another person, the fix is in where phrases are cut, and that is item 12.

Round 4 (2026-12-04, before the build), the author's questions:
- **Why 60 s, if paragraphs are only in the window?** The whole run of one person could be one paragraph. Claude's answer, from the author's meetings: 48 of 51 have a run of one person longer than a minute, and 13 have one longer than 5 minutes (the longest 54 and 45 minutes). With no limit each would be one block with one time. **The author kept 3 s and 60 s** (recommended). The other ways were the whole run, and the whole run up to 5 minutes.
- **Only in the window?** Yes: the file keeps its lines and the store its rows, and unticking Paragraphs shows the lines again. Only Copy, with Paragraphs on, gives joined text, to the clipboard.

Round 5 (2026-12-04, at the paragraphs gate), the author's remarks:
- **A joined paragraph's lines are not given away one by one.** Giving one line inside a paragraph to another person, while the rest stays with the first, "is somehow wrong": what is joined into a paragraph can't be given to someone else. A click on a paragraph shows a hint that its lines are given only with the checkbox unticked (§5). A line alone in its row is given as before.
- **The checkbox gets another name than "Paragraphs"** (the author offered "view as paragraph", "collapse text", "collapse paragraph", and asked for a better one). Claude's: **"Join lines"**. The rest of this spec still calls what it shows paragraphs. At the next gate the author kept it ("not a very nice name, but it explains more or less") and asked for a hover that says what it means; its tooltip names the pause and the minute.
- Two new ideas, recorded in `future-ideas.md`: a main language with another for one meeting, and Shepit in English or Ukrainian.

## 3. Goals, non-goals, anti-goals

**Goals:**
- A new note writes the time the setting asks for. Every reader of headers (the store, Apply names, Give, Delete, Import names, Add notes…, the window) reads all three shapes, and old notes as before.
- A finished meeting in the window reads as paragraphs. Give and Delete still work on one line (with Join lines unticked, round 5), and Copy gives what the window shows.
- Import names… says when a name already given disagrees with the file, and offers merges of named people.

**Non-goals:**
- Paragraphs in the note file. They are set aside by the author's choice; see `future-ideas.md`.
- Changing notes that already exist, or a command that converts them.
- Import names giving single lines to another person, or splitting one person into two. Both need new thresholds measured on the author's files, and they move voice prints line by line.
- Better phrase cuts (item 12).
- A pause and a resume. If they are ever built, the time from the start must count only recorded time, or say so.

**Anti-goals:**
- A header without a time.
- Anything applied without a tick in Import names, or a print changed before Apply names.
- The window writing to the note when it only shows paragraphs.

## 4. The time on each line

**The setting.** `meetingLineTime` in `settings.json`: `"clock"` (default), `"both"` or `"start"`. In Settings → Meetings → Transcript, a picker "Time on each line" offers: Clock (14:05:12), From the start (00:00:12), and Clock and from the start (14:05:12 · 00:00:12), in that order (the author at the gate, 2026-12-04). Its hint: the time in each line's header of new notes; from the start counts from Start. It is read at Start, like the other meeting settings.

**The headers:**

```markdown
[Ivan] 2026-10-26 14:05:12                clock (as today)
[Ivan] 2026-10-26 14:05:12 · 00:00:12     both
[Ivan] 00:00:12                           from the start
```

- The time from the start is the line's time minus the session's start (the moment Start began the capture), in whole seconds rounded down, always `HH:MM:SS`. A session lasts at most 4 hours.
- It is exact to the second. A line's time is not read from the system clock: it is the start plus the phrase's place in the audio, and a gap in the audio is filled with silence. Both times are rounded down, so with both, the clock's second and the time from the start can differ by one from line to line (added at the plan review).
- The ⚠ lines ("Запис перервано о …", "… перестав записувати о …") keep the clock whatever the setting.
- The front matter does not change.

**The key.** An entry's key (`MeetingNote.Entry.timestamp`, the store's `lines.timestamp`) is the clock for clock and for both, so pairing, the store and the voice samples are as today. For a note with times from the start only, the key is that time (`00:00:12`). The key is text and only has to match between the note and the store, so pairing works unchanged.

**Either time can be had from the other** (the author asked, 2026-12-04). `meetings.sqlite` keeps every recorded meeting's exact start (`meetings.start`), and the front matter keeps it to the minute, whatever the setting. A note written with one time could be rewritten with the other later. That needs a command of its own, which changes the note's headers and the store's line keys in one change, and it is not part of this part. A meeting removed from the list keeps only the front matter's minute.

**The readers:**
- `Speakers.header` reads all three shapes.
- `Speakers.setLabels` (Person N after Stop, names given in the window, Apply names) changes only the label and keeps the rest of the header. Today it rewrites the whole header as `[name] <timestamp>`, which would drop `· 00:00:12`.
- Where a time is needed from a key (Import names' `timed`, and `MeetingStore.add(note:)` for the start and length), a clock key is read as today. A time from the start is added to the meeting's start: the store's exact start, or the front matter's for Add notes….
- The window shows each line's time as its header writes it, without the date. A clock note shows `14:05:12` as today, both shows `14:05:12 · 00:00:12`, and from the start shows `00:00:12`. This holds for the finished and the live transcript.
- README: the note example gets a line on the setting, and the promise "after the call changes only header lines that still read exactly `[Співрозмовники] <time>`" says that the time part is kept.

## 5. Paragraphs in the window

**The data (the author's `meetings.sqlite`, 2026-12-03).** 51 meetings have each line's talk time, 18 901 lines in all. A line is 10 words and 4.9 s at the median, and 27 words and 12.9 s at the 90th percentile. Two neighbouring lines are one person's in 63% of cases. Between those, the pause is 0.5 s at the median, and at most 3 s in 94% of cases.

| Rule | Rows shown, of the lines | 90% of paragraphs up to | Longest |
|---|---|---|---|
| Always join | 37% | 69 words, 37 s | 7 269 words, 54 min |
| Pause up to 3 s, 60 s at most (decided) | 45% | 85 words, 46 s | 176 words, 60 s |
| Pause up to 3 s, 120 s at most | 42% | 75 words, 38 s | 333 words, 120 s |

**The rule.** In a finished meeting's transcript, a line joins the paragraph before it when all of these hold:
- the two lines belong to the same stored person now;
- the pause between the end of the previous line and the start of this one is at most 3 s;
- the paragraph, from its first line's start to this line's end, is at most 60 s.

A line's start is its key's time. Its end is the start plus its seconds, or, for meetings listed before Voices, half a second per word, as Import names times them. These lines never join and stand alone:
- a ⚠ line;
- a line that isn't paired with the store;
- a line that wasn't recognised;
- an entry with no text (added at the plan review);
- an entry with more than one line of text, because it was edited in Obsidian;
- a call line still under `[Співрозмовники]`, when speaker detection found nobody: it may be anyone.

**The look.** A paragraph has one caption with the name and its first line's time, and its lines' texts follow one another as one block of text, separated by spaces. Highlighting a person and Only highlighted people work on paragraphs as they do on lines.

**A paragraph's lines are not given one by one** (round 5). A click on a paragraph of several lines shades it and opens a hint instead of the popover: "These 3 lines are joined. To give one of them to someone else or delete it, untick Join lines." A line alone in its row opens today's popover. With the checkbox unticked, every line is given and deleted as today; a line given to someone else then stands alone when it is ticked again, because a paragraph is only how the window groups lines.

**The checkbox.** "Join lines" ("Paragraphs" until round 5) sits beside Only highlighted people, in the row under the people with Reset people (moved there from the transcript's caption row by the author, 2026-12-04). It is on by default, and the window remembers it (`UserDefaults`, as it remembers the chosen meeting). Off shows every line as today. It applies to every finished meeting, old ones too.

**Copy** copies what the window shows. When Join lines is on, the header of each line that continues a paragraph is left out, and its text follows the previous line's after a space. Everything else is as in the note, including text added in Obsidian. When it is off, Copy works as today.

**Not changed:**
- the note;
- `meetings.sqlite`;
- the voice samples and prints;
- Statistics and People;
- Import names' timing;
- Open note;
- the live transcript, which keeps one row per line.

## 6. Import names that corrects

**Today** (`NameImport.sheet`):
- A person whose name equals the file's speaker is marked "already named".
- A person with another name is offered the file's name, unticked, in a row that looks like any other.
- A merge is offered only when the person to be merged has no name.

**Changes, on the matches and numbers of today** (50% of the person's time and at least 5 s; no new thresholds):
- **A name that disagrees.** The row reads: the name now → the field with the file's name, then the share, unticked. Under the field, a caption: "Named Petro here; the file says Petro Kovalenko." Ticking it and pressing Apply names gives this meeting's person the file's name. This is what typing a name does: the meeting's person is linked to the person of that name, an existing one or a new one, and their lines' voice samples go with them. The old person keeps their other meetings, or leaves People when this was their only one.
- **A name that agrees** reads "matches the file" instead of "already named".
- **Merges of named people.** A person whose speaker is held by someone else is offered as a merge into them even when they have a name. That merge starts unticked: "Merge Petro into Petro Kovalenko: both are Petro Kovalenko in the file (48 s)". A merge of a person with no name stays ticked, as today.
- **Every merge gives its seconds**, the seconds the merged person shares with the file's speaker.
- **You** is never renamed, as today. A named person who is you in the file is offered as a merge into you, unticked.

```
Import names
From meeting.vtt · the file starts 0:04 into the meeting

(OK) Olena     matches the file
(PK) Petro   → [Petro Kovalenko   ]   92%  [ ]
               Named Petro here; the file says Petro Kovalenko.
(P3) Person 3  [Andrii            ]   81%  [x]
(OH) Olha

[ ] Merge Olha into Person 3: both are Andrii in the file (48 s)
Also in the file: Maria
                                       Cancel   Apply names
```

Clashes, Apply names and its one `MeetingStore.change` stay as they are. Nothing changes the store or a print before Apply names.

## 7. Structure

**`ShepitCore`:**
- `MeetingNote`:
  - the three line times;
  - the writer's header for each;
  - reading the three shapes into an entry's key and its shown time;
  - a key's time, given the meeting's start.
- `Speakers`: `header` reads the three shapes, and `setLabels` keeps everything after the label.
- `MeetingSession` writes with the setting. `MeetingConfig` gets it, together with the start it already has.
- `MeetingStore.add(note:)` and `NameImport.timed` read a key's time through `MeetingNote`.
- `MeetingPage`:
  - the paragraphs: which rows join, from the rows, the stored lines and the keys' times;
  - each row's shown time;
  - the note as Copy gives it with paragraphs.
- `NameImport.sheet`: a row that disagrees (the name now and the file's), merges of named people unticked, and the seconds in every merge.
- `Settings`: `meetingLineTime` with validation (`oneOf`), the key list and `examples/settings.json`.

**The app:**
- Settings → Meetings → Transcript gets the picker.
- Start passes the setting into `MeetingConfig` (`AppHost+Meetings`).
- `MeetingsView`: the paragraph rows and their hint, the Join lines checkbox, Copy, and the shown time in both transcripts.
- `ImportNamesSheet`: the row that disagrees and its caption.

**The build order inside the part** (Claude's, §9), each ending at a gate: the time on each line; paragraphs in the window; Import names that corrects.

## 8. Tests and manual checks

**Tests (`ShepitCore`, made-up notes and lines):**
- **The writer:** each line time's header, with `00:00:00` at the start, rounding down, and a line past an hour.
- **Reading:**
  - every shape back into its key and shown time;
  - a body line that looks like a header stays escaped;
  - an old note reads as before.
- **`setLabels` and `relabel`:** they keep `· 00:00:12`, and relabel a note with times from the start only.
- **Pairing, Give and Delete** on a note of each shape.
- **`MeetingStore.add(note:)`** with times from the start: its start comes from the front matter and its length runs to the last header.
- **`NameImport.timed` and `align`:** a meeting written with times from the start lines up as the same meeting written with the clock.
- **Paragraphs:**
  - joining across a pause of 3 s but not 3.1 s, and up to 60 s but not past it;
  - a change of person;
  - none across a ⚠ line, an unpaired line, an unrecognised line or a multi-line entry;
  - old lines without seconds;
  - a line given away splits its paragraph;
  - Copy's text with paragraphs on and off, escapes included.
- **The sheet:**
  - a named person who disagrees is offered unticked, with their name now;
  - one who agrees matches;
  - a merge of a named person is unticked, with its seconds;
  - a merge of an unnamed person is ticked as today;
  - You is never renamed.
- **Settings:** the key's default, validation and an old file without it.

**Manual checks,** numbered in the checklist (T for the time and paragraphs, I15 onward for Import names):
- **Time:**
  - a meeting with each setting writes its headers;
  - after Stop, Person N keeps `· 00:00:12`;
  - names given in the window keep the time;
  - with times from the start: Import names lines up the file, and Remove from list then Add notes… pairs the lines again;
  - the setting changed during a meeting leaves that note's format alone;
  - an old note shows as before.
- **Paragraphs:**
  - a finished meeting reads as paragraphs, and a new one starts after another person, a pause or a minute;
  - clicking a paragraph shows the hint and gives nothing; with the checkbox unticked a line is given, and ticked again it stands alone;
  - off shows lines, and the choice is kept after a restart;
  - Copy with paragraphs on and off;
  - an old meeting from before Voices;
  - the live transcript keeps lines.
- **Import names:**
  - a person named wrong on purpose before the import is offered the file's name, unticked, with the caption, and Apply names renames them, so People shows the meeting under the new name;
  - two named people the file calls one speaker are offered as a merge, unticked, with seconds;
  - a meeting named as the file says shows "matches the file" everywhere, and Apply names stays off.
  - I5 is replaced by the first of these.

## 9. My calls (not confirmed one by one)

1. **The setting's name** `meetingLineTime`, its values `clock`, `both` and `start`, and the separator ` · `.
2. **The time from the start** counts from Start, in whole seconds rounded down, always `HH:MM:SS`.
3. **⚠ lines keep the clock** whatever the setting.
4. **A note with times from the start only and no front matter can't be added** with Add notes…: there is no start to count from. It is skipped as "not a transcript".
5. **The window shows each line's time as its header writes it**, without the date, in the finished and the live transcript.
6. **The paragraph's look:** the texts flow as one block of text. The other way is the lines stacked under one caption, still one per row.
7. **The Join lines checkbox is in the window, not in Settings**, and is remembered by the window, not in `settings.json`. It changes how the window shows a meeting, not what Shepit writes, like the chosen meeting. On by default.
8. **What never joins:** ⚠ lines, unpaired lines, unrecognised lines, entries with more than one line of text, and call lines still under `[Співрозмовники]` (added while writing the plan, 2026-12-03).
9. **Lines listed before Voices** count half a second per word, as Import names times them.
10. **The paragraph numbers (3 s, 60 s) stay in code**, as the voice numbers did in the settings review.
11. **Copy follows the checkbox.**
12. ~~The popover's title gives the line's time~~: dropped in round 5, since a line inside a paragraph is no longer picked.
13. **In the sheet:** a merge of a named person starts unticked, every merge gives its seconds, and "already named" becomes "matches the file".
14. **The build order inside the part:** time, then paragraphs, then corrections, a gate after each.
15. **Manual checks:** the letter T, and I15 onward.

## 10. The state today

- **A header is `[label] YYYY-MM-DD HH:MM:SS`** (`MeetingNote.entry`). `Speakers.header` accepts nothing else. A header with anything after the clock is not a header, so its entry is lost to the list, Add notes… and Apply names.
- **`Speakers.setLabels` rewrites a header** as `[name] <timestamp>`.
- **The store keys every line by `(meeting, timestamp, ord)`**, with the timestamp as the note's text (`MeetingStore.add`). The voice samples use the same key. `MeetingNote.pair` pairs the k-th header of a second with the k-th row of that second.
- **Import names times a line** from `MeetingNote.date(timestamp)` and its seconds (`NameImport.timed`).
- **The window shows the last 8 characters of the timestamp** as a line's time (`MeetingPage.page`, `MeetingsView`). It shows one row per entry: clicking a row opens "Give this line to" with the people, New person and Delete line. Copy copies the note without its front matter.
- **The front matter has the start to the minute.** The store has it exactly (`meetings.start`).
- **The sheet** marks a person whose name equals the file's "already named". It offers another name unticked, and a merge only for a person with no name (`NameImport.sheet`).
