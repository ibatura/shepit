# The Dictations section's new look: implementation plan

**Goal:**
- The Dictations section looks as direction A: days as rounded groups with their counts, the app's icon on each dictation, Copy as an icon, and the day titles of option b.
- A search in the period's text highlights every find and steps through them with "3 of 24", ↑ ↓, Return and ⌘G.
- A new dictation no longer waits for the list before it is pasted.
- Meetings' list gets Today and Yesterday, with the same title style.

**Architecture:**
- **`ShepitCore`:**
  - `DictationPage`: a day line carries a `Day` (its title, whether it is today, its dictation and word counts); a row carries whether it is the first or the last of its day, and its detail without the time ("Slack · 7 words"). `lines` works out each day's bounds once and formats only the day titles, so rebuilding 5000 entries in memory is cheap.
  - `DictationStore`:
    - `page` can complete its last day, and its SQL comes from a function the query-plan test runs;
    - the change callback takes a `Change`: `.added(Entry)`, `.deleted(Int)` or `.reset` (prune and clear);
    - `search(_:in:range:)`: a static read on a connection of its own, off the main thread, as `MeetingStore.suggestions` does, that returns each found entry with its number of finds.
  - `DictationSearch`, new and pure: how many times and where a query is in a text (matched on UTF-16, so the apostrophe forms can be made one without moving the ranges), and which entry and which find a step lands on.
  - `MeetingPage.list`: Today and Yesterday groups, their time format, and a `kind` per group.
- **The app:**
  - `DictationsModel` rebuilds its lines in memory from the store's changes while Dictations is shown, and marks itself stale otherwise. It holds the search: the query, the found entries with their counts, the current find.
  - `DictationsView`: the search bar, the rows, the groups, the titles; it finds the ranges to highlight only for the rows on screen.
  - `AppIcons`: an app's icon by bundle id, from `NSWorkspace`, kept in memory, "not on this Mac" too.
  - `MeetingsView`: the group titles by kind.
  - `AppHost` passes the store's `Change` to the window, which passes it on or marks Dictations stale.

**Spec:** `docs/features/specs/2026-12-03-dictations-look-design.md` ("the spec"; section numbers refer to it). Approved by the author on 2026-12-03. The plan review corrected two of its lines (§5, §7), noted in its §10.

**Branch:** `dictations-look`. It holds the spec, its drawings and three earlier docs commits: CLAUDE.md without "Now", and the dictionary for meetings as an idea with what two agents found.

## Execution notes

**Looking without installing.** `scripts/build-app.sh` builds, signs and installs, and it quits the running Shepit, so nothing before Task 7 uses it.
- In Tasks 2 and 5 the author looks at the debug build (`swift build`, then `app/.build/debug/Shepit`) started with `DICTATION_HOME` on a test home, as D3 did. The installed Shepit must be quit first, as both would take the hotkeys: Claude asks the author to quit it, since a transcript may be running.
- The test home is made in the scratchpad by a `sqlite3` script that runs the schema of `DictationStore.swift` itself (reading creates no file) and fills 5000 made-up dictations over 400 days with `WITH RECURSIVE`: Ukrainian and English texts with apostrophes, Slack, Terminal, Mail and Notes bundle ids, some with no app, some with a made-up id of an app that isn't on the Mac (`com.example.gone`). Never the author's own `~/.local/share/dictation`.

**Three gates:** Task 2 (the look) and Task 5 (search), both on the debug build, and Task 7 (the installed app, every manual check). Claude asks before quitting or installing.

**Task 3 is risky:** the list stops reading the store on a change, so a mistake leaves it out of step with the store. Its reviewer reads every caller of `DictationStore`'s callback, `MainWindow.reload` and `returned(to:)`.

**What the plan review found** (2026-12-03), and was taken into the tasks below:
- **The apostrophe mapping broke the ranges.** ’ is 3 bytes in UTF-8 and ' is 1, so a `String.Index` from the mapped text points elsewhere in the original. Matching on UTF-16, where all three are one unit, keeps them valid (both reviewers).
- **A closed window missed changes for good.** `refreshHistory` drops events while the window is closed, and `returned(to:)` doesn't read Dictations again; with changes applied in memory, the list would stay stale, and a new day would give two "Today" lines.
- **Rebuilding the lines is the cost, not the read.** Today's `lines` checks the calendar three times and formats twice per entry; formatting per day and the time only on screen makes a full rebuild cheap, so the incremental helpers aren't needed.
- **The search could race:** a read in flight could bring back a deleted dictation, Clear history… left found ones on screen, and `appeared` could load pages under the results.
- **Shift+Return in a field** isn't reliably seen by `onKeyPress` on macOS 14; `onSubmit` reads the Shift key from the current event.
- **The order:** the look reaches the author first, after one task.

## Global constraints

- **No change to `dictations.sqlite`'s schema** (spec §3).
- **No dictation text and no search word** in a log, a file or `stats.sqlite`. A failed read logs the error only.
- **Dictation itself doesn't change:** the controller, the history written before the paste, the paste. A search's read holds a shared lock for a few milliseconds; an `add` that meets it waits that long.
- **One flat `List`** for the section, as today, unless Task 2's first step shows the groups can't be drawn in it.
- **No new permission, no network.**

## Review focus

1. **The list and the store in step** (Task 3): an add, a delete or a reset while several pages are loaded; while the window is closed or on another section, then back; a new day meanwhile; an entry outside the period.
2. **Search** (Tasks 4 and 5): ranges valid after ’ and ʼ; the newest search wins; a change or a period change during a read; Clear history… during a search; `appeared` while searching.
3. **Whole days in pages** (Task 1): no repeat and no gap between pages once the last day is completed; a day longer than a page; the period's edges.
4. **Meetings' groups** (Task 6): a Monday and a Sunday, the week's first day from the calendar, the time zone.

## File structure

```
app/Sources/ShepitCore/DictationPage.swift        Day, rows' places and detail, cheaper lines (Task 1)
app/Sources/ShepitCore/DictationStore.swift       whole-day pages (Task 1); Change (Task 3); search (Task 4)
app/Sources/ShepitCore/DictationSearch.swift      new: finds and steps (Task 4)
app/Sources/ShepitCore/MeetingPage.swift          Today, Yesterday, group kind (Task 6)
app/Sources/Shepit/Window/AppIcons.swift          new: icons by bundle id (Task 2)
app/Sources/Shepit/Window/DictationsView.swift    the new look (Task 2); the search bar (Task 5)
app/Sources/Shepit/Window/DictationsModel.swift   whole days (Task 1); changes in memory, stale (Task 3); search (Task 5)
app/Sources/Shepit/Window/MainWindow.swift        the Change to Dictations, stale on return (Task 3)
app/Sources/Shepit/AppHost.swift, AppHost+Window.swift   the store's Change (Task 3)
app/Sources/Shepit/Window/MeetingsView.swift      group titles (Task 6)
app/Tests/ShepitCoreTests/DictationPageTests.swift, DictationStoreTests.swift, DictationSearchTests.swift (new), MeetingPageTests.swift
app/Tests/ShepitTests/DictationsModelTests.swift, AppIconsTests.swift (new)
docs/manual-test-checklist.md (Task 7)
README.md, docs/architecture.md, docs/future-ideas.md, app/Resources/Info.plist, docs/releases/<version>.md   (Task 8)
```

---

### Task 1: The look's data in ShepitCore (spec §4, §8)

- **Tests first:**
  - **`DictationPageTests`:**
    - day lines: `.day(Day)` with `title`, `isToday`, `dictations` and `words`, for a day of one dictation of one word and a day of three; Today, Yesterday, a date, a date of last year, as the titles are tested now;
    - rows' places: in a day of one row, it is first and last; of three, the first, the middle and the last;
    - `aRowSaysTimeAppAndWords` becomes the detail without the time: "Slack · 7 words", "7 words" with no app, "1 word".
  - **`DictationStoreTests`:**
    - with `wholeDays: calendar`, a full page whose last entry is mid-day comes back with the rest of that day; the next page starts at the day before, with no repeat and no gap; a day of more entries than the limit comes back whole; inside a period, the completion stays in it;
    - `EXPLAIN QUERY PLAN` of the SQL `page` runs, from the same function, with and without a period and the completion, searches `dictations_time`.
- **The change:**
  - `DictationPage.Line` becomes `.day(Day)` and `.entry(Row)`; `Row` gains `first` and `last`, and its `detail` loses the time.
  - `lines` takes each day's start and the next day's start once, compares the entries' times with them, and formats only the day's title. A throwaway timing of 5000 entries, before and after, goes in Progress (not a test).
  - `DictationStore.page(before:in:limit:wholeDays:)`: when `wholeDays` is given and the page is full, a second read takes the rest of the last entry's day (`time >= ? AND (time, id) < (?, ?)`, inside the range). The SQL is built by a static function the test calls.
  - `DictationsModel` reads with `wholeDays: .current`. `DictationsView` shows the day's title and the time from the entry, enough to build; its look comes in Task 2.
- `make test` green. Commit `Core: day counts and rows' places for the Dictations section; pages end at a day's end`.

### Task 2: GATE — the new look (spec §4) (the author looks at the debug build)

- **First, the groups:** on the test home, rounded groups in the flat `List` (each row's `listRowBackground`, its corners rounded where it is first or last of its day). If they don't look right, one `List` row per day (its title and a rounded card of its dictations) is tried next, then a `LazyVStack` in a `ScrollView`, each with the 5000 entries. The choice goes in Progress.
- **`AppIcons`** (`Window/AppIcons.swift`), `@MainActor`: `icon(for bundleID: String?) -> NSImage?` from `NSWorkspace.shared.urlForApplication(withBundleIdentifier:)` and `icon(forFile:)`, kept in a `[String: NSImage?]`, "not on this Mac" included. **Test first** (`AppIconsTests`): `com.example.gone` and nil give none.
- **`DictationsView`:**
  - **Day lines:** the title in `.headline`, the accent colour for today and `.primary` for other days, then "· 3 dictations · 50 words" in `.secondary`.
  - **Rows:** the icon (20 pt, or a grey rounded square with `mic`); the text (two lines, or whole when open) with the detail under it; the time, formatted with one `DateFormatter.english("HH:mm", .current)` kept by the view; and Copy as a borderless `doc.on.doc` button in `.secondary`, "Copy" for VoiceOver. The context menu stays.
- **The gate:** Claude makes the test home, asks the author to quit the installed Shepit, and starts the debug build on it. The author looks in light and dark, next to drawing A. Their remarks are fixed in this task.
- `make test` green. Commit `Shepit: the Dictations section's new look`, with the author's words in Progress.

### Task 3: A new dictation without the wait (spec §6) (risky)

- **Tests first:**
  - **`DictationStoreTests`:** `everyChangeIsReported` becomes the change kinds: add gives `.added` with the new entry (its id, time, app, text and words), delete `.deleted(id)`, prune and clear `.reset`; a prune that removes nothing reports nothing, as now.
  - **`DictationsModelTests`** (the rig's callback becomes `model?.changed($0)` in this task, with the type):
    - `aNewDictationComesAtTheTopAndTheLoadedRowsStay` is rewritten: `changed(.added(entry))` with an entry never written to the store puts it at the top (a read would not find it); 300 loaded become 301, and the lines equal `DictationPage.lines` of all entries;
    - an entry outside the period (a custom period that ended yesterday) is ignored;
    - `changed(.deleted(id))` takes the entry out without a read (it stays in the store in the test) and closes it if it was open;
    - `changed(.reset)` reads again, as `aClearedHistoryEmptiesTheList` checks today;
    - `markStale()`, then `returned()`, reads again; a stale model read after midnight has one "Today", the new day.
- **The change:**
  - `public enum Change: Sendable { case added(Entry), deleted(Int), reset }`; `changed: (Change) -> Void`; `AppHost`'s store passes it to `refreshHistory`, which still updates Home and the menu while the window is open.
  - `MainWindow.dictationsChanged(_:)`: while the window is open on Dictations, `sections.dictations.changed(change)`; otherwise `markStale()`. `WindowSections.returned(to: .dictations)` reads again only when stale. The view's `onAppear` reads, as now.
  - `DictationsModel.changed(_:)`: `.added` inserts at the top when `period.range(now:)?.contains(entry.time) ?? true` (shortcut: a new dictation is always the newest, as dictations don't overlap); `.deleted` removes by id; `.reset` is `reload()`. The lines are rebuilt from `entries` in memory, with `now` taken again.
- `make test` green. Commit `Shepit: a new dictation goes on top of the list without reading it again`.

### Task 4: Search in ShepitCore (spec §5)

- **Tests first** (`DictationSearchTests`, `DictationStoreTests`):
  - `DictationSearch.ranges(of:in:)`, checked by the text each range picks out of the original:
    - "звіт" in "Звіт" and "ЗВІТ"; "report" in "Report";
    - "звіт" after "м’який " and after "пʼять " picks out "звіт";
    - "п’ять" finds "п'ять" and "пʼять";
    - "мій" doesn't find "мии"; "їжа" doesn't find "іжа"; a decomposed "й" is found by "й";
    - two finds in one text; an empty or all-space query finds nothing;
    - the query is found as typed, as one phrase, as a find bar does.
  - `DictationSearch.step`: given each entry's number of finds and an index, the entry and which of its finds; `next` and `previous` wrap both ways.
  - `DictationStore.search("звіт", in: file, range:)`: the period's matching entries, newest first, each with its count; none for a word that isn't there; nothing read for an empty query. Called from a `@MainActor` test, it returns through `await`.
- **The change:**
  - `DictationSearch`: the query and a copy of the text with ’ and ʼ made ', both on UTF-16 (`NSString.range(of:options:range:)` with `.caseInsensitive` only), each range converted back with `Range(_, in: text)`; `count(of:in:)`; `step`.
  - `static func search(_ query: String, in file: URL, range: DateInterval?) async throws -> [(entry: Entry, finds: Int)]`: a `Task.detached` that opens `DictationStore(file:)`, reads `page(in: range, limit: .max)` and counts the finds there, off the main thread.
- `make test` green. Commit `Core: search in dictations, matched on UTF-16 off the main thread`.

### Task 5: GATE — search in the section (spec §5) (the author looks at the debug build)

- **Tests first** (`DictationsModelTests`; the model takes the search function and the pause, so the tests pass their own and `.zero`):
  - setting `query` searches; the results are the period's matching entries with their counts, and the total;
  - a first read held until a second query's read has finished is thrown away;
  - a dictation deleted while a read is out doesn't come back; Clear history… (`.reset`) searches again;
  - `appeared` loads no page while searching;
  - `next()` and `previous()` move the current find and wrap; it starts at the newest;
  - a period change searches the new period; `searchAllHistory()` sets All history and searches;
  - a new dictation that matches comes on top with its count, and the current find stays on the same word;
  - an empty query brings the list back; `clearSearch()` empties it.
- **The model:** `query` (its `didSet` cancels the running search and starts a new one after the pause), a generation bumped on every query, period and store change and checked after the read's `await`, `found: [(Entry, Int)]?` (nil when not searching), `current`, `next()`, `previous()`, `searchAllHistory()` and `clearSearch()`. While searching, the lines are built from `found`, every found row shows its whole text, and `appeared` does nothing.
- **The view:**
  - **Top bar:** the magnifier is a button with ⌘F that puts the cursor in the field (`@FocusState`); the field, with a clear button; while searching, "3 of 24" and ↑ ↓ buttons with ⇧⌘G and ⌘G; the period menu on the right.
  - **Keys:** Return in the field goes to the next find, Shift+Return to the previous (`onSubmit`, reading `NSApp.currentEvent?.modifierFlags`); Esc clears the field (`onExitCommand`, as in `DictionarySection`). `onDisappear` and `onAppear` clear the search.
  - **Highlights:** each found row on screen finds its ranges with `DictationSearch.ranges` and builds an `AttributedString` with a pale yellow background, the current find orange; the current find's row has the accent tint.
  - **Scrolling:** a `ScrollViewReader` scrolls to the current find's row.
  - **Empty search:** "No dictations with “…”", "Nothing in Last month." and Search all history, or "Nothing in all history." with no button.
- **The gate:** on the test home, the author searches a Cyrillic word in another case and one after an apostrophe, steps with the arrows and the keys, and tries Search all history and Esc.
- `make test` green. Commit `Shepit: search in the Dictations section`.

### Task 6: Today and Yesterday in Meetings (spec §7) (a commit of its own)

- **Tests first** (`MeetingPageTests`, whose calendar starts the week on Monday):
  - `theListIsGroupedByWeekThenMonth` becomes Today, Yesterday, This week, Last week, months, with "10:00 · 48 min · Teams" under Today and Yesterday and "Tue 10:00 · …" under the weeks;
  - on a Monday: Today, Yesterday (Sunday), then Last week without Sunday; no This week group;
  - on a Sunday: Yesterday is Saturday, and This week holds Monday to Friday;
  - each group's `kind`: `.running`, `.today`, `.recent` (Yesterday, This week, Last week) and `.month`;
  - `theRunningTranscriptComesFirst` keeps passing.
- **The change:**
  - `MeetingPage.ListGroup` gains `kind`; the running group is `.running` rather than an empty title.
  - `MeetingsView`: a `Section` header of `Text(title).font(.headline)` in the accent colour for `.today` and `.primary` for `.recent`; `.month` keeps today's header. The running group checks `kind`.
- `make test` green. Commit `Shepit: Today and Yesterday in Meetings, and the recent groups' titles`.

### Task 7: GATE — the installed app and the manual checks

- Ask the author, then `scripts/install.sh`. The installed app uses the author's own dictations: Claude doesn't read them, and reports only what the author says.
- The manual checks of spec §9 go in `docs/manual-test-checklist.md` under "Main window: Dictations section's look", with numbers, and the author goes through them, Meetings' groups among them.
- Remarks are fixed in this task, before the docs.

### Task 8: Docs and version (end of branch, `docs/process.md` §5)

- README: the Dictations section (search, the keys, the icons), and Meetings' groups.
- `docs/architecture.md`: the Dictations section's part, `DictationSearch`, the store's `Change`.
- `docs/future-ideas.md`: "Next" item 3, "Dictations look: left open", and "A new dictation… reloads every loaded entry" under "Dictations and Dictionary: left open" crossed out.
- The version, agreed with the author; `Info.plist` and `docs/releases/<version>.md`.
- Then the end-of-branch reviews (`docs/process.md` §5).

## Open questions

- Task 2: rounded groups in a flat `List`, one row per day, or a `LazyVStack` (above).
- Task 5: whether scrolling to a row of varying height lands right in a `List`; checked at the gate.
- Task 8: the version.

## Progress

- 2026-12-03: the spec approved by the author; this plan written and reviewed by the critic and the improver (see "What the plan review found").
- 2026-12-03, Task 1 done. `lines` on 5000 entries: 39 ms before, 4.3 ms after (release; 45 and 10.5 ms in debug), from a throwaway timing. The tests of the model's pages put their entries a day apart, as a page now ends at a day's end. The task reviewer found no bug; taken: Yesterday on a day whose summer time starts at midnight, a midnight entry and a page with all three of `before`, a period and whole days tested, a `shortcut:` note on reading a whole day at once. Left: `DictationPage.time` builds a formatter per call until the view keeps one (Task 2).
- 2026-12-03, Task 2 done. The rounded groups stay in the flat `List`, each row drawing its part (`listRowBackground`); the other ways were not needed. The author at the gate, on the test home: "it looks good"; one remark, a date's title gets its weekday so it says which day it was, "13 November (Friday)". The view keeps one `clock` formatter per drawing, so `DictationPage.time` went. The task reviewer found no bug; taken: the rows' insets set by the section, so the hairline starts under the text; the title's counts on its baseline; an icon test for an app that is there. Left: an app installed after Shepit looked for it keeps the placeholder until Shepit restarts. Seen once in the debug build's log: AppKit's warning of a reentrant operation in its `NSTableView` delegate; `appeared` reads the next page inside a row's `onAppear`, as on `main`; looked at in Task 3, which changes how the list follows the store.
- 2026-12-03, Task 3 done. The store reports what changed; the section on screen takes an added or deleted entry without a read, and a section not on screen (the window closed, minimised, or on another section) is marked stale and reads when it is shown again; until now a dictation made while the window was closed was missing when it opened again. Past midnight the section is marked stale too, so Today moves on with the window closed. The next page is now read in a `Task` after the row appears, outside the table's update: likely the cause of AppKit's reentrancy warning, checked at the Task 5 gate. The task reviewer found no bug; taken: a fixed clock in the test that compares the lines. Left: on the first opening after a change, the section is read twice (the window's return and the view's first `onAppear`), one page more; `MainWindow.dictationsChanged`'s choice (on screen or stale) has no unit test, as it needs a real window: a manual check at the Task 7 gate (dictate with the window closed, on Meetings, and on Dictations).
- 2026-12-03, Task 4 done. `DictationSearch.ranges` matches on UTF-16 with ’ ʼ ' as one, `step` places a find and wraps; `DictationStore.search` reads in a `Task.detached` on a connection of its own, as `MeetingStore.prints` does. No `count(of:in:)`: the store counts `ranges`. The task reviewer ran about 35 inputs (apostrophes, emoji, CRLF, й/и, ї/і, Ґ) through a copy of `ranges` and found no wrong range and no bug; taken: tests for an emoji before a find, capitals with another apostrophe, a step past an entry of no finds, a missing file (nothing created) and an empty query that reads nothing. Left: opening the search's connection runs the schema, whose `INSERT … WHERE NOT EXISTS` takes the write lock for a moment, as every store's second connection does today; a search typed over reads to its end (`shortcut:` in the code).
- 2026-12-03, Task 6 done (before Task 5's gate, which waits for the author to be free to quit Shepit). Meetings' list has Today and Yesterday (rows with the time only), This week and Last week (with the weekday), then months; each group has a `kind`, and the view draws Today's title in the accent colour and the other recent ones as headlines, months as before. The task reviewer found no bug; taken: tests for weeks that start on Sunday and for midnight. Left: none; a window open past midnight moves on through `MainWindow`'s day-change reload, as before.
- 2026-12-03, Task 5 done. The search field, "3 of 24" with the arrows, Return and Shift-Return, ⌘G and ⇧⌘G, ⌘F and Esc; a read is thrown away when another search started after it, and the results follow a new or deleted dictation without a read. The task reviewer found no race; taken: results of an old query shown under a new one (`searched`, and a failed read leaves none), scrolling driven by `jumps` so a new dictation doesn't move the list, deleting the last find going to the previous one, an opaque yellow for dark mode, and more tests. Not taken: a closed window doesn't clear the search; a period changed while searching also reads a page. The author at the gate, on the test home (5000 dictations): "everything works", so scrolling to a row of varying height lands right. Left open: AppKit still warned three times in about 14 minutes of use of "a reentrant operation in its NSTableView delegate", though a row's page read now waits for the table's update; its cause is not found and nothing was seen to go wrong.
- 2026-12-03, Task 7 done. Installed; the manual checks are K1–K11 in `docs/manual-test-checklist.md`. The author on their own history: "everything works", a new dictation shows without a wait (on a short history); K1–K7 passed (K3 and K4 at Task 5's gate). One remark, fixed: Delete only in the right-click menu wasn't clear, so a trash icon follows Copy on each row. K8 (the placeholder icon, and the trash icon) and K9 (5000 dictations scrolled to the end) wait for a debug build on the test home; K10 and K11 are for everyday use.
- 2026-12-03, Task 8 done. README, `docs/architecture.md` and `docs/future-ideas.md` ("Dictations look: left open"); version 0.6.0, agreed with the author, and `docs/releases/0.6.0.md`. Next: the end-of-branch reviews.
- 2026-12-03, the end-of-branch reviews. The code reviewer found no high or medium bug, four low points; the security reviewer nothing to fix before the pull request, three low points. The author picked two, fixed: a change to a stale list (shown again without coming to the front) reads it again instead of adding to it, with a test; the drawings draw their icons inline instead of loading a web font from a CDN. Left, in "Dictations look: left open": a search's read holding the file, Clear history at the moment a search starts, an app's icon remembered missing; no change for a search restarted by a change while its read is out, as its results reset the current find anyway. Next: the author's `/thermo-nuclear-code-quality-review`, then K8 and K9.
- 2026-12-03, the author's `/thermo-nuclear-code-quality-review`: no structural regression and no file near 1000 lines; the author picked all three points, fixed. The search's state (the found dictations, the text and the current find, set one by one, with a guard for when they disagreed) is one `DictationSearch.Results` in ShepitCore, tested without a database, and the tuple of a found dictation is `DictationSearch.Found`; the model's `generation` and `pending` went, as a new search cancels the one before; Today's and Yesterday's starts are one `Calendar` helper shared by both lists. Not changed: Dictations' own handling in `MainWindow` (reading thousands of entries again is what it avoids), `limit: -1`, and `jumps`. Next: K8 and K9 on the test home.
