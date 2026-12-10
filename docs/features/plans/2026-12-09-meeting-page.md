# Meeting page: steady edits, voices again, private data: implementation plan

**Goal:**
- Give this line to and Delete line keep the clicked line where it was on screen; a change from People keeps the top line of the transcript, when the transcript fills the top of the screen.
- A new person is highlighted.
- Recognise voices again in a meeting's ⋯ menu, which says who it named or why nobody.
- The data folder `0700`; the databases, Shepit's files under the data folder and new notes `0600`.
- Word shares count every stored line; one meeting's reads, People's list, Rename, Add notes… and Copy leave the main thread.

**Architecture:**
- **`ShepitCore`:**
  - `MeetingPage`: shares by stored line (§8); `topAnchor`, `anchor(deleting:…)` and `kept(…)`, the rule of §4.2 as pure functions; `recognised(_:)`, the alert's text (§6.2).
  - `MeetingStore.read(in:_:)`: reads on a connection of their own, off the main thread. `MeetingStore.recognise` returns a `Recognition` and leaves out `declined` pairs and people already in the meeting.
  - `OwnerOnly` (new): a folder made `0700` (or tightened), a file set `0600`.
- **The app:**
  - `FinishedMeeting`: a `ScrollViewReader`, runs identified by place, each drawn run reporting its frame into a holder that doesn't redraw the page, the anchor taken when a change starts and one `scrollTo` when its page arrives; the new person highlighted.
  - `MeetingsModel`: counts the changes it starts (`edits`) and the pages it reads (`reads`); `giveToNewPerson` returns the key; `recogniseAgain`; `load()` reads the store with the note off the main thread; Rename, Add notes… and Copy read their notes off the main thread first.
  - `MeetingMenu`: Recognise voices again. `PeopleModel.reload()` reads off the main thread. `AppHost.start` tightens the data folder.

**Spec:** `docs/features/specs/2026-12-09-meeting-page-design.md` ("the spec"; section numbers refer to it). Approved by the author on 2026-12-09; §4.2, §4.3, §6.1, §6.2, §7.2, §9 and §10 sharpened by the plan review on 2026-12-10.

**Branch:** `meeting-page`, from `ideas-2026-12-08`. It holds that branch's six backlog commits (221e8ab…e3b1e5a, `docs/future-ideas.md` only), which reach `main` with this part's pull request.

## Execution notes

**Task 2 is risky:** it changes how the meeting page scrolls, and SwiftUI's lazy stacks are where the jump likely comes from. Its reviewer reads every caller of `MeetingsModel.edit` and the view's `onChange` and geometry code, and checks that nothing scrolls without a change the author made.

**Task 4 is risky:** People's list moves to a connection of its own. Its reviewer checks every caller of `PeopleModel.reload()` (`selection`, `merge`, `apply`, `describe`, `WindowSections`, `PeopleView`), that a cancelled read never writes, and that a background connection never creates a missing file.

**Looking without installing (Task 2's gate).** `scripts/install.sh` quits the running Shepit, so the first gate uses the debug build (`swift build --package-path app`, then `app/.build/debug/Shepit`) on a test home (`DICTATION_HOME`), as the Dictionary look's gate did. The installed Shepit takes the same hotkeys, so Claude asks the author to quit it first (a transcript may be running). With the author's leave, Claude also looks at the test home's window itself with computer use before the author does; only the test home is ever on screen for that. The debug build may ask for Accessibility (`MeetingApps.keepAccessibilityBuilt()`): a security setting, so the author answers it, and the window works without it.

**The test home** is made in the scratchpad by a script: `.config/dictation/settings.json` from `examples/settings.json` with every call mode `off`; and two made-up notes in its meetings folder, one of about 300 entries over an hour among `Me` and Person 1–5, texts of 3–40 words from a made-up word list, with runs of one person 1–3 s apart so Join lines makes paragraphs, and two `⚠` lines. The author lists them with Add notes… at the gate. Never the author's own `~/.config/dictation` or `~/.local/share/dictation`.

**Two gates:** Task 2 (the debug build: E1–E6) and Task 6 (the installed app: E1–E10 on the author's own meetings). Claude asks before quitting Shepit and before installing.

**Real data** is read only with `sqlite3 -readonly`, in counts; permissions are read with `stat -f %Sp` on named files, so no note's name is printed.

**What the plan review found** (2026-12-10; the critic and the improver), and was taken into the tasks below:
- **The anchor is taken when a change starts** (both): `MeetingsModel.edit` reads the note off the main thread before its change, so a counter bumped at its start reaches the view while the old page is still drawn. This covers every change from People with no code at each caller, and drops the question whether `onChange` of the page sees the old tops.
- **People on screen means no anchor** (the critic): the spec keeps the page as it is when People is on screen, which the first plan didn't build; now `topAnchor` gives nil unless the transcript fills the top of the screen, with a test and E6.
- **A failed change drops its anchor** (the critic): the anchor is used or dropped by the next page the model reads (`reads`), which a failed change reads too.
- **Delete line in a second with two lines** (the critic): the next line's place moves down by one order when an earlier line of its second goes, so `anchor(deleting:)` gives its place as it will be; and it takes the next line shown, so Only highlighted people doesn't lose it.
- **One `scrollTo`, no correcting loop** (the improver; the critic found the loop's rules incomplete): a second, correcting scroll only if the gate shows a joined paragraph missing its place. `unitY` passes values outside 0…1 as they are (a paragraph's first line above the screen); E2 checks it at the gate.
- **One meeting's reads off the main thread before the first gate** (the improver): the gate then sees the final timing of a new page. Task 1 does it.
- **`MeetingStore.read(in:_:)`, one helper** for reads on a connection of their own (the improver; the critic found the spec's two statics unbuilt): the spec's §10 says so now.
- **`PeopleModel.reload()` returns its `Task`** and cancels the one before, as `MeetingsModel.load()` does (the improver): its callers stay as they are; `apply` awaits it after the change instead of `defer`.
- **Tests that can fail** (the critic): no "newer read wins" tests that pass either way; the cancelling is the pattern `load()` already uses.
- **Recognition** (the critic): nobody is named as a person already in the meeting (a voice split in two would show one name twice), except you; the last reason is worded "No saved voice is a sure match for theirs", which is true also when the match was declined or already in the meeting. The reasons come from reads the store has (the improver); one new SQL statement, `declined` by meeting.
- **Permissions after every write** of `meeting-names.json`, the failed audio and `active-meeting` (the improver), so files made before this version are tightened; a meetings folder made by Open meetings folder is `0700` too (the critic); Copy reads its note off the main thread (the critic).
- **Smaller:** the `chmod` of a database before its schema runs; `onGeometryChange`'s one-argument action, the only one on macOS 14; the two `recognise(new) == …` tests in `MeetingVoicesTests` (lines 75, 81) become `.named.count`; one `warm(_:)` for the reads of notes before a change; Task 4 of the first plan (word shares) joins Recognise voices again, which edits the same files; E10 waits for the installed app.
- **Left as they are:** a note made `0644` and set `0600` a moment later (the folder is `0700` by default, and `createFile` loses the reason of a failure the session reports); `chmod` following a symlinked data folder or file (still Shepit's data); a missing parent of a folder the author picked made `0700` (only when Shepit makes it); `umask` for the whole app (it would change files the spec leaves alone); `scrollPosition(id:)` tried first (the anchor is the clicked line, not the top one).

## Global constraints

- **No new schema version** of `meetings.sqlite`: one new read, a meeting's `declined` rows (`WHERE meeting = ?`, the primary key's first column), with `EXPLAIN QUERY PLAN` in Task 3's review.
- **The author's `settings.json`** isn't written by code or tests; test data lives in temporary folders and `UserDefaults` suites of their own (`docs/process.md` §4).
- **No call content** in a log, a file or a message; the alert names only people.
- **No network, no new permission.** No change of permissions on a folder the author picked, nor on `~/.config/dictation`.
- **macOS 14.2:** `onGeometryChange` with the one-argument action and `ScrollViewReader` only; no macOS 15 scroll API.

## Review focus

1. **The page keeps its place** (Task 2): the anchor taken while the old page is drawn; the run that holds the line after Give, a join and Delete; no anchor with People on screen; a failed change and a page read without a change don't scroll; another meeting chosen doesn't scroll.
2. **Recognition** (Task 3): never a named person changed; never a declined pair or someone already in the meeting named; you merged as before; the reasons' order; the ready panel's count as before; the item greyed while Remember voices is off.
3. **Reads off the main thread** (Tasks 1 and 4): a cancelled read never writes; no file created by a read; the page and People's list right after a change.
4. **Owner-only** (Task 5): only Shepit's own folder tightened; files `0600` after an atomic rewrite, after every write of Shepit's own files and in SQLite's journal; a failed `chmod` doesn't stop Shepit.

## File structure

```
app/Sources/ShepitCore/MeetingStore.swift         read(in:_:) (Task 1)
app/Sources/ShepitCore/MeetingPage.swift          the anchor functions (Task 2), shares and recognised text (Task 3)
app/Sources/ShepitCore/MeetingStore+Voices.swift  Recognition (Task 3)
app/Sources/ShepitCore/OwnerOnly.swift            new (Task 5)
app/Sources/ShepitCore/SQLiteFile.swift, MeetingNames.swift, FailedAudio.swift, MeetingSession.swift, MeetingNote.swift   (Task 5)
app/Sources/Shepit/Window/MeetingsView.swift      FinishedMeeting (Tasks 1, 2), MeetingMenu (Task 3), Copy (Task 4)
app/Sources/Shepit/Window/MeetingsModel.swift     Tasks 1–4
app/Sources/Shepit/Window/PeopleModel.swift, Warm.swift (new)   Task 4
app/Sources/Shepit/AppHost.swift, AppHost+Meetings.swift   Tasks 3, 5
app/Tests/ShepitCoreTests/MeetingStoreTests.swift, MeetingPageTests.swift, MeetingVoicesTests.swift, OwnerOnlyTests.swift (new), SQLiteFileTests.swift, MeetingNamesTests.swift, FailedAudioTests.swift, MeetingSessionTests.swift
app/Tests/ShepitTests/MeetingsModelTests.swift, PeopleModelTests.swift
docs/manual-test-checklist.md (E1–E10 written with this plan; results in Tasks 2 and 6)
README.md, docs/architecture.md, docs/future-ideas.md, app/Resources/Info.plist, docs/releases/0.10.0.md   (Task 7)
```

---

### Task 1: A new person is highlighted; one meeting's reads off the main thread (spec §5, §9)

- **Tests first:**
  - **`MeetingStoreTests`:** `read(in:_:)` gives the same people and lines as the store's own connection, and leaves a missing file missing.
  - **`MeetingsModelTests`:**
    - `giveToNewPersonReturnsTheNewPerson`: giving `10:00:05` to a new person returns `"Person 3"`, and the line is theirs in the store and the note;
    - with the note made read-only (as `aNoteThatCannotBeWrittenChangesNothing` does), it returns nil and the store has no `Person 3`;
    - after `reload()`, `await model.reading?.value` gives the page with its people and suggestions.
- **The change:**
  - `MeetingStore.read<T: Sendable>(in file: URL, _ body: @Sendable @escaping (MeetingStore) throws -> T) async throws -> T`: `Task.detached { try body(MeetingStore(file: file)) }.value`.
  - `MeetingsModel.load()`: one detached read of the note and, on a connection of its own, `people`, `lines` and `knownNames`; the page built on the main actor as now. `reading` becomes `@ObservationIgnored private(set)`.
  - `MeetingsModel.edit` returns a discardable `Bool`, true when the body ran without an error. `giveToNewPerson(_:line:) async -> String?` returns the key made inside the change, or nil.
  - `FinishedMeeting.givePopover`'s New person: `Task { if let key = await model.giveToNewPerson(…) { highlighted.insert(key) } }`.
- `make test` green. Commit `Meetings: a new person is highlighted; a meeting's reads off the main thread`.

### Task 2: GATE — the page keeps its place (spec §4) (risky; the author looks at the debug build)

- **Tests first** (`MeetingPageTests`), on rows with places and runs from `paragraphs`:
  - `topAnchor(tops:)`, the drawn runs' first places and tops: the first run whose top is on screen (`top >= 0`) when some run starts above the screen (`top < 0`); nil when none does (People or the name on screen);
  - `kept(place:top:rows:runs:tops:)`: a given line that stays a run of its own keeps its own top; one that joins the paragraph above gives that paragraph's first line's old top; one that joins the lines below starts the run and keeps its own top; a run not among `runs` (Only highlighted people) gives nil; a place no longer in the rows gives nil;
  - `anchor(deleting:top:rows:shown:before:)`: the next shown row with a place, with the deleted row's top; when it is in the same second after the deleted one, its order one less; for the last shown row, the one before with its own top (nil when not known);
- **The change, `ShepitCore`:** the four functions in `MeetingPage.swift`, in `Double`s and `Place`s (no new type).
- **The change, the app:**
  - **`MeetingsModel`:** `private(set) var edits = 0`, bumped at the start of `edit`, before its read of the note; `private(set) var reads = 0`, bumped each time `load()` sets a page or `.missing`.
  - **Identity:** `enum RunID: Hashable { case line(MeetingNote.Place), row(Int) }`, a run's first row's place or, with none, its index; `ForEach(…, id:)` uses it.
  - **Where the runs are:** a `final class TranscriptLayout` (not `@Observable`) in `@State`: `frames: [RunID: CGRect]`, `viewport: CGFloat`, `clicked` and `anchor` (a place and a top). Each run: `.onGeometryChange(for: CGRect.self) { $0.frame(in: .named("page")) } action: { layout.frames[id] = $0 }` and `.onDisappear` removing it. The `ScrollView` gets `.coordinateSpace(.named("page"))` and reports its height the same way.
  - **The anchor:** Give and New person set `layout.clicked` to the clicked line and its run's top before they call the model; Delete line sets it from `anchor(deleting:…)`. `.onChange(of: model.edits)` takes `layout.anchor = layout.clicked ?? topAnchor(…)` and clears `clicked`.
  - **The scroll back:** the `ScrollView` sits in a `ScrollViewReader`. `.onChange(of: model.reads)`: with an anchor, `kept(…)` with the runs as drawn and the old tops by place, then one `proxy.scrollTo` to a zero-height mark at the run's top, anchor point `y = top / viewport` (also below 0 or above 1), so the run's new height doesn't matter; the anchor is cleared either way. (Written first with the run's own id and its last known height, `top / (viewport − height)`: at the gate a joined paragraph, taller now, landed higher, the more so the more text.)
- **The gate:** Claude makes the test home, asks the author to quit the installed Shepit, and starts the debug build on it. With the author's leave Claude first looks itself (computer use, the test home only). The author lists the notes with Add notes… and goes through E1–E6 with Join lines off and on, E2 with the paragraph above half off the screen. A miss of a joined paragraph gets the correcting `scrollTo` here. Remarks are fixed in this task.
- `make test` green. Commit `Meetings: the page keeps the line you acted on where it was`, with the author's words in Progress.

### Task 3: Recognise voices again; word shares count every stored line (spec §6, §8)

- **Tests first:**
  - **`MeetingVoicesTests`** (the store as `aNewMeetingsPeopleAreNamedByVoiceInTheNoteToo` builds it):
    - `recognise` returns who it named, in the meeting's order, with the person's name, and `isYou` for a merge into you; lines 75 and 81 become `.named.count == 1` and `== 0`;
    - a pair in `declined` isn't named, and its key stays unnamed;
    - an unnamed Person 4 whose voice is Olena's, in a meeting where Person 1 is Olena by hand, stays unnamed;
    - each reason for nobody: everyone has a name (`everyoneNamed`); the unnamed people have no samples (`noVoices`); fewer than 3 (`tooFewSamples`); samples but no sure match (`noSureMatch`).
  - **`MeetingPageTests`:**
    - `recognised(_:)`: "Recognised 1 person" / "Recognised 2 people" with "Person 3 is Olena. Person 5 is Taras." and "Person 2 is you."; "Nobody recognised" with each reason's sentence (spec §6.2);
    - shares: an entry whose second was edited counts its stored line's words; one whose text was edited counts its text; a stored line with `words` nil and no entry counts nothing; an entry with no stored line counts for nobody; `peopleRowsShowWhoHasLinesWithSharesOfWords` unchanged.
  - **`MeetingsModelTests`:** with Remember voices on, `recogniseAgain` where everyone has a name sets "Nobody recognised" / "Everyone here has a name."; with it off, nothing.
- **The change:**
  - `MeetingStore.Recognition` (`named: [Named]`, `Named { key, name, isYou }`; `why: Why?`, `Why { everyoneNamed, noVoices, tooFewSamples, noSureMatch }`), returned by `recognise(_:prints:)`. It drops links of the meeting's `declined` rows (`SELECT key, person FROM declined WHERE meeting = ?`) and links to a person another key of the meeting has (not You). With nothing applied, the reason comes from `people` and `lines` (an unnamed key with lines) and `unnamedVoices` (keys with samples, and how many).
  - `MeetingPage.recognised(_:) -> (title: String, message: String)`.
  - `MeetingPage.page`: after the paired entries, every stored line no entry paired adds `line.words ?? 0` to its `current`.
  - `AppHost.recognisePeople` returns `recognise(…).named.count`.
  - `MeetingsModel.remembersVoices` and `recogniseAgain(_ id:) async`: the prints off the main thread (`MeetingStore.prints(in:except:)`), then `edit(id) { result = try store.recognise($0, prints:) }`, then the notice from `recognised`. Nothing while Remember voices is off.
  - `MeetingMenu`: after Copy path and a divider, `Button(remembers ? "Recognise voices again" : "Recognise voices again (Remember voices is off)")`, disabled while off or for a missing note.
- `make test` green. Commit `Meetings: Recognise voices again, which says who or why nobody; shares count every stored line`.

### Task 4: People's list, Rename, Add notes… and Copy off the main thread (spec §9) (risky)

- **Tests first:**
  - **`PeopleModelTests`:** each `model.reload()` whose result a test reads becomes `await model.reload().value`; the tests of changes (`rename`, `merge`, `answer`) read the list after the `await`, as now.
  - **`MeetingsModelTests`:** `rename` (now `async`) renames the note and its file as before; `add(notes:)` adds two notes and skips one already listed, with the notice; `copyText` (now `async`) gives the joined text as before.
- **The change:**
  - `Window/Warm.swift`: `func warm(_ urls: [URL]) async`, the read of notes off the main thread that `MeetingsModel.edit` and `PeopleModel.apply` each have now; both use it.
  - `PeopleModel.reload() -> Task<Void, Never>` (discardable): cancels the read before; `MeetingStore.read(in:) { (try $0.meetings(), try $0.summaries()) }`; nothing written when cancelled; then `tally()` and `suggest()`. `apply` runs the change, then `suggestions = []` and `await reload().value` (no `defer`).
  - `MeetingsModel.rename(_:typed:) async`: `warm` first; the view calls it in a `Task`. `addNotes()` picks the files, then `add(notes:) async` warms them and adds them as now. `copyText(_:) async` reads the note off the main thread; `FinishedMeeting.copy` calls it in a `Task`.
- `make test` green. Commit `People's list, Rename, Add notes… and Copy off the main thread`.

### Task 5: Owner-only data (spec §7)

- **Tests first:**
  - **`OwnerOnlyTests`** (new): `folder` makes a missing folder and its missing parents `0700`; leaves an existing `0755` folder as it is; with `tighten`, makes it `0700`; `file` turns `0644` into `0600`, keeps `0600`, does nothing for a missing file.
  - **`SQLiteFileTests`:** a new file is `0600` and the folder it makes `0700`; a `0644` file becomes `0600` when opened; the `-journal` inside a transaction is `0600`.
  - **`MeetingNamesTests`:** a saved file is `0600`, also one that was `0644` before. **`FailedAudioTests`:** a kept file is `0600`. **`MeetingSessionTests`:** `active-meeting` and the note are `0600`, and so is a note made again mid-call. **`MeetingStoreTests`:** a `0600` note stays `0600` after `change`.
- **The change:** `OwnerOnly.swift` (`folder(_:tighten:)`, `file(_:)`); `SQLiteFile.open` makes a missing folder with it and sets the file right after `sqlite3_open`, before the schema (a failed `chmod` is ignored); `MeetingNames.save`, `FailedAudio.keep` and `MeetingSession` (`active-meeting`) set their files after every write; `NoteWriter.create` and `append`'s new note set theirs; their folders and Open meetings folder's are made with `folder`; `AppHost.start` calls `OwnerOnly.folder(Paths.dataDir, tighten: true)`.
- `make test` green. Commit `Data: the data folder 0700, the databases, Shepit's files and new notes 0600`.

### Task 6: GATE — the installed app and the manual checks

- Ask the author, then `scripts/install.sh`. The author goes through E1–E10 on their own meetings; Claude reads nothing of them but counts and the people the alert names, as the author reports.
- **E7:** a voice the author named in a recent meeting, Recognise voices again in an older one where it spoke (within 30 days, recorded with Remember voices on).
- **E9:** Claude runs `stat -f '%Sp'` on `~/.local/share/dictation`, its databases and the newest note (no names printed).
- Remarks are fixed in this task, before the docs.

### Task 7: Docs and version (end of branch, `docs/process.md` §5)

- README: Recognise voices again (where, what it needs, its limits); the data folder and files owner-only.
- `docs/architecture.md`: the Data part (`OwnerOnly`, `MeetingStore.read`), Meetings (keeping the place, reads off the main thread, word shares), Voices and People (Recognise voices again, `declined`, someone already in the meeting), and the part's row in the table.
- `docs/future-ideas.md`: Next item 0 to "Done lately"; the four "New ideas" entries marked done; "Meetings: left open" and "Query plans: left open" items crossed out; the redo ideas of spec §2 as "New ideas" items of their own; "Meeting page: left open" with what the build leaves.
- Version 0.10.0 in `Info.plist` and `docs/releases/0.10.0.md`.
- Then the end-of-branch reviews (`docs/process.md` §5), the author's thermo-nuclear review, the backlog page's card `meeting-page-and-data`, and the question "open the PR?".

## Open questions

- Task 2: whether naming a person or Merge into moves the page today, seen at the gate.
- Task 2: whether a joined paragraph needs a correcting `scrollTo`, and whether `scrollTo` takes an anchor point outside 0…1 as asked (E2).

## Progress

- 2026-12-09: the spec approved by the author; this plan written; E1–E10 written in `docs/manual-test-checklist.md`.
- 2026-12-10: the plan reviewed by the critic and the improver ("What the plan review found"); the spec sharpened to match.
- 2026-12-10, Task 1 done. `MeetingStore.read(in:_:)`; `MeetingsModel.load()` reads the note and `people`, `lines` and `knownNames` in one read off the main thread, on a connection of its own; `edit` and `change` return whether the change ran; `giveToNewPerson` returns the new key and New person highlights it. `make test` green (770 tests). The task reviewer found nothing to fix; left: no test that a cancelled read writes nothing (the guard is the one `load()` had), nor of `giveToNewPerson`'s nil for a note gone since it was opened (`edit`'s branch is tested by another change).
- 2026-12-10, Task 2 done. `MeetingsModel.edits` and `reads`; `MeetingPage.topAnchor`, `anchor(deleting:…)` and `kept(…)`; `FinishedMeeting` takes the anchor when a change starts and scrolls once when its page is read. The task reviewer's two findings fixed (a missing note's read now ends a change's anchor; a failed change doesn't scroll). The gate on the debug build, test home: E1, E3, E4, E5 passed at once. E2: the paragraph above jumped up, the more the longer it was, because the run was scrolled to with its old height; now each run has a zero-height mark at its top and the scroll goes to it, `y = top / viewport` (`unitY` dropped). Then the author: "все класно працює". E6 passed ("все працює, все добре"). The first try of E6's scrolled case hung the debug build once, before the name was saved: the main thread busy in SwiftUI's `LazyLayoutViewCache.signalPrefetch()`, the transcript's `LazyVStack` re-placing its runs without end, no frame changing. Not seen again in the author's second try, in scripted replays (the name typed, the page scrolled, Enter, in a key window; the whole page scrolled through while editing) or in a standalone copy of the layout. Left open: the gate on the installed app (Task 6) watches for it, and Task 7 writes it in "Meeting page: left open" if it is not seen. `make test` green.
- 2026-12-10, Task 3 done. `MeetingStore.Recognition` (who was named, in the meeting's order, or why nobody); `recognise` skips the meeting's `declined` pairs and people another key of the meeting has (not You); `MeetingPage.recognised(_:)`; shares count every stored line once (an unpaired one by its stored `words`); `MeetingsModel.recogniseAgain`, its alert shown after the page is read; the menu item after Copy path, greyed out while Remember voices is off. `make test` green (781 tests). The task reviewer found nothing to fix. Left, as known limits: a declined pair is dropped after a print went to the closest key, so a second key that also matches that person isn't named in its place (rare, and on the safe side); the item's label follows Remember voices when the menu is drawn again, not the moment it changes in Settings.
- 2026-12-10, Task 4 done. `Window/Warm.swift` (`warm(_:)`), used by `MeetingsModel.edit`, `rename`, `add(notes:)` and `PeopleModel.apply`; `PeopleModel.reload()` reads the list on a connection of its own and returns its task, a newer read cancelling the one before; `apply` awaits it; `copyText` reads the note off the main thread. `make test` green (783 tests). The task reviewer's finding fixed: Rename looks the meeting up again after its read (renamed again, moved or removed meanwhile). Its suggested test that a newer People read wins was racy (both reads end on their own threads) and is not kept. Left as it is: the People list is empty for a moment on its first appearance, until the read ends.
- 2026-12-10, Task 5 done. `OwnerOnly.swift` (`folder(_:tighten:)`, `file(_:)`); `SQLiteFile.open` sets the file 0600 right after `sqlite3_open` (which makes it at once), before the schema, and its `-journal` follows; `MeetingNames.save`, `FailedAudio.keep`, `active-meeting` and the notes `NoteWriter` makes (also again mid-call) set 0600 after every write; the folders they make, and Open meetings folder's, 0700; `AppHost.start` tightens the data folder. `make test` green (791 tests). The task reviewer found no gap; its one finding fixed: a file where a folder should be throws again, as `createDirectory` did (Open meetings folder's alert). Left: a new file is 0644 for the moment between its write and the `chmod`, inside a 0700 folder Shepit made, except a note re-created in a looser meetings folder the author picked; a symlinked data folder's target is set 0700 at each launch.
- 2026-12-10, Task 6, the gate on the installed app. E1–E6 passed on the author's meetings, with no hang ("все працює класно"). E7: no meeting of the last 30 days has a person without a name; Recognise voices again said "Nobody recognised" with its reason; E7 is left for the people who use the release. E8's greyed item not checked. E9 by Claude: the data folder `drwx------`, `meetings.sqlite`, `stats.sqlite` and `meeting-names.json` `-rw-------`; `dictations.sqlite` and a new note wait for the next dictation and meeting. E10 not checked (the author: no need; tests cover it). Put off in the checklist's "Meeting page" part. The author's remark: after Enter in a person's name field it wasn't clear the name was saved, as the field stayed edited; now Enter and a name picked from the list leave the field (checked in a standalone copy of the field: one save, then not edited).
- 2026-12-10, Task 7: README, `docs/architecture.md`, `docs/future-ideas.md`, version 0.10.0 and `docs/releases/0.10.0.md`. The end-of-branch reviews: the code reviewer found five points, the security reviewer four, nothing above medium. The author took 1, 2, 3, 4 and 6, and asked for 9 too ("Чому ти не хочеш вирішити і 9 пункт теж?"): (1) the page now keeps its place by `MeetingsModel.changed`, whether the last change ran, not by the notice, which Recognise voices again shows after a change that ran; (2) a line that joins a paragraph whose first line was off the screen keeps the next run drawn where it was, not the paragraph's top at the line's; (3) every `edit` bumps `edits` and ends in a read, also one that can't start, so no anchor is left over; (4) Rename says so when its note went while it was read; (6) a note Shepit makes is created 0600 from its first byte (`OwnerOnly.create`, `open` with that mode), and a link in its place is refused; (9) the system log gets an error's kind and code only (`loggable`), not its message, which could name a note. Left: People's list a moment old after Merge into (5), a symlinked data folder's target set 0700 (7), and the anchor of Delete all their lines (out of reach while the transcript fills the top). `make test` green (794 tests).
- 2026-12-10, the author's `/thermo-nuclear-code-quality-review` of the branch: six points; the author took 1–5 ("Як радиш"). (1) `edit` ends one way, `defer { changed = …; load() }`; (2) `edit`, `change` and `MeetingStore.change` return what the change returned, so `giveToNewPerson` and `recogniseAgain` keep no outer variables; (3) the name field leaves with `abortEditing()`, no flag (checked in a standalone copy: one save, the name kept); (4) `TranscriptLayout` holds the anchor's life (`hold`, `changeStarted`, `pageRead`), the popover's buttons one line each; (5) `MeetingPage.Anchor` in place of the `(place, top)` tuples. Left: (6) `recognise`'s reasons in a function of their own. Weighed and not taken: `scrollPosition(id:)` for keeping the place, which a standalone test showed jumping 41 pt when the page was scrolled part-way into a row. `make test` green (794 tests).
- 2026-12-10, the last check on the installed app (`f50e1a4`): Enter in a person's name field, Give and Delete line passed (the author: "Все працює"). The build's one warning, from Task 2 (the scroll view's coordinate space name read in a `Sendable` closure), fixed. E9: `dictations.sqlite` now `-rw-------`; no meeting recorded since the install, so the new note's check waits for the next meeting. `make test` green (794 tests).
