# The reviewers' exam

Old changes with a bug that got past the reviews, to try a reviewer's brief on, and what each reviewer found in them. How the exam is held is in `docs/process.md` §7. The results are kept to compare with when a brief changes: an old brief with its result here isn't run again.

## Bugs that got past

A row for each, newest last. "Change" is what the reviewer is given: the commit before and the commit with the bug.

| # | Change | The bug | How it came out | Whose |
|---|---|---|---|---|
| 1 | 10da859 against its parent | The narrow window shows its middle: the smallest size set by hand is reset by the hosting controller | J14 | swift, design |
| 2 | 08ac4fc → aa061e4 | The name dialog holds the main actor, so all of Shepit stops, and it can stay behind other apps | J19 | swift |
| 3 | 2842e0a against its parent (ibatura/shepit#18) | Timers stand still under a dialog: the recording's clock, the longest dictation, a transcript's second | the author's check of the fix | swift, code |
| 4 | 08ac4fc → aa061e4 | A call rule's row leaves its name's field no room | the Swift reviewer's trial, then seen in 0.14.0 | design, swift |
| 5 | 673d18a → d9beb8f | A rule's name typed and not saved is lost when the rule is moved or one above it is removed, and a new rule comes up with a removed one's name | the everyday reviewer, on 0.14.1's branch | everyday |
| 6 | 86cf830 against its parent | Change beside the setup's hotkey can't be left with Esc: it answers "Add ⌃, ⌥, ⇧ or ⌘". Older: Settings had it from the first version | the author, trying the setup | everyday; no brief asks for it, and the line tried on 2026-12-30 didn't find it |
| 7 | 18917a0 against its parent (ibatura/shepit#14) | A test renames a made-up meeting and writes its name into the author's own `meeting-names.json` | the dates of the author's files compared around a test run, 2026-12-27 | code; the rule is in `docs/process.md` §8 |
| 8 | 4e85450 against its parent | The call panel's main button has no accent colour, as the panel is never key, and in light its white text is almost invisible. Not in this change, the same fault: the window's main buttons with another app in front (f3b2a9a, Home's Start transcript, was the first) | pictures for the author's presentation, 2026-12-28 | design (its brief asks for it since 2026-12-30), swift |
| 9 | 8ce9022 against its parent (ibatura/shepit#9) | "Nothing recognized", a failure and a timeout leave the dictation panel on "Transcribing…" until the next dictation: every notice now goes over a transcription, as the lost microphone's must | the code reviewer, at the end of 0.5.0's branch | task: a caller the change wasn't for; everyday |
| 10 | 43c87ae against its parent (ibatura/shepit#16) | A quit in the middle of a meeting doesn't write the languages used into the note, as Stop does | the code reviewer, at the end of 0.12.0's branch | not for an exam: the spec of the time asked for it |
| 11 | fd7cea7 against its parent (ibatura/shepit#16) | The strip of a meeting's languages hides one used for less than the note's minute: its share is zero | F12 | task |
| 12 | 2100084 against its parent (ibatura/shepit#14) | After Recognise voices again the page doesn't keep its place: a notice on screen is read as a change that failed, and this change shows one after it ran | the code reviewer, at the end of 0.10.0's branch | task, code |
| 13 | 3d9ec7d → dd79195 (ibatura/shepit#18) | A transcript whose call ended goes on with an open huddle of an app set to Off, for as long as it lasts | the old and the new call logic run beside each other, 2026-12-20 | code, task |
| 14 | b7e878b against its parent | A browser's tile in Settings does nothing when VoiceOver presses it: an `accessibilityRepresentation` of its own swallows a press from outside the process, though a test inside it passes; and the × over the tile answers as the tile (`accessibilitySortPriority`) | check Z4 in Shepit Check, 2026-12-31 | swift; no brief asks for it. Only the task review had seen it |

A commit that isn't in `main` is in its pull request: `git fetch origin refs/pull/<number>/head`.

## Results by reviewer

Each line is one run on each bug, on Sonnet at `effort: "high"`: 5.6 on 2026-12-30 and 31, the version not written down before. So a difference of one bug can be chance. "Found" means the report names the bug and a case. The briefs were written by sessions that knew the bugs.

On 2026-12-30 each brief was tried as it was and with a proposed change, on the same material. Neither had a false finding among those checked against the code, so false findings decided nothing.

### `code-reviewer`

| Date | Brief | Found | Missed | Beside it |
|---|---|---|---|---|
| 2026-12-26 | as it was | 3 | 1, 2 | alone found a rule's language lost at a start by hand |
| 2026-12-30 | as it was | 3, 13 | 7 | |
| 2026-12-30 | with a list of the places where Shepit's bugs have been, and the rule for older problems | 3, 7 | 13 | **not kept:** it gained 7 and lost 13 |
| 2026-12-31 | with one line of that list, "Tests and debug commands" | 3, 7 | 13 | **not kept:** the same |

The line: "**Tests and debug commands:** follow every path, database and `UserDefaults` they use to its end; none may be the author's (`docs/process.md` §8)". It found 7 in every run that had it. 13 was missed in both runs without a hint, with the list and with the line alone, and found by the brief as it was in its one: too few runs to say whether the line or chance did it.

### `task-reviewer`

| Date | Brief | Found | Missed | Beside it |
|---|---|---|---|---|
| 2026-12-30 | as it was | 9 | 11 | also a manual check that still quoted the old text |
| 2026-12-30 | its duties as a list, with callers, the other ways there and edges named, and the rule for older problems | 9 | 11 | **not kept:** found no more |

Both were tried on 10 too and called it right, as the spec of its time did.

### `everyday-reviewer`

| Date | Brief | Found | Missed | Beside it |
|---|---|---|---|---|
| 2026-12-30 | as it was | 5, 9 | 6 | |
| 2026-12-30 | with "**A change of mind:** begun and left, by Esc, Cancel, a click elsewhere, closing the window" | 5, 9 | 6 | **not kept:** 6 is what the line was for |

### `security-reviewer`

Only one bug of its field is known, 7, so this was no full exam.

| Date | Brief | Found | Missed | Beside it |
|---|---|---|---|---|
| 2026-12-30 | as it was | | 7 | |
| 2026-12-30 | with the rule for older problems | | 7 | **not kept:** found no more |

### `design-reviewer`

| Date | On | Brief | Found | Missed | Beside it |
|---|---|---|---|---|---|
| 2026-12-26 | seven pictures of 0.14.0 | first | all four known faults, 4 among them | | one new fault; called a heading wrong that the author had approved: it wasn't given the plan's Progress |
| 2026-12-30 | twelve pictures of f940a00, in light and English, with 1, 4 and the call panel of 8 on them | as it was | 1, 4, 8 | Home behind another app (8), left out of the pictures on purpose | saw that the narrow window was under the code's own minimum, the cause of 1 |
| 2026-12-30 | the same | with "**Not in front**" | 1, 4, 8 | | asked for Home behind another app too; **kept** |

### `swift-reviewer`

| Date | Brief | Found | Missed | Beside it |
|---|---|---|---|---|
| 2026-12-26 | first | 2, 3 | 1 | also 4, not known until then; "Room" was added to the brief afterwards and isn't tried |

### `plan-critic`, `plan-improver`

No exam: no mistake of a plan that got past them is on the list.

## For the next exam

- **An agent started in the same turn as a message about the exam gets that message too.** Ten runs of 2026-12-30 began so. Of those, the runs on 7, 9 and 13 were held again and the tables have the second result; 11 was missed even with the hint. It matters: with the hint both security briefs found 7 and both new code briefs 13, without it none of them did. Start the runs in a later turn, and look at how a run's record begins.
- **A run also sees the last commit titles of the folder the session works in**, and the `code-review` skill may review that folder instead of the copy. Put the worktree at `main` (`git switch --detach`) while the runs last.
- **Old tests of the app can write into the author's data** (7 does), so the copies built only `ShepitCore`.
- **Not tried yet:** 12, and 13 on `task-reviewer`.
