# Meeting page: steady edits, voices again, private data: implementation plan

**Goal:**
- Give this line to and Delete line keep the clicked line where it was on screen; a change from People keeps the top line of the transcript on screen.
- A new person is highlighted.
- Recognise voices again in a meeting's ⋯ menu, which says who it named or why nobody.
- The data folder `0700`; the databases, Shepit's files under the data folder and new notes `0600`.
- Word shares count every stored line; the remaining reads of one meeting, People's list, Rename and Add notes… leave the main thread.

**Architecture:**
- **`ShepitCore`:**
  - `MeetingPage`: the shares by stored line (§8); `Anchor`, `anchor(deleting:…)`, `kept(…)` and `unitY(…)`, the rule of §4.2 as pure functions; `recognised(_:)`, the alert's text (§6.2).
  - `MeetingStore.recognise` returns a `Recognition` (who it named, or why nobody) and leaves out `declined` pairs.
  - `OwnerOnly` (new): a folder made `0700` (or tightened), a file set `0600`; called where Shepit makes its files.
- **The app:**
  - `FinishedMeeting`: a `ScrollViewReader`, runs identified by place, each drawn run reporting its frame into a holder that doesn't redraw the page, and the scroll back when a new page arrives; the new person highlighted.
  - `MeetingsModel`: `giveToNewPerson` returns the key; `recogniseAgain`; `load()` reads the store with the note off the main thread; `rename` and `addNotes` read their notes off the main thread first.
  - `MeetingMenu`: Recognise voices again. `PeopleModel.reload()` becomes `async` and reads off the main thread. `AppHost.start` tightens the data folder.

**Spec:** `docs/features/specs/2026-12-09-meeting-page-design.md` ("the spec"; section numbers refer to it). Approved by the author on 2026-12-09.

**Branch:** `meeting-page`, from `ideas-2026-12-08`. It holds that branch's six backlog commits (221e8ab…e3b1e5a, `docs/future-ideas.md` only), which reach `main` with this part's pull request.

## Execution notes

**Task 2 is risky:** it changes how the meeting page scrolls, and SwiftUI's lazy stacks are where the jump likely comes from. Its reviewer reads every caller of `MeetingsModel.give`, `giveToNewPerson`, `delete`, `name`, `merge`, `answer` and `applyNames`, and the view's `onChange` and geometry code for a loop of scrolls.

**Task 5 is risky:** reads move to connections of their own. Its reviewer checks that an older read never replaces a newer one, that a background connection never creates a missing file, and that the tests that read `PeopleModel.people` right after a change still wait for the read.

**Looking without installing (Task 2's gate).** `scripts/install.sh` quits the running Shepit, so the first gate uses the debug build (`swift build --package-path app`, then `app/.build/debug/Shepit`) on a test home (`DICTATION_HOME`), as the Dictionary look's gate did. The installed Shepit takes the same hotkeys, so Claude asks the author to quit it first (a transcript may be running). With the author's leave, Claude also looks at the test home's window itself with computer use before the author does; only the test home is ever on screen for that.

**The test home** is made in the scratchpad by a script: `.config/dictation/settings.json` from `examples/settings.json` with every call mode `off`; and a made-up note in its meetings folder, about 300 entries over an hour among `Me` and Person 1–5, texts of 3–40 words from a made-up word list, with runs of one person 1–3 s apart so Join lines makes paragraphs, and a few `⚠` lines. The author lists it with Add notes… at the gate (E10 too). Never the author's own `~/.config/dictation` or `~/.local/share/dictation`.

**Two gates:** Task 2 (the debug build: E1–E6, E10) and Task 7 (the installed app: E1–E10 on the author's own meetings). Claude asks before quitting Shepit and before installing.

**Real data** is read only with `sqlite3 -readonly`, in counts; `ls -l` on the data folder shows names and permissions only.

## Global constraints

- **No new schema version** of `meetings.sqlite`: two new reads (a meeting's `declined` rows; its unnamed people with lines), each with `EXPLAIN QUERY PLAN` in its task's review.
- **The author's `settings.json`** isn't written by code or tests; test data lives in temporary folders and `UserDefaults` suites of their own (`docs/process.md` §4).
- **No call content** in a log, a file or a message; the alert names only people.
- **No network, no new permission.** No change of permissions on a folder the author picked, nor on `~/.config/dictation`.
- **macOS 14.2:** `onGeometryChange` and `ScrollViewReader` only (both there on 14.2); no macOS 15 scroll API.

## Review focus

1. **The page keeps its place** (Task 2): the anchor is taken from the tops as they were before the new page is laid out; the run that holds the line after Give, a join and Delete; Only highlighted people and unpaired lines give no scroll; at most a few correcting scrolls, never a loop; another meeting chosen doesn't scroll.
2. **Recognition** (Task 3): never a named person changed; a declined pair never named; the reasons' order; the ready panel's count as before; the item greyed while Remember voices is off.
3. **Reads off the main thread** (Task 5): a newer read always wins; no file created by a read; the page and People's list right after a change.
4. **Owner-only** (Task 6): only Shepit's own folder tightened; files `0600` after an atomic rewrite and after SQLite's journal; a failed `chmod` doesn't stop Shepit.

## File structure

```
app/Sources/ShepitCore/MeetingPage.swift          shares (Task 4), Anchor and kept (Task 2), recognised text (Task 3)
app/Sources/ShepitCore/MeetingStore+Voices.swift  Recognition, declined (Task 3)
app/Sources/ShepitCore/OwnerOnly.swift            new (Task 6)
app/Sources/ShepitCore/SQLiteFile.swift, MeetingNames.swift, FailedAudio.swift, MeetingSession.swift, MeetingNote.swift   (Task 6)
app/Sources/Shepit/Window/MeetingsView.swift      FinishedMeeting (Tasks 1, 2), MeetingMenu (Task 3)
app/Sources/Shepit/Window/MeetingsModel.swift     Tasks 1, 3, 5
app/Sources/Shepit/Window/PeopleModel.swift, PeopleView.swift, MainWindow.swift   Task 5
app/Sources/Shepit/AppHost.swift, AppHost+Meetings.swift   Tasks 3, 6
app/Tests/ShepitCoreTests/MeetingPageTests.swift, MeetingVoicesTests.swift, OwnerOnlyTests.swift (new), SQLiteFileTests.swift, MeetingNamesTests.swift, FailedAudioTests.swift, MeetingSessionTests.swift
app/Tests/ShepitTests/MeetingsModelTests.swift, PeopleModelTests.swift
docs/manual-test-checklist.md (E1–E10 written with this plan; results in Tasks 2 and 7)
README.md, docs/architecture.md, docs/future-ideas.md, app/Resources/Info.plist, docs/releases/0.10.0.md   (Task 8)
```

---

### Task 1: A new person is highlighted (spec §5)

- **Tests first** (`MeetingsModelTests`):
  - `giveToNewPersonReturnsTheNewPerson`: on the rig's meeting, giving `10:00:05` to a new person returns `"Person 3"` and the line is theirs in the store and the note;
  - with the note made read-only (as `aNoteThatCannotBeWrittenChangesNothing` does), it returns nil and the store has no `Person 3`.
- **The change:**
  - `MeetingsModel.giveToNewPerson(_:line:) async -> String?`: the key made inside the change, returned only when `edit` ran the body without an error (`edit` gets a `Bool` result, discardable, true when the body ran and didn't throw).
  - `FinishedMeeting.givePopover`'s New person: `Task { if let key = await model.giveToNewPerson(…) { highlighted.insert(key) } }`.
- `make test` green. Commit `Meetings: a new person is highlighted`.

### Task 2: GATE — the page keeps its place (spec §4) (risky; the author looks at the debug build)

- **Tests first** (`MeetingPageTests`), on a page of rows with places and runs from `paragraphs`:
  - `kept`: a line given that stays a run of its own keeps its own top; a line that joins the paragraph above gives that paragraph's first line's old top; one that joins the lines below starts the run and keeps its own top; a line whose run is not among `runs` (filtered) gives nil; an anchor place no longer in the rows gives nil;
  - `anchor(deleting:)`: the next row's place with the deleted row's top; for the last row, the row before with its own top, nil when that top isn't known; a next row with no place (`⚠`) is passed over to the next with one;
  - `unitY`: `top / (viewport − height)` for a row inside the viewport; nil for a row as tall as the viewport or taller.
- **The change, `ShepitCore`:** in `MeetingPage.swift`, `public struct Anchor { place, top }` (`Double`s, no CoreGraphics), `anchor(deleting:top:rows:before:)`, `kept(_:rows:runs:tops:) -> (run: Range<Int>, top: Double)?` and `unitY(top:height:viewport:)`.
- **The change, `FinishedMeeting`:**
  - **Identity:** `enum RunID: Hashable { case line(MeetingNote.Place), row(Int) }`, a run's first row's place or, with none, its index; `ForEach(…, id:)` uses it.
  - **Where the runs are:** a `final class TranscriptLayout` (not `@Observable`) in `@State`: `frames: [RunID: CGRect]`, `viewport: CGFloat`, `anchor: MeetingPage.Anchor?`, `target: (id: RunID, top: CGFloat, tries: Int)?`. Each run: `.onGeometryChange(for: CGRect.self) { $0.frame(in: .named("page")) }` writing its frame, and `.onDisappear` removing it. The `ScrollView` gets `.coordinateSpace(.named("page"))` and reports its height the same way.
  - **The anchor:** Give and New person set `layout.anchor` to the clicked line and its run's top before they call the model; Delete line sets `MeetingPage.anchor(deleting:…)`. Any other new page of the same meeting takes the first drawn run with a place whose top is at 0 or below it (on screen).
  - **The scroll back:** the `ScrollView` sits in a `ScrollViewReader`. `.onChange(of: open.content)` from one page to another: `kept(…)` with the runs as drawn (Join lines, Only highlighted people) and the tops by place; then `proxy.scrollTo(id, anchor: UnitPoint(x: 0, y: unitY(…)))` with the run's last known height, and `layout.target` set. The target run's next frame report corrects with a second `scrollTo` when it is more than 1 pt off, at most three tries; then `target` is cleared. The anchor is cleared after each new page.
  - If the tops seen in `onChange` are already the new page's (seen at the gate), the anchor is taken before the change instead: `MeetingsModel` counts the changes it starts (`edits`), and the view takes the anchor on `onChange(of: model.edits)` (open question).
- **The gate:** Claude makes the test home, asks the author to quit the installed Shepit, and starts the debug build on it. With the author's leave Claude first looks itself (computer use, the test home only). The author lists the note with Add notes… (E10) and goes through E1–E6 with Join lines off and on. Remarks are fixed in this task.
- `make test` green. Commit `Meetings: the page keeps the line you acted on where it was`, with the author's words in Progress.

### Task 3: Recognise voices again (spec §6)

- **Tests first:**
  - **`MeetingVoicesTests`** (the store as `aNewMeetingsPeopleAreNamedByVoiceInTheNoteToo` builds it):
    - `recognise` returns who it named, by key in the meeting's order, with the person's name, and `isYou` for a merge into you; the ready panel's count is `named.count`;
    - a pair in `declined` (Name them unticked for that person) isn't named; the same key is left unnamed;
    - nobody named, each reason: everyone has a name (`everyoneNamed`); the unnamed people have no samples (`noVoices`); fewer than 3 (`tooFewSamples`); samples but no print close enough (`noneClose`);
    - a person named by hand and one recognised before are left as they are (as today).
  - **`MeetingPageTests`:** `recognised(_:)` gives "Recognised 1 person" / "Recognised 2 people" with "Person 3 is Olena. Person 5 is Taras." and "Person 2 is you."; "Nobody recognised" with each reason's sentence (spec §6.2).
  - **`MeetingsModelTests`:** with Remember voices on, `recogniseAgain` on a meeting where everyone has a name sets the notice "Nobody recognised" / "Everyone here has a name."; with it off, it does nothing.
- **The change:**
  - `MeetingStore.Recognition` (`named: [Named]`, `Named { key, name, isYou }`; `why: Why?`, `Why { everyoneNamed, noVoices, tooFewSamples, noneClose }`), returned by `recognise(_:prints:)`. It reads the meeting's `declined` rows (`SELECT key, person FROM declined WHERE meeting = ?`) and drops those links; with nothing applied it finds the reason from the unnamed people with lines (`SELECT key FROM people WHERE meeting = ? AND person IS NULL AND EXISTS (SELECT 1 FROM lines …)`) and `unnamedVoices`.
  - `MeetingPage.recognised(_:) -> (title: String, message: String)`.
  - `AppHost.recognisePeople` returns `recognise(…).named.count`.
  - `MeetingsModel.remembersVoices` and `recogniseAgain(_ id:) async`: the prints off the main thread (`MeetingStore.prints(in:except:)`), then `edit(id) { result = try store.recognise($0, prints:) }`, then the notice from `recognised`. Nothing while Remember voices is off.
  - `MeetingMenu`: after Copy path and a divider, `Button(remembers ? "Recognise voices again" : "Recognise voices again (Remember voices is off)")`, disabled while off or for a missing note.
- `make test` green. Commit `Meetings: Recognise voices again in a meeting's menu, which says who or why nobody`.

### Task 4: Word shares count every stored line (spec §8)

- **Tests first** (`MeetingPageTests`): an entry whose second was edited counts its line's stored words for its person; an entry whose text was edited counts its text; a stored line with no words (`nil`) and no entry counts nothing; an entry with no stored line counts for nobody; `peopleRowsShowWhoHasLinesWithSharesOfWords` unchanged.
- **The change:** `MeetingPage.page`: after the paired entries, every stored line whose place no entry paired adds `line.words ?? 0` to its `current`.
- `make test` green. Commit `Meetings: a line edited in Obsidian keeps its words in the shares`.

### Task 5: Reads off the main thread (spec §9) (risky)

- **Tests first:**
  - **`MeetingsModelTests`:** after `reload()`, awaiting `model.reading` (exposed as `private(set)`, as `PeopleModel.suggesting` is) gives the page; a second `load` while the first reads shows only the second meeting's page; `rename` (now `async`) renames the note as before; `add(notes:)` adds two notes and skips one already listed, as `addNotes` did.
  - **`PeopleModelTests`:** every `model.reload()` becomes `await model.reload()`; a new test: two reloads, the first slower (a store changed between them), end with the second's list.
- **The change:**
  - `MeetingsModel.load()`: the detached read opens `MeetingStore(file:)` of its own and reads `people`, `lines`, `knownNames` and the note together; the page is built on the main actor as now.
  - `MeetingsModel.rename(_:typed:) async`: the note read off the main thread first, as `edit` does; the view calls it in a `Task`. `addNotes()` picks the files, then `add(notes:) async` reads them off the main thread first and adds them as now.
  - `PeopleModel.reload() async`: `meetings()` and `summaries()` on a connection of its own in `Task.detached`; a counter of reads, and a read that ends after a newer one started is dropped; then `tally()` and `suggest()`. `apply` awaits it after the change; `PeopleView.onAppear` and `WindowSections.reload(.people)` start it in a `Task`.
- `make test` green. Commit `Meetings and People: a meeting's reads, People's list, Rename and Add notes… off the main thread`.

### Task 6: Owner-only data (spec §7)

- **Tests first:**
  - **`OwnerOnlyTests`** (new): `folder` makes a missing folder and its missing parents `0700`; leaves an existing `0755` folder as it is; with `tighten`, makes it `0700` and keeps the owner's bits; `file` turns `0644` into `0600`, keeps `0600`, and does nothing for a missing file.
  - **`SQLiteFileTests`:** a new file is `0600` and a folder it makes `0700`; a `0644` file becomes `0600` when opened; the `-journal` inside a transaction is `0600`.
  - **`MeetingNamesTests`, `FailedAudioTests`:** the saved file is `0600`. **`MeetingSessionTests`:** `active-meeting` and the note are `0600`, and a note made again mid-call too. An atomic rewrite keeps `0600` (`MeetingStore.change` on a `0600` note).
- **The change:** `OwnerOnly.swift` (`folder(_:tighten:)`, `file(_:)`); `SQLiteFile.open` makes a missing folder with it and sets the file after `sqlite3_open` (a failed `chmod` is ignored); `MeetingNames.save`, `FailedAudio.keep`, `MeetingSession` (`active-meeting`) and `NoteWriter.create` / `append` set their files and make their folders with it; `AppHost.start` calls `OwnerOnly.folder(Paths.dataDir, tighten: true)`.
- `make test` green. Commit `Data: the data folder 0700, the databases, Shepit's files and new notes 0600`.

### Task 7: GATE — the installed app and the manual checks

- Ask the author, then `scripts/install.sh`. The author goes through E1–E10 on their own meetings; Claude reads nothing of them but counts and the people the alert names, as the author reports.
- **E7:** a voice the author named in a recent meeting, Recognise voices again in an older one where it spoke (within 30 days, recorded with Remember voices on).
- **E9:** Claude runs `ls -ld` on `~/.local/share/dictation` and `ls -l` on its databases and the next meeting's note (names and permissions only).
- Remarks are fixed in this task, before the docs.

### Task 8: Docs and version (end of branch, `docs/process.md` §5)

- README: Recognise voices again (where, what it needs, its limits); the data folder and files owner-only.
- `docs/architecture.md`: the Data part (`OwnerOnly`), Meetings (keeping the place, reads off the main thread, word shares), Voices and People (Recognise voices again, `declined`), and the part's row in the table.
- `docs/future-ideas.md`: Next item 0 to "Done lately"; the four "New ideas" entries marked done; "Meetings: left open" and "Query plans: left open" items crossed out; the redo ideas of §2 as "New ideas" items of their own; "Meeting page: left open" with what the build leaves.
- Version 0.10.0 in `Info.plist` and `docs/releases/0.10.0.md`.
- Then the end-of-branch reviews (`docs/process.md` §5), the author's thermo-nuclear review, the backlog page's card `meeting-page-and-data`, and the question "open the PR?".

## Open questions

- Task 2: whether `onChange(of: open.content)` sees the old tops; if not, `MeetingsModel.edits` (above).
- Task 2: whether naming a person or Merge into moves the page today, seen at the gate before the change is tried there.

## Progress

- 2026-12-09: the spec approved by the author; this plan written; E1–E10 written in `docs/manual-test-checklist.md`.
