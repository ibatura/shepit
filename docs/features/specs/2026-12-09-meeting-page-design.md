# Meeting page: steady edits, voices again, private data: design

- **Date:** 2026-12-09
- **Status:** approved by the author on 2026-12-09 (round 1 answered the same day; the calls in §12 accepted with it). The plan review (2026-12-10) sharpened §4.2, §4.3, §6.1, §6.2, §7.2, §9 and §10; what it changed is in the plan's "What the plan review found".
- **Place in the build order:** "Next" item 0 in `docs/future-ideas.md` (the author, 2026-12-09: the first to fix). It gathers, under "New ideas": "Giving a line to a new person keeps the transcript in place", "A person just given a line is highlighted", "Recognise voices again in a past meeting" and "Owner-only permissions for the data"; under "Meetings: left open": word shares that count only entries paired with the store, and the note reads still on the main thread; under "Query plans: left open": People's list and one meeting's reads on the main thread.
- **Builds on:**
  - the Meetings design, `2026-11-14-meetings-design.md` §6 and §8: the meeting page and its changes;
  - the voices design, `2026-11-17-voices-design.md` §4–6: samples, prints, recognition and May also be in;
  - the transcript format design, `2026-12-03-transcript-format-design.md` §5: Join lines;
  - the query plans design, `2026-11-24-query-plans-design.md` §6.3, §7.5 and §10: reads on a connection of their own, off the main thread.

## 1. Intent

The meeting page is where the author fixes a transcript after a call: who said each line, the names, a stray line deleted. Four things make it worse than it should be:

- **The page jumps.** Give this line to → New person moves the transcript up or down, so the line just given goes out of sight and has to be found again. The author meets this on every meeting with an unknown voice.
- **A new person is easy to lose.** After New person, nothing shows which lines are the new person's, while a click on a person in People highlights them.
- **A voice named today isn't found in the meetings before.** Recognition runs once, when a transcript is ready. A voice the author names later is found in older meetings only from the person's side (People → May also be in).
- **The data is open to other users of the Mac, and some reads hold the main thread.** The data folder and the databases (which hold voice prints) are created with macOS's defaults, readable by every user of the Mac; only the home folder keeps them out. Some reads of notes and of the store run on the main thread, which also runs the dictation hotkeys. And a meeting's word shares leave out a line whose time was edited in Obsidian.

This part keeps the line the author acted on where it was, highlights each new person, adds Recognise voices again to a meeting's ⋯ menu, makes the data owner-only, counts every stored line in the shares, and moves the remaining reads off the main thread.

## 2. Decided by the author

Before the spec (2026-12-08, on the backlog page):

- **The given line stays where it was on screen**, whether its person is new or already in the meeting.
- **Only a new person is highlighted.** Each new person is added to those highlighted, so two new people are two highlighted. Giving a line to someone already in the meeting changes no highlight.
- **Recognise voices again** goes in a meeting's ⋯ menu, runs recognition on that meeting with every print there is now, and says how many people it named (2026-12-09).

Round 1 (2026-12-09), every answer the one recommended:

- **While Remember voices is off**, Recognise voices again is greyed out and says why in its name: "Recognise voices again (Remember voices is off)" (recommended). People already says no voice is recognised while it is off.
- **Only Recognise voices again, for one meeting** (recommended). What else a past meeting can be redone with goes to "New ideas" as items of its own: recognising voices again in every recent meeting at once; the dictionary's Replace rules on an old note; dropping whisper's inventions from an old note; and, only with the audio, speech recognised again with another model or language, speakers detected again and voice samples for a meeting recorded with Remember voices off, which would mean keeping a call's audio for some days, the author's call for later.
- **A note Shepit makes is `0600`** wherever the meetings folder is (recommended): a note is call content. Notes made before keep their permissions, and so do the folders the author picked. `~/.config/dictation` stays as it is.
- **Version 0.10.0** (recommended): a new menu item and owner-only data, more than fixes.

## 3. Goals, non-goals, anti-goals

- **Goals:**
  - Give this line to (a new person or someone in the meeting) and Delete line keep the line the author clicked where it was on screen, with Join lines on and off;
  - a new person is highlighted;
  - Recognise voices again in a meeting's ⋯ menu, which says what it did and, when it named nobody, why;
  - the data folder owner-only (`0700`) and the databases and Shepit's own files in it owner-only (`0600`), also on a Mac where they exist already;
  - a meeting's word shares count every line the store has, also one whose header was edited in Obsidian;
  - Rename and Add notes… read their notes off the main thread first; one meeting's reads and People's list are read off the main thread.
- **Non-goals:**
  - recognising voices again in every recent meeting at once, and redoing anything else on a past meeting (§2, round 1: "New ideas");
  - a different way to recognise (the threshold, the margin, prints per call app): "Recognising people better", Next item 11;
  - Who talked how much in People, which already counts the store's words;
  - `~/.config/dictation` (settings and dictionary), set aside as "Tighter file permissions" (`docs/future-ideas.md`, Security and housekeeping; the author, 2026-12-09: it stays);
  - the session's temporary audio, which is in the user's own temporary folder (`/var/folders/…/T/dictation`, `0700` by macOS).
- **Anti-goals:**
  - no change to a name set by hand, and no person named whom the author declined for that person in May also be in;
  - no change of permissions on a folder the author picked (the meetings folder, a `databasesFolder` of their own), only on the files Shepit writes in it;
  - nothing of a note's text is changed by Recognise voices again except the headers of the people it names, as when a transcript is ready.

## 4. The page keeps its place

### 4.1 What happens today

People sits above the transcript in the same `ScrollView` (`FinishedMeeting` in `MeetingsView.swift`). After a change, `MeetingsModel.load()` reads the meeting again and the whole page is drawn from the new read:

- a new person adds a row to People, about 44 pt, and pushes every line down by its height, while the scroll offset stays;
- a person whose last line is given away leaves People, and every line moves up;
- the transcript is a `LazyVStack`: the rows above the screen that it hasn't drawn have estimated heights, and a new page can estimate them again, which moves what is on screen by more than a row (likely what takes the line out of sight; to be seen on screen in the first task);
- with Join lines on, a given line can join the paragraph of its new person, before or after it.

### 4.2 The rule

- **Give this line to** (a new person or someone in the meeting): the line stays where it was on screen. When it joins a paragraph, the paragraph's first line stays where that line was, so a line that joins the paragraph above it adds its words at its end and the paragraph doesn't move.
- **Delete line:** the line after it (the next one shown, with Only highlighted people) takes its place on screen; after the last line, the line before keeps its own.
- **Changes from People** (a name typed, Merge into, Delete all their lines…, Reset people…, Import names…): the transcript line at the top of the screen stays where it was, when the transcript fills the top of the screen. When People or the meeting's name is on screen, the page stays as it is and what is below it moves with it, as any list that grows does, so People doesn't move under the author while they type.
- **Recognise voices again:** as a change from People.
- A failed change shows its message and keeps the page as it was.

### 4.3 How

- While the page is shown, the rows of the transcript that are drawn report their top on screen (`onGeometryChange`, in the scroll view's coordinate space) into a holder that doesn't redraw the page. Only drawn rows report, so a long meeting costs nothing more.
- A change records its anchor when it starts, while the old page is still drawn (`MeetingsModel` counts the changes it starts): the clicked line (Give, Delete line), or else the first transcript line whose top is on screen while the transcript fills the top of the screen. A failed change drops its anchor.
- When the new page is drawn, the run that now holds the anchor is scrolled to with `ScrollViewReader.scrollTo(_:anchor:)`, its anchor point computed from the old top, the visible height and the run's height. One `scrollTo`; a second, correcting one only if the gate shows that a joined paragraph's new height misses.
- The runs are identified by the place of their first line (`MeetingNote.Place`), not by their index, so a delete above doesn't give a run another run's identity.
- Both work on macOS 14.2, the lowest Shepit supports.

## 5. A new person is highlighted

- `MeetingsModel.giveToNewPerson` returns the new person's key (`MeetingStore.newPerson` already makes it), or nil when the change failed.
- `FinishedMeeting` adds the key to `highlighted`. Nothing else changes: Only highlighted people, the colours and a click on the person work as for a highlight made by hand.
- The highlight lasts while the meeting is open, as today.

## 6. Recognise voices again

### 6.1 The menu item

- In a meeting's ⋯ menu and in its row's right-click menu (one `MeetingMenu`), after Copy path: **Recognise voices again**.
- While Remember voices is off it is greyed out and named "Recognise voices again (Remember voices is off)" (§2).
- It runs what a ready transcript gets (`MeetingStore.recognise`), with every print there is now, read off the main thread without this meeting's samples (`MeetingStore.prints(in:except:)`).
- Only people with no person yet are compared, as today: a name set by hand, and a person already recognised, stay. Nobody is named as a person who is already in the meeting (one voice split in two by speaker detection would otherwise show the same name twice), except you, whom a match merges into your label as today.
- A person the author declined for someone in May also be in (`declined`) isn't named that person. Today `recognise` doesn't look at `declined`; a new meeting has none, so the ready panel doesn't change.
- The note's headers and the store change together (`change`), and the meeting is read again (§4.2).

### 6.2 What it says

An alert, as the section's other notices:

- named some: "Recognised 2 people", with who: "Person 3 is Olena. Person 5 is Taras." A person merged into you reads "Person 2 is you.";
- named nobody, with the first reason that holds:
  - "Everyone here has a name." (no unnamed person with lines);
  - "No voices are kept for the people without a name." with why that can be: "Remember voices was off during this meeting, or their voices were forgotten 30 days after it.";
  - "Each voice needs 3 samples: the people without a name have fewer.";
  - "No saved voice is a sure match for theirs." (with every reason above false; also when the only match was declined, or is someone already in the meeting).

### 6.3 Its limits, as the README will say them

Only a meeting recorded with Remember voices on has samples; an unnamed person's samples go 30 days after the meeting; a voice and a print each need 3 samples; nobody named by hand or by an earlier recognition is changed.

## 7. Owner-only data

### 7.1 Today

`~/.local/share/dictation` is `0755` and every file in it `0644`, on the author's Mac too. The databases (`meetings.sqlite` holds voice prints, `dictations.sqlite` every dictation), `meeting-names.json`, the failed audio, the `active-meeting` state and, by default, the meetings folder with the notes are in it. Only the home folder (`0750`) keeps other users out.

### 7.2 The change

- **The data folder** `~/.local/share/dictation`: made with `0700`, and set to `0700` at every launch if it is looser. It is Shepit's own folder, so tightening it is safe. A folder Shepit makes under it (`failed`, the meetings folder by default) gets `0700` too.
- **The databases:** `0600` whenever `SQLiteFile` opens one, a new one or one that exists, wherever `databasesFolder` is. SQLite gives its `-journal` the database's permissions. A `databasesFolder` Shepit makes gets `0700`; one that exists keeps its own.
- **Shepit's other files under the data folder:** `meeting-names.json`, the failed audio and `active-meeting` are set to `0600` after every write, so one made before this version is tightened at its next write. An atomic rewrite keeps a file's permissions (checked, 2026-12-09).
- **Meeting notes:** a note Shepit makes (`NoteWriter`, also one made again mid-call) is written `0600`, wherever the meetings folder is (§2). A note made before keeps its permissions, and an atomic rewrite keeps a note's own. A meetings folder Shepit makes (when the first note is written, or by Open meetings folder) gets `0700`; one that exists keeps its own.
- **Not changed:** the models (downloaded, public), the folders the author picked, `~/.config/dictation` (§3).

## 8. Word shares

- Today a person's share is the words of the note's entries paired with their stored lines. An entry whose time was edited in Obsidian is no longer paired, so its words drop out of every share, and the total.
- From now on every stored line counts once: by the words of its entry when it is paired with the note, so text edited in Obsidian counts as it is now; otherwise by the words the store kept for it. A line whose entry was deleted in Obsidian still counts its stored words: the person said them, and People's Who talked how much counts them too. An entry with no stored line (typed in Obsidian) counts for nobody, as today.

## 9. Reads off the main thread

- **Rename and Add notes…** read their notes off the main thread first, as Give, Delete and People's changes do since the review of 2026-11-19 (`MeetingsModel.edit`): a note in iCloud Drive that macOS offloaded is downloaded by that read. The change itself still reads and writes the note on the main thread, in its transaction. Rename becomes `async`.
- **Copy** reads its note off the main thread too.
- **Locate note…** reads no note on the main thread: it only checks that the file exists, and the page reads the note off the main thread. It stays as it is.
- **One meeting's reads** (`people`, `lines`, `knownNames`) move into `MeetingsModel.load()`'s read off the main thread, on a connection of their own, with the note. The note and the store are then read at the same moment.
- **People's list** (`meetings()` and `summaries`, 33 ms after a year) is read off the main thread, on a connection of its own; a newer read wins over an older one that ends later. The chosen person's talk and meetings (`presences`, an index search) and the arrows' `listed(person:)` stay on the main thread.
- Each connection of its own opens the file with the schema, as the prints and May also be in already do. Its brief write lock on open is "Query plans: left open".

## 10. Structure

- **`ShepitCore`:**
  - `MeetingPage.page`: shares by stored line (§8);
  - `MeetingStore.recognise` returns what it named (key → the name shown) and skips `declined` and people already in the meeting; a `Recognition` that says why nobody was named (§6.2); `AppHost.recognisePeople` keeps returning the count for the ready panel;
  - `MeetingStore.read(in:_:)`, static and `async`: any reads on a connection of its own, off the main thread, as `prints(in:except:)` does; one meeting's reads and People's list use it;
  - `OwnerOnly`: `folder(_:)` makes a folder `0700` or tightens it, `file(_:)` sets `0600`; called by `SQLiteFile.open`, `MeetingNames.save`, `FailedAudio.keep`, `MeetingSession` (`active-meeting`), `NoteWriter` (the note) and Open meetings folder.
- **The app:**
  - `FinishedMeeting`: the anchor and the scroll back (§4.3), runs identified by place, the new person highlighted;
  - `MeetingsModel`: `giveToNewPerson` returns the key, `recogniseAgain(_:)`, `load()` reads the store with the note, `rename`, `addNotes` and Copy read first;
  - `MeetingMenu`: the menu item;
  - `PeopleModel.reload()` reads off the main thread;
  - `AppHost.start`: the data folder `0700`.

## 11. Tests and manual checks

- **Tests (ShepitCore, first):**
  - shares: an entry whose time was edited counts by its stored words; one whose text was edited counts by its text; an entry with no stored line counts for nobody;
  - recognition: what it named, a declined pair skipped, each reason for nobody;
  - the reads of their own: the same page and list as the main connection;
  - owner-only: a new database is `0600`, an existing `0644` one becomes `0600` on open, and so does its journal; a folder made `0700`, a loose one tightened; `meeting-names.json`, the failed audio, `active-meeting` and a new note written `0600`.
- **Tests (the app):** `giveToNewPerson` returns the key and nil when the change fails; `recogniseAgain` says what it named or why not; the page and People's list still read after a change; Rename and Add notes… as before.
- **Manual checks** (numbers E1–E10 in `docs/manual-test-checklist.md`):
  - E1: Give → New person in the middle of a long meeting, Join lines off: the line stays where it was and the new person is highlighted;
  - E2: the same with Join lines on, a line that joins a paragraph above and one below;
  - E3: Give to someone already in the meeting: the line stays, no highlight changes;
  - E4: a second New person: both new people highlighted;
  - E5: Delete line: the next line takes its place;
  - E6: naming a person, Merge into and Reset people with the transcript scrolled: the top line stays; with People on screen, People doesn't move;
  - E7: Recognise voices again on an older meeting after naming a voice in a newer one: it names them and says who;
  - E8: Recognise voices again with nothing to name: it says why;
  - E9: after the install, `~/.local/share/dictation` is `0700`, the databases `0600`, and the next meeting's note `0600` (`stat -f %Sp` on named files, so no note's name is printed);
  - E10: Rename, and Add notes… of several notes, as before.

## 12. My calls (not confirmed one by one)

- **The anchor for changes from People** is the top line of the transcript on screen (§4.2): the author decided only Give; Delete line and naming were to be checked.
- **A paragraph that takes the given line** keeps its first line in place (§4.2).
- **Recognise voices again is in the row's right-click menu too**, since it is the same menu.
- **`declined` is respected** by recognition (§6.1).
- **What the alert says** (§6.2), with the names it gave.
- **Shares count the store's words for a line not paired** (§8), so they agree with People's Who talked how much.
- **Tightening the data folder at every launch**, not only when it is made (§7.2).
- **People's chosen person stays on the main thread** (§9): `presences` is an index search, under a millisecond.

## 13. The state today

- `FinishedMeeting` (`MeetingsView.swift`): People and the transcript in one `ScrollView`; runs identified by the index of their first row; `highlighted` is a `@State` set.
- `MeetingsModel.giveToNewPerson` returns nothing; `load()` reads `people`, `lines` and `knownNames` on the main thread and the note off it; `rename` and `addNotes` read their notes on the main thread.
- `MeetingStore.recognise` returns a count and is called only by `AppHost.recognisePeople`, when a transcript is ready and Remember voices is on.
- `MeetingPage.page` counts the words of paired entries only.
- `PeopleModel.reload()` reads `meetings()` and `summaries()` on the main thread.
- `SQLiteFile.open`, `MeetingNames.save`, `FailedAudio.keep`, `MeetingSession`, `NoteWriter` and `AppHost.start` make their files and folders with macOS's defaults (`0644`, `0755`).
