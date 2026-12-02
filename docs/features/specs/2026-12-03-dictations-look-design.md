# The Dictations section's new look: design

- **Date:** 2026-12-03
- **Status:** first draft; rounds 1 and 2 answered and round 3 asked on 2026-12-03.
- **Place in the build order:** "Next" item 3 in `docs/future-ideas.md`, "A new look for dictation", its second half. The panel is merged (2026-12-02, release `v0.5.0`). The author decided on 2026-12-01 that the Dictations section is a part of its own, right after the panel (`2026-12-01-dictation-look-design.md` §2). The author, 2026-12-03: start the spec.
- **Builds on:**
  - the visual style, `docs/features/specs/2026-11-11-visual-style/`: §5.3 Dictations and mockup 4; native first, system materials and fonts, SF Symbols, one accent colour;
  - the Dictations and Dictionary design, `2026-11-16-dictations-dictionary-design.md` §5: what the section does today;
  - the dictation look design, `2026-12-01-dictation-look-design.md`: the panel this section should match.
- **Drawings:** `2026-12-03-dictations-look-drawings.html` in this folder, rounds 1–3.

## 1. Intent

The Dictations section has kept every dictation, with the app it went to, since 2026-11-17. It works, but it looks like the first draft it was. It is a plain list with grey day titles. Each row has the text, one grey line with the time, the app and the word count, and a Copy button. The author tried it on 2026-11-16 and had remarks on its design. They were set aside under "Minor ideas" but not written down.

Now that the dictation panel has its new look, this section is the last part of dictation that still looks as it did. This part redraws it in the style of the window and the panel. What the section does stays the same, unless the author asks for more.

## 2. Decided by the author

- **Start with the spec** (2026-12-03).
- **Direction A, today's list, tidied** (2026-12-03, recommended). The author: "I like drawing A that you propose. Everything is very nice, I like it all." No remarks from 2026-11-16 were remembered.
- **A search field at the top** (recommended). The author: "Search dictations is great, I like it a lot."
- **Today, Yesterday and then each day as a rounded group** (recommended). The author: "How Today and Yesterday are split, I like that a lot too."
- **The app's icon in front of each dictation** (recommended). The author: the icons make sense.
- **Each day's counts in its title**, "Today · 3 dictations · 50 words" (recommended). The author: "we keep it."
- **Copy as a quiet icon on every row** (recommended). The author: "looks really cool."
- **The known slowness is fixed in this part** (recommended): a new dictation doesn't rebuild every loaded row before the paste.
- **Meetings gets Today and Yesterday too** (the author's own, 2026-12-03). Meetings' list has This week and Last week, then months, but no Today or Yesterday. It gets them, so that it matches Dictations. This is a commit of its own in this part.

Round 2 (2026-12-03), every recommendation taken as drawn. The author: "the search, great; where it says found, great."

- **Search covers the chosen period** (recommended). When nothing is found there, a button searches all history, and the period menu then says All history.
- **The found word is highlighted, and a found dictation shows its whole text** (recommended).
- **Search looks only in the dictation's text** (recommended).
- **A dictation with no app shows a grey placeholder icon** (recommended). The author: "a nice placeholder."
- **Meetings' groups are Today, Yesterday, This week, Last week, then months** (recommended). Under Today and Yesterday, a row shows the time without the weekday.
- **Meetings' group titles have no counts** (recommended).
- **Arrows to step through what was found** (the author's own). With "20 found", arrows next to it, or somewhere else, go from one find to the next. Drawn in round 3.
- **The recent groups' titles could stand out more** (the author's own, in question): Today, Yesterday and This week in Meetings. Drawn in round 3.

## Round 1: questions (2026-12-03)

Drawn in round 1: today's section and the directions A, B and C.

1. **What didn't you like when you tried the section on 2026-11-16?** Those remarks were not written down. Anything you remember, or anything you see now.
2. **Direction:**
   - **A, today's list, tidied** (recommended). Most dictations are a line or two, so a list that shows them whole is the quickest way to find one and copy it again.
   - **B, the list, and the chosen dictation beside it**, as in Meetings and People. Every text takes a click to read.
   - **C, a timeline**, like a chat. It reads well, but fewer dictations fit on the screen.
3. **A search field at the top**, to find a word in any dictation of the period (recommended). With thousands of dictations, scrolling is slow, and search is how a lost text is found. How it searches (and on which index) is settled later in this spec.
4. **The app's icon in front of each dictation** (recommended), taken from the app's bundle id. The store has kept the bundle id since 2026-11-17, but nothing reads it yet. A dictation with no app shows no icon.
5. **Each day's counts in its title**, "Today · 3 dictations · 50 words" (recommended).
6. **Copy as a quiet icon on every row** (recommended), or the Copy button as it is now. Either way, Copy also stays in the right-click menu.
7. **Take in a known slowness** (recommended), since the list is being redone anyway. A new dictation, with the section open and a long period scrolled far down, reloads and rebuilds every loaded row before the text is pasted ("Dictations and Dictionary: left open" in `docs/future-ideas.md`).

## Round 2: questions (2026-12-03)

Drawn in round 2: a search with results, a search with none, a dictation with no app, and Meetings' list now and with Today and Yesterday.

1. **What search covers:**
   - **The chosen period** (recommended). When nothing is found there, a button searches all history.
   - **Always all history**, whatever the period menu says.
2. **While searching:**
   - **The found word is highlighted, and each found dictation shows its whole text** (recommended), so the word is always in sight.
   - Rows stay cut to two lines, as without a search.
3. **What search looks in:**
   - **Only the dictation's text** (recommended).
   - The text and the app's name.
4. **A dictation with no app** (made before 2026-11-17, or when the app was unknown):
   - **A grey placeholder icon** (recommended), so every text starts at the same place.
   - Nothing, so the text starts further left.
5. **Meetings' groups:**
   - **Today, Yesterday, This week, Last week, then months** (recommended). Under Today and Yesterday, a row shows the time without the weekday ("10:00 · 48 min · Teams"). On a Monday, Yesterday is Sunday, and This week holds only what is left after Today and Yesterday.
6. **Counts in Meetings' group titles**, as in Dictations ("Today · 2 meetings"):
   - **No** (recommended). Meetings' list is a narrow column, and its rows already show each meeting's length.
   - Yes, for the same look as Dictations.

## Round 3: questions (2026-12-03)

Drawn in round 3: the arrows through what was found, and Meetings' group titles now and three ways to make them stand out.

1. **Stepping through what was found:**
   - **"3 of 24" and ↑ ↓ arrows next to the search field** (recommended), as the find bar in Safari and Notes. The count is of every found word. The current one is orange, its dictation is marked, and the list scrolls to it. Return and ⌘G go to the next; ⇧Return and ⇧⌘G to the previous. The arrows show only while there is a search.
   - The count is of dictations, and the arrows go from dictation to dictation.
2. **The recent groups' titles** (Today, Yesterday, This week; months stay small and grey):
   - **a.** Bigger, in black.
   - **b. As a, with Today in the accent colour** (recommended), as Calendar marks today.
   - **c.** Tinted labels.
   - As now.

   Dictations' day titles take the same style, so the two sections match.

## The state today

From `DictationsView`, `DictationsModel` and `DictationPage` (2026-12-03):

- **Top bar:** the period menu on the right (Today … All history; Last month by default, remembered).
- **List:** one flat `List`, newest first. Each day has a grey title: Today, Yesterday, "13 November", or with the year when it isn't this year. A row has the text cut to two lines (a click opens the whole text in place), "14:02 · Slack · 7 words" in grey, and a Copy button. The right-click menu has Copy and Delete…, and Delete asks first. Pages of 200 load as the list scrolls.
- **Empty:** "History is off" with a button to History and privacy; "No dictations in this period"; "No dictations yet".
- **Bottom bar:** "Kept for 30 days" (or "Kept forever"), which opens History and privacy, and Clear history….
- **What a dictation holds** (`dictations.sqlite`): the time, the app's name and bundle id, the text and its word count. Nothing else: the language, the audio's length and the wait are only in `stats.sqlite`, which has no text.
