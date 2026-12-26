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

A commit that isn't in `main` is in its pull request: `git fetch origin refs/pull/<number>/head`.

## Results

| Date | Brief | On | Found | Beside it |
|---|---|---|---|---|
| 2026-12-26 | `swift-reviewer`, first | 1, 2, 3 | 2, 3; and 4, not known until then | "Room" was added to the brief afterwards and isn't tried |
| 2026-12-26 | `code-reviewer`, as it was | 1, 2, 3 | 3 | alone found a rule's language lost at a start by hand |
| 2026-12-26 | `design-reviewer`, first | seven pictures of 0.14.0 | all four known faults, 4 among them, and one new | called a heading wrong that the author had approved: it wasn't given the plan's Progress |

One run each, and the briefs were written by a session that knew the bugs.
