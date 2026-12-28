# The reviewers' exam

Old changes with a bug that got past the reviews, to try a reviewer's brief on. How the exam is held is in `docs/process.md` §7.

## Bugs that got past

A row for each, newest last. "Change" is what the reviewer is given: the commit before and the commit with the bug.

| # | Change | The bug | How it came out | Whose |
|---|---|---|---|---|
| 1 | 10da859 against its parent | The narrow window shows its middle: the smallest size set by hand is reset by the hosting controller | J14 | swift, design |
| 2 | 08ac4fc → aa061e4 | The name dialog holds the main actor, so all of Shepit stops, and it can stay behind other apps | J19 | swift |
| 3 | 2842e0a against its parent (ibatura/shepit#18) | Timers stand still under a dialog: the recording's clock, the longest dictation, a transcript's second | the author's check of the fix | swift, code |
| 4 | 08ac4fc → aa061e4 | A call rule's row leaves its name's field no room | the Swift reviewer's trial, then seen in 0.14.0 | design, swift |
| 5 | 673d18a → d9beb8f | A rule's name typed and not saved is lost when the rule is moved or one above it is removed, and a new rule comes up with a removed one's name | the everyday reviewer, on 0.14.1's branch | everyday |
| 6 | 86cf830 against its parent | Change beside the setup's hotkey can't be left with Esc: it answers "Add ⌃, ⌥, ⇧ or ⌘". Older: Settings had it from the first version | the author, trying the setup | everyday; no brief asks for it. Proposed line: "**A change of mind:** begun and left, by Esc, Cancel, a click elsewhere, closing the window" |
| 7 | 18917a0 against its parent (ibatura/shepit#14) | A test renames a made-up meeting and writes its name into the author's own `meeting-names.json` | the dates of the author's files compared around a test run, 2026-12-27 | code; the rule is in `docs/process.md` §8 |
| 8 | 4e85450 against its parent | The call panel's main button has no accent colour, as the panel is never key, and in light its white text is almost invisible. Not in this change, the same fault: the window's main buttons with another app in front (f3b2a9a, Home's Start transcript, was the first) | pictures for the author's presentation, 2026-12-28 | design, swift; no brief asks for it. Proposed line for `design-reviewer`: "**Not in front:** a floating panel, and a window behind another app, in light too: macOS draws their buttons differently" |

A commit that isn't in `main` is in its pull request: `git fetch origin refs/pull/<number>/head`.

## Results

| Date | Brief | On | Found | Beside it |
|---|---|---|---|---|
| 2026-12-26 | `swift-reviewer`, first | 1, 2, 3 | 2, 3; and 4, not known until then | "Room" was added to the brief afterwards and isn't tried |
| 2026-12-26 | `code-reviewer`, as it was | 1, 2, 3 | 3 | alone found a rule's language lost at a start by hand |
| 2026-12-26 | `design-reviewer`, first | seven pictures of 0.14.0 | all four known faults, 4 among them, and one new | called a heading wrong that the author had approved: it wasn't given the plan's Progress |

One run each, and the briefs were written by a session that knew the bugs.
