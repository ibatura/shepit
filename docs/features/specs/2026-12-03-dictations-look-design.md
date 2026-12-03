# The Dictations section's new look: design

- **Date:** 2026-12-03
- **Status:** approved by the author on 2026-12-03. The plan review corrected two lines (§5, §7), noted in §10.
- **Place in the build order:** "Next" item 3 in `docs/future-ideas.md`, "A new look for dictation", its second half. The panel is merged (2026-12-02, release `v0.5.0`). The author decided on 2026-12-01 that the Dictations section is a part of its own, right after the panel (`2026-12-01-dictation-look-design.md` §2). The author, 2026-12-03: start the spec.
- **Builds on:**
  - the visual style, `docs/features/specs/2026-11-11-visual-style/`: §5.3 Dictations and mockup 4; native first, system materials and fonts, SF Symbols, one accent colour;
  - the Dictations and Dictionary design, `2026-11-16-dictations-dictionary-design.md` §5: what the section does today;
  - the dictation look design, `2026-12-01-dictation-look-design.md`: the panel this section should match;
  - the meetings design, `2026-11-14-meetings-design.md`: Meetings' list, whose groups change here;
  - the query plans design, `2026-11-24-query-plans-design.md`: every read on an index, long reads off the main thread.
- **Drawings:** `2026-12-03-dictations-look-drawings.html` in this folder, rounds 1–3.

## 1. Intent

The Dictations section has kept every dictation, with the app it went to, since 2026-11-17. It works, but it looks like the first draft it was. It is a plain list with grey day titles. Each row has the text, one grey line with the time, the app and the word count, and a Copy button. The author tried it on 2026-11-16 and had remarks on its design. They were set aside under "Minor ideas" but not written down.

Now that the dictation panel has its new look, this section is the last part of dictation that still looks as it did. This part redraws it in the style of the window and the panel: days as rounded groups with their counts, the app's icon on each dictation, and Copy as an icon. It adds a search that steps through what it finds, and it removes a known wait before a paste. Meetings' list gets Today and Yesterday, so the two lists group time the same way.

## 2. Decided by the author

Round 1 (2026-12-03). The author: "I like drawing A that you propose. Everything is very nice, I like it all." No remarks from 2026-11-16 were remembered.

- **Start with the spec** (2026-12-03).
- **Direction A, today's list, tidied** (recommended). The other directions were B, the list with the chosen dictation beside it, and C, a timeline.
- **A search field at the top** (recommended). The author: "Search dictations is great, I like it a lot."
- **Today, Yesterday and then each day as a rounded group** (recommended). The author: "How Today and Yesterday are split, I like that a lot too."
- **The app's icon in front of each dictation** (recommended). The author: the icons make sense.
- **Each day's counts in its title**, "Today · 3 dictations · 50 words" (recommended). The author: "we keep it."
- **Copy as a quiet icon on every row** (recommended). The author: "looks really cool."
- **The known slowness is fixed in this part** (recommended): a new dictation doesn't rebuild every loaded row before the paste.
- **Meetings gets Today and Yesterday too** (the author's own). Meetings' list has This week and Last week, then months, but no Today or Yesterday. It gets them, so that it matches Dictations. This is a commit of its own in this part.

Round 2 (2026-12-03), every recommendation taken as drawn. The author: "the search, great; where it says found, great."

- **Search covers the chosen period** (recommended). When nothing is found there, a button searches all history, and the period menu then says All history.
- **The found word is highlighted, and a found dictation shows its whole text** (recommended).
- **Search looks only in the dictation's text** (recommended).
- **A dictation with no app shows a grey placeholder icon** (recommended). The author: "a nice placeholder."
- **Meetings' groups are Today, Yesterday, This week, Last week, then months** (recommended). Under Today and Yesterday, a row shows the time without the weekday.
- **Meetings' group titles have no counts** (recommended).
- **Arrows to step through what was found** (the author's own; drawn in round 3).
- **The recent groups' titles could stand out more** (the author's own; drawn in round 3).

Round 3 (2026-12-03). The author: "1, as you recommend; 2, option b."

- **"3 of 24" and ↑ ↓ arrows next to the search field** (recommended), as the find bar in Safari and Notes. The count is of every found word; Return and ⌘G go to the next, ⇧Return and ⇧⌘G to the previous.
- **Option b for the group titles** (recommended): the recent groups' titles bigger and in black, Today in the accent colour, as Calendar marks today; months stay small and grey. Dictations' day titles take the same style.

## 3. Goals, non-goals, anti-goals

- **Goals:**
  - the look of direction A, in the window's style;
  - search in the period's text, with every find highlighted and arrows through them;
  - each app's icon, each day's counts, Copy as an icon;
  - a new dictation pasted without waiting for the list;
  - Meetings' Today and Yesterday, and the same title style in both lists.
- **Non-goals:**
  - search in meetings (decided on 2026-11-11: Obsidian searches the notes);
  - a filter by app;
  - editing a dictation's text;
  - Home's and the menu's lists of recent dictations;
  - the Dictionary section's look (the next part, `docs/future-ideas.md`).
- **Anti-goals:**
  - no change to `dictations.sqlite`'s schema;
  - no dictation text or search word in a log, a file or `stats.sqlite`;
  - nothing that slows dictation itself.

## 4. The list

Drawn as A in round 1.

- **Top bar:** the search field on the left (§5), the period menu on the right as now.
- **Days:** each day is a rounded group on the grouped background, as in System Settings, under its title.
  - The title is Today, Yesterday, then the date with its weekday ("13 November (Friday)", with the year when it isn't this year: "31 December 2025 (Wednesday)"). The author at the Task 2 gate (2026-12-03): add the weekday, so a date says which day it was.
  - After it, in grey: "· 3 dictations · 50 words" ("1 dictation", "1 word"). The counts are of the whole day; while searching, of what was found.
  - Title style (option b, round 3): Today in the accent colour, every other day's title in black, at the size of a headline.
- **A row:**
  - the app's icon (20 pt), taken from the app's bundle id; a grey placeholder with a microphone when there is no app, or the app is no longer on this Mac;
  - the text, cut to two lines with "…"; a click opens the whole text in place, and another click closes it, as now;
  - under the text, in grey, "Slack · 7 words", or "7 words" without an app;
  - the time ("14:02") on the right;
  - Copy, a quiet icon, on the far right. It copies the whole text and shows "Copied" in the panel, as Copy does elsewhere.
  - Delete…, a quiet trash icon, after Copy; it asks first. The author at the Task 7 gate (2026-12-03): Delete only in the right-click menu wasn't found.
- **Right-click:** Copy and Delete…, as now, as well as the icons. Delete asks first.
- **Bottom bar:** "Kept for 30 days" (or "Kept forever"), which opens History and privacy, and Clear history…, as now.
- **Empty:** "History is off", "No dictations in this period" and "No dictations yet", as now; and the search's own (§5).
- **Loading:** pages of 200 as the list scrolls, as now. A page always ends at a day's end, so each day's counts are whole.

## 5. Search

Drawn in rounds 2 and 3.

- **The field** is on the left of the top bar, with a magnifier and a clear button. ⌘F puts the cursor in it; Esc clears it.
- **What it finds:** dictations of the chosen period whose text has the typed text, as one phrase, as a find bar does, regardless of case. The search starts while typing, after a short pause.
- **Results:** every found dictation of the period, newest first, in its day's group, with no pages. A found dictation shows its whole text, every find in it highlighted.
- **Stepping:** "3 of 24" and ↑ ↓ next to the field, shown only while there is a search.
  - The count is of every found word, across all found dictations.
  - The current find is orange (the others pale yellow), its dictation is marked, and the list scrolls to it.
  - It starts at the newest find, "1 of 24".
  - Return and ⌘G go to the next; ⇧Return and ⇧⌘G to the previous; after the last comes the first.
- **The period:** changing it while searching searches the new period.
- **Nothing found:** "No dictations with “invoice”" and "Nothing in Last month." with a button, Search all history, that sets the period menu to All history. With All history already chosen, "Nothing in all history." and no button.
- **Leaving the section** clears the search.

## 6. A new dictation without the wait

Today a new dictation, with the window open on Dictations, reads every loaded entry again and rebuilds every line before the text is pasted ("Dictations and Dictionary: left open" in `docs/future-ideas.md`). With All history scrolled to 5000 entries, that delays the paste.

- **A new dictation** reads only the entries newer than the newest one shown and puts their lines on top.
- **A deleted dictation** is taken out of the list without reading it again.
- **Clear history… and the daily removal of old dictations** read the list again, as now.
- **While searching**, a new dictation that matches comes in on top, and the count grows.

## 7. Meetings' groups

Drawn in rounds 2 and 3.

- **Groups:** the running transcript first, as now; then Today, Yesterday, This week, Last week, then each month.
  - On a Monday, Yesterday is Sunday, and there is no This week group: Today is its own group.
  - An empty group isn't shown.
- **Rows:** under Today and Yesterday, "10:00 · 48 min · Teams"; under This week and Last week, "Tue 10:00 · …" as now; under a month, "3 Oct, 09:05 · …" as now.
- **Titles** (option b): Today in the accent colour; Yesterday, This week and Last week in black, at the size of a headline; months small and grey, as now. No counts.

## 8. Structure

- **`ShepitCore`:**
  - `DictationPage`: day lines carry their title, whether they are today, and the day's dictation and word counts. Rows carry whether they are the first or the last of their day, for the group's rounded corners.
  - A new pure `DictationSearch`: the found ranges in a text (case-insensitive; apostrophes ' ’ ʼ count as one), the count of finds, and the next and previous find.
  - `DictationStore`:
    - its change callback says what changed: an entry added, an entry deleted, or the list cleared or pruned;
    - a page is completed to the end of its last day;
    - a read of every entry in a period, for search.
  - `MeetingPage.list`: the Today and Yesterday groups, the time formats, and each group's kind (today, recent, month) for its title.
- **The app:**
  - `DictationsView`: the search bar, the rows with icons and the rounded groups, the titles, the finds' highlights.
  - `DictationsModel`: the search, the current find, and the list kept current from the store's changes (§6).
  - App icons from `NSWorkspace`, kept in memory by bundle id.
  - `MeetingsView`: the group titles by kind.
  - `AppHost`: passes the store's change to the window.
- **Search reads off the main thread**, the newest search winning, as the long reads of the query plans part do. It matches in Swift: SQLite's `LIKE` and `lower()` fold case only for ASCII, so a Cyrillic word wouldn't be found in another case. The read uses the `dictations_time` index for a period; All history reads the whole table, by design.

## 9. Tests and manual checks

- **Tests first, in `ShepitCore`:**
  - `DictationPage`: titles, the today flag, counts (one and many), first and last rows, a page completed to its day's end.
  - `DictationSearch`: Cyrillic and Latin in either case, ' ’ ʼ as one, Ukrainian letters kept apart (й and и, ї and і), several finds in one text, the count, next and previous with wrapping.
  - `DictationStore`: the change kinds, the completed page, the period read; `EXPLAIN QUERY PLAN` on each new or changed query.
  - `MeetingPage.list`: Today, Yesterday, This week, Last week and months, a Monday, the time formats, the group kinds.
- **In `ShepitTests`:** `DictationsModel` takes a new dictation with one small read and a delete with none; search results, the current find, a new dictation while searching.
- **Manual checks** (numbered in `docs/manual-test-checklist.md`):
  - the look in light and dark, next to drawing A;
  - search: a Cyrillic word in another case, the highlights, the arrows and the keys, Search all history, Esc, leaving the section;
  - a dictation with no app, and one whose app was removed;
  - in a test home with 5000 dictations and All history scrolled to the end, a new dictation pastes without a wait;
  - Meetings' groups on a weekday and on a Monday, and their titles.

## 10. My calls (not confirmed one by one)

- **Copied** shows in the panel, as Copy does elsewhere in the window; the icon doesn't change.
- **The copy icon** is `doc.on.doc`, always shown in the secondary colour, with "Copy" for VoiceOver.
- **The placeholder** is a microphone (`mic`) on a grey rounded square; an app no longer on this Mac gets it too.
- **Dictations' day titles:** Today in the accent colour, every other day as Yesterday. Days are Dictations' only level of group, so none is small and grey.
- **Last week** has a black title, like This week; the round 3 drawing didn't show it.
- **Search:** case-insensitive, but Ukrainian letters with marks stay letters of their own (й isn't и). It starts after a pause of about 0.25 s. ⌘F and Esc as in §5. Leaving the section clears it.
- **No full-text index** (FTS5): it would change the schema. If search gets slow, it is the next step.
- **Search results come whole**, with no pages: found dictations are few.
- **Stepping wraps** from the last find to the first.
- **Day counts are exact:** a page ends at a day's end, rather than a separate query per day.
- **Corrected by the plan review** (2026-12-03): §5 said "the typed words"; it is the typed text as one phrase, as a find bar does. §7 said that on a Monday "This week holds only Today"; Today is its own group, so there is no This week group then.

## 11. The state today

From `DictationsView`, `DictationsModel` and `DictationPage` (2026-12-03):

- **Top bar:** the period menu on the right (Today … All history; Last month by default, remembered).
- **List:** one flat `List`, newest first. Each day has a grey title: Today, Yesterday, "13 November", or with the year when it isn't this year. A row has the text cut to two lines (a click opens the whole text in place), "14:02 · Slack · 7 words" in grey, and a Copy button. The right-click menu has Copy and Delete…, and Delete asks first. Pages of 200 load as the list scrolls.
- **Empty:** "History is off" with a button to History and privacy; "No dictations in this period"; "No dictations yet".
- **Bottom bar:** "Kept for 30 days" (or "Kept forever"), which opens History and privacy, and Clear history….
- **What a dictation holds** (`dictations.sqlite`): the time, the app's name and bundle id, the text and its word count. Nothing else: the language, the audio's length and the wait are only in `stats.sqlite`, which has no text. Nothing reads the bundle id yet.
- **A store change** (`DictationStore.changed`) says nothing of what changed: the window reads every loaded entry again.
- **Meetings' list** (`MeetingPage.list`): the running transcript, then This week and Last week ("Tue 10:00 · 48 min · Teams"), then months ("3 Oct, 09:05 · 48 min"), with small grey section titles.
