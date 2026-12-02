# The Dictations section's new look: implementation plan

**Goal:**
- The Dictations section looks as direction A: days as rounded groups with their counts, the app's icon on each dictation, Copy as an icon, and the day titles of option b.
- A search in the period's text highlights every find and steps through them with "3 of 24", ↑ ↓, Return and ⌘G.
- A new dictation no longer waits for the list before it is pasted.
- Meetings' list gets Today and Yesterday, with the same title style.

**Architecture:**
- **`ShepitCore`:**
  - `DictationPage`: a day line carries a `Day` (its title, whether it is today, its dictation and word counts). A row carries whether it is the first or the last of its day. `adding` and `removing` change the lines for one entry without rebuilding them.
  - `DictationSearch`, new and pure: the finds in a text, and a list of finds across entries with a current one that steps and wraps.
  - `DictationStore`:
    - the change callback takes a `Change`: `.added(Entry)`, `.deleted(Int)` or `.reset` (prune and clear);
    - `page` can complete its last day;
    - `search(_:in:range:)`, a static read on a connection of its own, off the main thread, as `MeetingStore.suggestions` does.
  - `MeetingPage.list`: Today and Yesterday groups, their time format, and a `kind` per group.
- **The app:**
  - `DictationsModel` follows the store's changes without reading (`.added`, `.deleted`), holds the search and the current find.
  - `DictationsView`: the search bar, the rows, the groups' backgrounds, the titles and the highlights.
  - `AppIcons`: an app's icon by bundle id, from `NSWorkspace`, kept in memory.
  - `MeetingsView`: the group titles by kind.
  - `AppHost` passes the store's `Change` to the window.

**Spec:** `docs/features/specs/2026-12-03-dictations-look-design.md` ("the spec"; section numbers refer to it). Approved by the author on 2026-12-03.

**Branch:** `dictations-look`. It holds the spec, its drawings and three earlier docs commits: CLAUDE.md without "Now", and the dictionary for meetings as an idea with what two agents found.

## Execution notes

**Looking without installing.** `scripts/build-app.sh` builds, signs and installs, and it quits the running Shepit, so nothing before Task 7 uses it.
- In Task 5 the author looks at the debug build (`swift build`, then `app/.build/debug/Shepit`) started with `DICTATION_HOME` on a test home, as D3 did. The installed Shepit must be quit first, as both would take the hotkeys: Claude asks the author to quit it, since a transcript may be running.
- The test home is made in the scratchpad by a short `sqlite3` script: 5000 made-up dictations over 400 days, in Ukrainian and English, with Slack, Terminal, Mail and Notes bundle ids, some with no app, and some with a made-up id of an app that isn't on the Mac (`com.example.gone`). Never the author's own `~/.local/share/dictation`.

**Two gates:** Task 5 (the look, on the debug build) and Task 7 (the installed app, every manual check). Claude asks before the install.

**Task 3 is risky:** the list stops reading the store on a change, so a mistake leaves it out of step with the store. Its reviewer reads every caller of `DictationStore`'s callback and checks that `adding` and `removing` give exactly the lines a full rebuild gives.

## Global constraints

- **No change to `dictations.sqlite`'s schema** (spec §3).
- **No dictation text and no search word** in a log, a file or `stats.sqlite`. A failed read logs the error only.
- **Dictation itself doesn't change:** the controller, the history written before the paste, the paste.
- **One flat `List`** for the section, as today: it builds only the lines on screen (5000 entries).
- **No new permission, no network.**

## Review focus

1. **The list and the store in step** (Task 3): an add, a delete or a reset while several pages are loaded, while searching, and for an entry outside the period. The lines after `adding` or `removing` equal `lines` built from scratch.
2. **Search off the main thread** (Tasks 2 and 4): the newest search wins; a period change or leaving the section during a search; finds' ranges converted correctly from `String` to `AttributedString`.
3. **Whole days in pages** (Task 2): no repeat and no gap between pages once the last day is completed; `appeared` with pages of different sizes; the period's edges.
4. **Meetings' groups** (Task 6): a Monday and a Sunday, the week's first day from the calendar, the time zone, group ids unique in `MeetingsView`.

## File structure

```
app/Sources/ShepitCore/DictationPage.swift        Day, row first/last, adding, removing (Task 1)
app/Sources/ShepitCore/DictationSearch.swift      new: finds, stepping (Task 1)
app/Sources/ShepitCore/DictationStore.swift       Change, whole-day pages, static search (Task 2)
app/Sources/ShepitCore/MeetingPage.swift          Today, Yesterday, group kind (Task 6)
app/Sources/Shepit/AppHost.swift, AppHost+Window.swift   the store's Change to the window (Task 2, Task 3)
app/Sources/Shepit/Window/MainWindow.swift        the Change to DictationsModel (Task 3)
app/Sources/Shepit/Window/DictationsModel.swift   changes without reads (Task 3); search (Task 4)
app/Sources/Shepit/Window/DictationsView.swift    the new look and the search bar (Task 5)
app/Sources/Shepit/Window/AppIcons.swift          new: icons by bundle id (Task 5)
app/Sources/Shepit/Window/MeetingsView.swift      group titles (Task 6)
app/Tests/ShepitCoreTests/DictationPageTests.swift, DictationSearchTests.swift (new), DictationStoreTests.swift, MeetingPageTests.swift
app/Tests/ShepitTests/DictationsModelTests.swift
docs/manual-test-checklist.md (Task 7)
README.md, docs/architecture.md, docs/future-ideas.md, app/Resources/Info.plist, docs/releases/<version>.md   (Task 8)
```

---

### Task 1: Day counts, rows' places and search in ShepitCore (spec §4, §5, §8)

- **Tests first** (`DictationPageTests`, `DictationSearchTests`):
  - **Day lines:** `.day(Day)` with `title`, `isToday`, `dictations` and `words`: a day of one dictation of one word, a day of three; Today, Yesterday, a date, a date of last year, as the titles are tested now.
  - **Rows' places:** in a day of one row, it is first and last; of three, the first, the middle and the last.
  - **`adding`:** an entry added to lines of 300 entries over several days (a new day, and today's day already there) gives the same lines as `lines` built from all 301.
  - **`removing`:** the first, a middle and the last row of a day, and a day's only row (its day line goes too) give the same lines as `lines` from the rest.
  - **`DictationSearch.finds(of:in:)`:**
    - "звіт" finds "Звіт" and "ЗВІТ"; "report" finds "Report";
    - "мій" doesn't find "мии", "їжа" doesn't find "іжа";
    - "п’ять" finds "п'ять" and "пʼять";
    - two finds in one text, overlapping ones not counted twice;
    - an empty or all-space query finds nothing.
  - **Stepping:** a `DictationSearch.Finds` of entries' finds, newest entry first: the count, the current one starting at 0, `next` and `previous`, wrapping both ways; none when there are no finds.
- **The change:**
  - `DictationPage.Line` becomes `.day(Day)` and `.entry(Row)`; `Row` gains `first` and `last`. The day's counts count its entries in `lines`.
  - `DictationPage.adding(_:to:now:calendar:)` and `removing(_:from:now:calendar:)` change only the entry's day.
  - `DictationSearch`, an enum: `finds(of query: String, in text: String) -> [Range<String.Index>]`, case-insensitive (`.caseInsensitive`, not `.diacriticInsensitive`), with ' ’ ʼ made one by mapping both the query and the text before matching (same length, so ranges stay valid); and `struct Finds` holding `[(entry: Int, range: Range<String.Index>)]` and `current`.
  - `DictationsView` follows the new `Line` enough to build (the day's title only); its look comes in Task 5.
- `make test` green. Commit `Core: day counts, rows' places and search for the Dictations section`.

### Task 2: The store says what changed, completes days and searches (spec §4, §5, §8)

- **Tests first** (`DictationStoreTests`):
  - **`everyChangeIsReported`** becomes the change kinds: add gives `.added` with the new entry (its id, time, app and words), delete `.deleted(id)`, prune and clear `.reset`. A prune that removes nothing reports nothing, as now.
  - **Whole days:** with `wholeDays: calendar`, a page of 200 whose 200th entry is mid-day comes back with the rest of that day; the next page starts at the day before, with no repeat and no gap (the test of pages within one second stays).
  - **Search:** `DictationStore.search("звіт", in: file, range:)` returns the period's matching entries, newest first, in either case; none for a word that isn't there; an empty query returns none without reading. It runs off the main thread (called from a `@MainActor` test, it returns through `await`).
  - **Query plans:** `EXPLAIN QUERY PLAN` of the completing read and the search's read with a period searches `dictations_time`.
- **The change:**
  - `public enum Change: Sendable { case added(Entry), deleted(Int), reset }`; `changed: (Change) -> Void`.
  - `page(before:in:limit:wholeDays:)`: when `wholeDays` is given and the page is full, a second read takes the rest of the last entry's day (`time >= startOfDay AND (time, id) < (?, ?)`, inside the range).
  - `static func search(_ query: String, in file: URL, range: DateInterval?) async throws -> [Entry]`: a `Task.detached` that opens `DictationStore(file:)`, reads `page(in: range, limit: .max)` and keeps the entries `DictationSearch.finds` finds something in.
  - `AppHost`'s store passes the change on; `refreshHistory` takes it. Until Task 3 the window reloads on any change, as now.
- `make test` green. Commit `Core: the dictation store says what changed, completes days and searches`.

### Task 3: A new dictation without the wait (spec §6) (risky)

- **Tests first** (`DictationsModelTests`; the rig's callback becomes `model?.changed($0)`):
  - **`aNewDictationComesAtTheTopWithoutAReading`:** `changed(.added(entry))` with an entry that was never written to the store puts it at the top, and the lines equal `DictationPage.lines` of all entries. (A read would not find it.)
  - **An entry outside the period** (a custom period that ended yesterday) is ignored.
  - **`changed(.deleted(id))`** takes the entry and its line out without a reading (the entry stays in the store in the test), and closes it if it was open.
  - **`changed(.reset)`** reads again, as `aClearedHistoryEmptiesTheList` checks today.
  - Today's tests keep passing: pages, the period, open rows, delete.
- **The change:**
  - `DictationsModel.changed(_:)`: `.added` inserts by time with `DictationPage.adding` when the entry is in the period; `.deleted` uses `removing`; `.reset` is `reload()`.
  - `entries` and `lines` are set together, so `didSet` no longer rebuilds lines.
  - `reload()` and `appeared()` read with `wholeDays: .current`; `appeared` checks the last 20 entries, as now.
  - `MainWindow.reload(.dictations)` becomes `MainWindow.dictationsChanged(_:)`, passed only while the window shows Dictations, as now. Home's recent list and the menu are untouched.
- `make test` green. Commit `Shepit: a new dictation goes on top of the list without reading it again`.

### Task 4: Search in the model (spec §5)

- **Tests first** (`DictationsModelTests`):
  - setting `query` searches after the pause (the test awaits the model's `searching` task, as People's tests await `suggesting`); the results are the period's matching entries with their lines, and `finds` counts every find;
  - a newer query wins over an older one still running;
  - `next()` and `previous()` move `current` and wrap; `current` starts at the newest find;
  - a period change while searching searches the new period;
  - `searchAllHistory()` sets the period to All history and searches again;
  - a new dictation that matches comes on top, `finds` grows, and the current find stays on the same word;
  - a deleted found dictation leaves the results;
  - an empty query brings the list back without searching;
  - `clearSearch()` empties the query.
- **The change:**
  - `DictationsModel` gains `query` (its `didSet` starts a 0.25 s pause, then `DictationStore.search`), `found: [Entry]?` (nil when not searching), `finds: DictationSearch.Finds`, `searching: Task<Void, Never>?`, `next()`, `previous()`, `searchAllHistory()` and `clearSearch()`.
  - While searching, `lines` are built from `found`, and every found row counts as open.
  - A failed search logs the error, never the query, and shows no results.
- `make test` green. Commit `Shepit: search in the Dictations section`.

### Task 5: GATE — the new look (spec §4, §5) (the author looks at the debug build)

- **`AppIcons`** (`Window/AppIcons.swift`), `@MainActor`: `icon(for bundleID: String?) -> NSImage?` from `NSWorkspace.shared.urlForApplication(withBundleIdentifier:)` and `icon(forFile:)`, kept in a dictionary, nil for nil or an app not on the Mac. **Test first** (`ShepitTests`): Finder's id gives an image, `com.example.gone` and nil give none.
- **`DictationsView`:**
  - **Top bar:** a search field on the left (a `TextField` with a magnifier, a clear button, `@FocusState`), then "3 of 24" and ↑ ↓ while there is a search, the period menu on the right.
  - **Keys:** ⌘F focuses the field; Esc clears it; Return and ⇧Return in the field go to the next and previous find (`onSubmit`, `onKeyPress` with Shift); ⌘G and ⇧⌘G as hidden buttons in the section. `onDisappear` clears the search.
  - **Day lines:** the title in `.headline`, the accent colour for today and `.primary` for other days, then "· 3 dictations · 50 words" in `.secondary`.
  - **Rows:** the icon (20 pt, or a grey rounded square with `mic`), the text (two lines, or whole when open or found) with "Slack · 7 words" under it, the time, and Copy as a borderless `doc.on.doc` button in `.secondary` with "Copy" for VoiceOver. The context menu stays.
  - **Groups:** each row's `listRowBackground` is the grouped background with rounded corners where it is first or last of its day; the current find's row has the accent tint. The list stays one flat `List`.
  - **Highlights:** found ranges converted to an `AttributedString` with a pale yellow background, the current one orange.
  - **Scrolling:** a `ScrollViewReader` scrolls to the current find's row.
  - **Empty search:** "No dictations with “…”", "Nothing in Last month." and Search all history, or "Nothing in all history." with no button.
- **The gate:** Claude makes the test home, asks the author to quit the installed Shepit, and starts the debug build on it. The author looks in light and dark, next to drawing A, and searches. Their remarks are fixed in this task.
- **Open question for this task:** if the rounded groups don't look right in a flat `List`, the fallback is a `LazyVStack` in a `ScrollView`, checked with the 5000 entries before it is used.
- `make test` green. Commit `Shepit: the Dictations section's new look`, with the author's words in Progress.

### Task 6: Today and Yesterday in Meetings (spec §7) (a commit of its own)

- **Tests first** (`MeetingPageTests`):
  - `theListIsGroupedByWeekThenMonth` becomes Today, Yesterday, This week, Last week, months, with the rows' formats: "10:00 · 48 min · Teams" under Today and Yesterday, "Tue 10:00 · …" under the weeks;
  - on a Monday, Yesterday is Sunday and This week holds only Today; on a Sunday, Yesterday is Saturday of the same week;
  - each group's `kind`: `.running`, `.today`, `.recent` (Yesterday, This week, Last week) and `.month`;
  - `theRunningTranscriptComesFirst` keeps passing.
- **The change:**
  - `MeetingPage.ListGroup` gains `kind`; the running group is `.running` rather than an empty title.
  - `MeetingsView`: `Section` with a header of `Text(title).font(.headline)` in the accent colour for `.today` and `.primary` for `.recent`; `.month` keeps today's header. The running group checks `kind`.
- `make test` green. Commit `Shepit: Today and Yesterday in Meetings, and the recent groups' titles`.

### Task 7: GATE — the installed app and the manual checks

- Ask the author, then `scripts/install.sh`. The installed app uses the author's own dictations: Claude doesn't read them, and reports only what the author says.
- The manual checks of spec §9 go in `docs/manual-test-checklist.md` under "Main window: Dictations section's look", with numbers, and the author goes through them.
- Remarks are fixed in this task, before the docs.

### Task 8: Docs and version (end of branch, `docs/process.md` §5)

- README: the Dictations section (search, the keys, the icons), and Meetings' groups.
- `docs/architecture.md`: the Dictations section's part, `DictationSearch`, the store's `Change`.
- `docs/future-ideas.md`: "Next" item 3, "Dictations look: left open", and "A new dictation… reloads every loaded entry" under "Dictations and Dictionary: left open" crossed out.
- The version, agreed with the author; `Info.plist` and `docs/releases/<version>.md`.
- Then the end-of-branch reviews (`docs/process.md` §5).

## Open questions

- Task 5: rounded groups in a flat `List`, or the `LazyVStack` fallback (above).
- Task 8: the version.

## Progress

- 2026-12-03: the spec approved by the author; this plan written.
