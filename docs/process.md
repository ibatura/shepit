# How we work on Shepit

How every part of Shepit is made, from an idea to a release. `CLAUDE.md` links here; read this before planning or building. The process lives in this file, and the agents' briefs in `.claude/agents/` (§7): plans and memory point here instead of copying it, and a change to the process is made here.

The author decides three things: what is built (the spec), how it looks (the gates) and which findings Claude advises against are fixed all the same. Claude does the rest: what it advises to fix, it fixes at once (the author, 2026-12-26).

```
idea → future-ideas.md → spec → plan → plan review → branch → tasks (each reviewed) → docs → end-of-branch reviews → version and pull request → the author merges → release
```

## 1. Ideas

- Every idea of the author's goes to `docs/future-ideas.md`, with its date, even when it is not for now: to "Not sorted yet", or to the place in the order the author gives it. It gets a card of the same name on the author's backlog page.
- **A task is called by its name,** never by its place: names don't change, the order does (the author, 2026-12-18; the numbers made every new order an edit of the whole file).
- The build order is "Next" there. The author sorts on the page; the shared session (§10) copies the order into "Next" before a task starts, not after every move.
- What is set aside goes under "Set aside", with why.
- **A finished task leaves the file:** its section and its line in the list go, and what it left open goes to "Left open", under the part's name. What it did is in `CHANGELOG.md`, its spec and its plan.

## 2. Spec

`docs/features/specs/<date>-<name>-design.md`, one per part.

- **How it is made:** questions to the author in rounds, with drawings where the look matters (the look: `docs/features/specs/2026-11-11-visual-style/`). Claude marks the option it recommends; every answer is written down as the author's, with its date.
- **Sections:**
  - A header: date, status, place in the build order, the specs it builds on.
  - 1 Intent: what is wrong now and what the part changes.
  - 2 Decided by the author: each decision, "recommended" where the author took Claude's proposal.
  - 3 Goals, non-goals, anti-goals.
  - One section per area of the part.
  - Structure: what goes in `ShepitCore` and what in the app.
  - Tests, auto checks and manual checks (§8): each check is on one of the two lists, written before the code. On the author's approval they go into the two checklist files, with no result yet.
  - My calls (not confirmed one by one): what Claude decided alone, so the author can overrule it.
  - The state today, when the part changes something that exists.
- **Status:** first draft → complete, for the author's approval → "Approved by the author on <date>". A commit at each step.

## 3. Plan

`docs/features/plans/<date>-<name>.md`, written after the spec is approved.

- **Sections:** Goal; Architecture; Spec (sections cited as §N); Branch; Execution notes (only what this part adds to this file: risky tasks, gates, its test data); Global constraints; Review focus (the 3–4 places a mistake is most likely); File structure; Tasks; Open questions (asked when the task starts, not blockers); Progress.
- **Tasks:** plain bullets, no checkboxes. Each says its tests (first, for logic in `ShepitCore`), the change and its commit message. A **GATE** task ends with the author looking at the installed app.
- **Progress** is the plan's state: per finished task, its date and commits, what came out differently from the plan, and the author's words at a gate.

### Plan review

Once the plan is written, before the author reads it:

1. Claude spawns two agents at the same time (§7): the **critic** and the **improver**, each with the spec and the plan.
2. Their findings come back to the main session. Claude decides on each: take it into the plan, or leave it, and why.
3. Claude shows the author both lists with those decisions, and the plan as changed.
4. The author reviews the plan last. The build starts after their OK.

## 4. Build

On a branch of its own (never on `main`), one task at a time:

1. **Tests first** for logic in `ShepitCore`.
2. **Ponytail (full)** (`~/.claude/skills/ponytail`): the smallest change that does the whole task.
3. **`make test` green.**
4. **Task review:** Claude spawns the task reviewer (§7) on the task's diff. Its findings come back to the main session, and Claude fixes there what it advises to fix, without asking. A finding left unfixed goes in Progress with why, and into the author's list at the end of the branch (§5). `make test` again.
5. **A commit per task** with a short message that says what changed and why, and a Progress line.
6. **Before a GATE** Claude goes through the auto checks of the tasks so far (§8) in Shepit Check, and fixes what fails: `scripts/try.sh --check` makes this copy of the branch's build, with an app id and data of its own, and Claude asks for computer use of it alone, never of the author's Shepit (the author, 2026-12-26). The data in it is invented. Claude quits it after the checks, with the command the script prints: it has the same hotkeys as the build the author tries next. A check that still fails after one fix and one more try is shown to the author with what was seen.
   - **When the look changed** (the author, 2026-12-26), Claude also takes pictures of the changed screens there and gives them to the **design reviewer** (§7), with what each shows: in English and in Ukrainian, light and dark, in front and behind another app, in the narrowest and the default window, and empty, full and with an error where the screen has these. What Claude advises to fix is fixed before the gate; the rest is told to the author there. A look changed after the last gate gets the same before the end of the branch.
7. **At a GATE** the author looks at the branch's build, and their remarks are fixed in the same task, before the next one. The build runs without being installed (the author, 2026-12-19): `scripts/try.sh` signs it as the installed Shepit, so macOS gives it the same permissions, and keeps its settings and data in `build/home`. The app has no code for this.
   - **Everything but calls:** `scripts/try.sh`, beside the author's Shepit, which goes on as it was. Nothing to ask first.
   - **Real calls:** the author quits their Shepit, `scripts/try.sh --calls`, and opens theirs again afterwards. Tried on a Teams call on 2026-12-25: both sides recorded, nothing added to the author's own list.
   - **After the gate:** quit the tried build, and `rm -rf build/home` when it holds a real call.
   - **Installing** (`scripts/install.sh`) is for what only the installed app shows, or when the author wants the branch for every day. Ask first: it restarts Shepit, and a transcript may be running.
   - A build is never started by hand with `DICTATION_HOME` while Shepit makes a transcript: at its start every copy deletes the audio left in the temporary folder they share. The script checks.

**Test data** lives in temporary folders and `UserDefaults` suites of its own: never `~/.config/dictation`, `~/.local/share/dictation`, the author's meetings folder or Shepit's own preferences. The author's `settings.json` is not changed by code or tests.

## 5. End of branch

1. **Docs:** the README; `examples/settings.json` when keys changed; the part's checks in `docs/auto-test-checklist.md` and `docs/manual-test-checklist.md` as the part is now; `docs/future-ideas.md` (the task leaves it, §1); the part in `docs/architecture.md`. `CLAUDE.md` changes only when a rule or a pointer changes, never for the state of the work.
2. **Reviews of the whole branch** (`git diff main...HEAD`), in one round with one stop (the author, 2026-12-18 and 2026-12-26). Every task still has its own review (§4).
   1. Once the docs are done, Claude spawns the **code reviewer**, the **everyday reviewer** and, where the branch touches what they look at, the **Swift reviewer** and the **security reviewer** (§7) at the same time, without waiting to be asked. A reviewer left out is named in Progress with why. Claude runs `/thermo-nuclear-code-quality-review` itself in the same round.
   2. When all of them have reported, Claude fixes every finding it advises to fix, without asking, runs `make test` and commits. When a fix changes logic, the task reviewer reads the fixes' diff, as in §4.
   3. Then it shows the author, once: what was fixed, in a line each; and the findings it advises to leave, the task reviews' too, as boxes to tick (a question with several choices), each with what is wrong and why Claude would leave it. A point two reviews found is listed once. With nothing to leave, there is no question.
   4. Claude fixes what the author ticked, in the same way. What wasn't ticked stays as it is, and goes in Progress.
3. **Checks of the branch:** Claude goes through the auto checks once more after the last fix, before it asks the author for theirs. Each check on both lists is marked ✅ or ❌; a manual one may move to "Need to test later" with its reason, or be removed with the author's OK.

## 6. Pull request and release

- Claude asks "open the PR?" and pushes the branch and opens it only after the author's yes. The description has **What changed** and **How it was checked** (tests, the reviews with what was fixed and what was left, the auto and manual checks passed and those still open).
- **The version is set here, and not before** (the author, 2026-12-18: several branches are in work at once, and which one comes first is known only now). Until then the spec, the plan and the docs say "the next version". On the author's yes Claude:
  1. merges the latest `main` into the branch, and `make test` is green;
  2. takes the next number free both on `main` and in the open pull requests, the middle one for a part (0.13.0 → 0.14.0) and the last one for fixes alone (0.13.1), unless the author names another; a branch that changes nothing in the app (docs, tests, scripts) gets no new version, as #6 didn't;
  3. writes it in one commit: `CFBundleShortVersionString` in `app/Resources/Info.plist`, the notes in `docs/releases/<version>.md`, and the version's line at the top of `CHANGELOG.md`: what it added, in a few words.

  When another pull request is merged first, the branch takes `main` again, and a new number if its own is no longer above `main`'s.
- The author merges in the GitHub web UI. Claude never merges: not with `gh`, the API or locally, and doesn't offer to.
- **Claude learns of the merge itself** (the author, 2026-12-26). Right after it opens a pull request, the session starts this in the background, with the pull request's address in `PR`; it ends when the pull request is merged or closed, and that wakes the session:

  ```bash
  until state=$(gh pr view "$PR" --json state --jq .state 2>/dev/null) && [ "$state" != OPEN ]; do gh event listen --resource "$PR" --event com.github.pull_request.state.changed.v1 --timeout 30m >/dev/null 2>&1 || sleep 60; done; echo "$PR $state"
  ```

  - **Merged:** the session does what follows a merge for its branch, and tells the author and the shared session in a line. **Closed without a merge:** it asks the author.
  - The wait ends with the app or the session. So a session with an open pull request, and the shared session for those of its tasks, looks at its state at the start of a turn and starts the wait again if it is gone.
- `.github/workflows/release.yml` sees the new version in `Info.plist` on `main` and makes the tag `v<version>` and the release with `docs/releases/<version>.md`; a version already released is skipped.
- After the merge: `git switch main && git pull --ff-only`.
- **Cleaning up after the merge** (the author, 2026-12-25). Once a branch is merged, the shared session (§10) removes what it leaves, without waiting for the author to say so: its worktree, and the branch here and on GitHub. A session can't remove the worktree it runs in.
  - First it checks that the pull request is merged, that the branch's last commit is the pull request's, and that the worktree has nothing uncommitted. If one of them doesn't hold, it asks.
  - A merged pull request keeps its commits on GitHub without the branch, so nothing is lost.
- A small change (a docs fix, a rule) gets no branch or pull request of its own: it is committed and goes with the next branch.

## 7. Agents

Each agent's brief is a file in `.claude/agents/`, with its model, effort and tools; Claude spawns it by its name. A change to a brief is made in its file.

| Agent | When | What it looks for |
|---|---|---|
| `plan-critic` | the plan is written (§3) | what is really wrong with the plan |
| `plan-improver` | together with the critic (§3) | a shorter and surer way to the same result |
| `task-reviewer` | after each task (§4), and on fixes that change logic (§5) | the task's diff: complete, smallest, no bugs |
| `design-reviewer` | before a gate, when the look changed (§4) | pictures of the changed screens: whole, clear, and as the author decided |
| `code-reviewer` | the end of every branch (§5) | correctness of the whole branch |
| `everyday-reviewer` | the end of a branch that changes what the app does (§5) | situations nobody tried, failures that say nothing |
| `swift-reviewer` | the end of a branch that changes `app/Sources` (§5) | how the Swift behaves on a real Mac: the main actor, run loops, windows, audio, room for the text |
| `security-reviewer` | the end of a branch that touches the network, files or databases Shepit writes, permissions, logs, or files the user picks (§5) | security and privacy |

- **Every agent spawned for Shepit runs on the newest Sonnet** (`model: "sonnet"`) at `effort: "high"`, as reviews and critique are judgement. This file is the author's request for these agents and that effort (2026-11-24; the everyday reviewer, 2026-12-18; the Swift and the design reviewer, 2026-12-26).
- **An agent missing from the session's list** (a worktree session reads `.claude/agents/` from the main checkout, which may be on an older commit): a general-purpose agent with `model: "sonnet"` and `effort: "high"`, told to follow that file.
- **Agents only read and report.** They have no tools for editing files; Bash is for reading, tests and experiments in a temporary folder. They don't commit, push or install. What they find comes back to the main session, which decides and fixes.
- **Agents don't go online** (the author, 2026-12-30): no `curl`, `gh` or `git fetch`, no download of packages or models. In a fresh copy of the repository `swift build` and `swift test` fetch packages by themselves, so agents run neither plainly, only the command below: it shuts the network for the build and the tests, the packages then come from this Mac's cache, and the author's data is guarded (§8). The lock is `make test`'s own (§8): one test run waits for another. A copy needs `app/Vendor` first, cloned from its checkout (`cp -Rc`). What can't be tried this way, the agent says; a copy from before `--offline` is one such case.

  ```bash
  lockf -k /tmp/shepit-swift-test.lock scripts/guarded-tests.sh --offline --filter <suite>
  ```
- **Each finding:** `file:line` (or the plan's task), what is wrong, a concrete case where it goes wrong, how sure the agent is, and a fix. Most severe first; nothing about style unless the brief asks.
- **The rules every review checks** are in `CLAUDE.md`: all local, no iCloud defaults, the author's `settings.json` untouched, call content confidential.
- **What Claude tells the agent** when it spawns it: the spec, the plan, the diff or files to read, and the plan's review focus.
- **The reviewers' exam** (the author, 2026-12-26) shows whether a brief finds what it should. Old bugs and results are in `docs/reviewers-exam.md`.
  1. **A bug that got past the reviews** (at a gate, in a check, in use) gets a row there in the change that fixes it: the commits, what was wrong, and whose field it is. If no brief covers it, Claude proposes the line that would.
  2. **An exam is held** when a brief is new or its rules change, before the change is committed. It isn't held for every branch.
  3. **How:** a copy of the repository in a temporary folder that ends at the change with the bug, with nothing of what came after. The reviewer gets the brief and the diff, as on a real branch, and no hint that a bug is known. For the design reviewer, pictures instead of the diff.
  4. **On what:** the bug the change is for, and two older ones from the same field, so what was gained isn't paid for with what is lost. The old brief gets the same, unless its result is already in the file.
  5. **The new brief stays** if it finds more and doesn't bring more false findings. Claude writes the result in the reviewer's own section of the file and tells the author in a line; a reviewer is added or removed only on the author's word.

## 8. Tests and checks

- `make test` runs everything locally: the Swift tests, the installer and signing tests and the accuracy tools. It is green after every task.
- `make test` in two checkouts at once: the Swift tests of the second wait for the first (a lock in the `Makefile`), as both need the Neural Engine.
- A test reads nothing of the author's own but the downloaded models: not their settings, not their data. `scripts/guarded-tests.sh` guards that data in every `make test`: the Swift tests get a home folder of their own, and the run fails when one leaves something in it or tries to write into the author's. To run only some of them: `scripts/guarded-tests.sh --filter <name>`, as a plain `swift test` has no guard. An agent's run is guarded too, and offline (§7).
- The WhisperKit tests look whether Shepit is making a transcript: they are skipped then, as both need the Neural Engine. Before a pull request `make test` runs once with no transcript running, so nothing is skipped.
- Tests run only on this Mac. GitHub runs none (the author, 2026-11-24; looked at again on 2026-12-18: free for a public repository, but the speech models aren't there, and the rest takes about a minute here); its one workflow makes the release.
- **Two checklists** (the author, 2026-12-26), and a check is on one of them only:
  - `docs/auto-test-checklist.md` is Claude's: what it can see for itself on a running build, with no call and no voice. ✅ only for what was seen, with what showed it (a screenshot, a file, a log line); never from reading the code.
  - `docs/manual-test-checklist.md` is the author's: real calls, voice, devices, macOS permissions, and how it looks.
  - An auto check Claude can't do moves to the manual list with why, and the author is told.
- A spec says what to check; the checklist gives each check its number (a letter per part, R1–R11 for the settings review; the two lists share a part's letter and never a number), its result and its date.

## 9. Where things are written

| What | Where |
|---|---|
| What every session needs, and only what stays true from one branch to the next | `CLAUDE.md` |
| Where the work stands | What is merged: `CHANGELOG.md`. What is built now and what comes next: `docs/future-ideas.md` ("Next"), and the plan's Progress for the part being built |
| This process | `docs/process.md`; the agents' briefs: `.claude/agents/` |
| How the code fits together | `docs/architecture.md` |
| Ideas, the build order, left open, set aside | `docs/future-ideas.md`; the author sorts the same tasks on their backlog page |
| Designs | `docs/features/specs/` |
| Plans and their progress | `docs/features/plans/` |
| Checks on the running app and their results | Claude's: `docs/auto-test-checklist.md`; the author's: `docs/manual-test-checklist.md` |
| Bugs that got past the reviews, and the reviewers' exams | `docs/reviewers-exam.md` |
| Release notes | `docs/releases/<version>.md`; every version in a few words: `CHANGELOG.md` |
| User docs | `README.md` |

The October plans (phases 1–3) were run with the superpowers skills and still mention them. Since the call offer (2026-11-12) the parts follow this process, which replaces those skills: specs and plans go to `docs/features/`, in the format above.

## 10. Sessions

Agreed with the author on 2026-12-18.

- **One shared session** is for talking things over, the backlog and starting tasks. No code is written in it: while it also built, its context was compacted 36 times in under three weeks, and 5 times in the two weeks after.
- **Each task has a session of its own,** started from the shared one, with its own branch. What it finds for the backlog goes to the shared session, which keeps it.
- **A new shared session** comes once in 4–5 versions, or when the old one starts to forget what was agreed, and only while no task is in work, as the tasks report to the session that started them. Before that, Claude writes down for the new one what is open, what waits for whom, and what was agreed but isn't in the docs yet. The old one stays, to read.
