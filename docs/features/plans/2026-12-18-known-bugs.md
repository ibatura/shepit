# Known bugs, fixed together: implementation plan

**Goal:** every bug of Next item 3 fixed, with a test where it can have one, or marked in `docs/future-ideas.md` with why not (spec §11). First the four that matter most to the author: a transcript started by hand stops with its call, a meeting whose people weren't told apart says so and can be detected again, «Увага на екран» isn't written, a meeting asks for the microphone.

**Architecture:**
- **`ShepitCore`:**
  - `CallOffer`: a transcript belongs to the first call confirmed while it records; Keep recording answers one end; a newer call takes the place of one with no transcript; a start that failed gives the offer back.
  - `SpeakerDetection` (new): the two tries of speaker detection and why they gave nobody, used at Stop and by Detect again.
  - `KeptCall` (new): the call's audio of one meeting, `failed/meeting-<id>.wav`, and `meeting-<id>.json` with the lines' places and times.
  - `Inventions` (new, small): what Whisper writes that nobody said.
  - `MeetingNote`, `MeetingStore`, `SQLiteFile`, `NameImport`, `Dictionary`, `RuleEdit`: the smaller bugs.
- **The app:** the microphone's prompt, the red box and the red line, hints, the window's refresh.

**Spec:** `docs/features/specs/2026-12-18-known-bugs-design.md` ("the spec"; cited as §N). Approved by the author on 2026-12-18.

**Branch:** `claude/known-bugs-fixed-9895f2`, from the local `known-bugs` (`main` at 36f0f9d, v0.13.0, plus docs commits).

## Execution notes

- **Tasks 2 and 3 are risky:** every call goes through `CallOffer`. Their reviewer reads every event and phase, and checks that with one call at a time the offers, names, countdowns and effects stay as they are. The tests that change are named in the tasks; every other `CallOfferTests` test passes as it is.
- **Task 6 is risky:** it changes how every database opens and how every note change is undone. Its reviewer reads every caller of `transaction`, `change` and `SQLiteFile.init`.
- **Tasks 7 and 8 are risky:** they touch the end of every meeting, and keep call audio. Their reviewer follows the audio file through every way out of a session (Stop, a failed start, an interrupt, a crash, a failed listing) and checks that it is deleted in each, except where §4.2 keeps it.
- **Two gates.** The four main bugs (Tasks 2–8) are installed first, at Task 9, since a call that doesn't stop or a goodbye misheard shows only over days of real meetings. The smaller bugs are built while the author uses that build.
- **Looking before installing:** the branch's debug build runs beside the installed Shepit with a test folder (`DICTATION_HOME`), as earlier branches did. `Shepit panel-test` shows the panel. Claude sends the author pictures of the red line and the red box as soon as Tasks 7 and 8 have them. Only the gates install, after the author's yes.
- **Heavy work** (the engine tests, the measurement of Task 5) waits while a call holds the microphone: `Shepit call-watch` says.
- **Synthetic audio** is made with `say` and the system sounds into the scratch folder, never from a call, and isn't committed.
- **Strings:** each task that adds a text on screen adds its Ukrainian (`make strings`, `scripts/strings.py todo` and `fill`), so `make test` is green after each.

**What the plan review found** (2026-12-18; the critic, 17 points, and the improver, 10), and was taken into the tasks:
- **Three old tests pin "the second call is ignored"** (the critic): named in Task 3 with their new values.
- **A start on its way** (the critic): with macOS's prompt up, a start can take tens of seconds. No call takes another's place then, and an abandoned start is forgotten, so it isn't counted for a later call.
- **`.kept` isn't needed** (from the critic's point on a restored call): the stop countdown begins only when a confirmed call ends, so Keep recording just opens the end again, and the next call's end asks, also the one of a huddle that came back.
- **A name looked for in one call can't land on another** (the critic): the lookup is dropped when the call's app changes.
- **Databases before the kept audio** (the critic): Task 8 changes a note's ⚠ line inside `change`, so the undo of a failed `COMMIT` comes first, at Task 6. Each level of a transaction undoes its own steps.
- **The kept audio belongs to one meeting** (both): the note's path and the start are kept with it and checked, since a meeting's number can be used again. Lines are placed only in seconds that still have as many lines.
- **The ⚠ line is taken out of the entries before the page is built** (the critic): skipped only among the rows, it would leave a paragraph past their end, a crash.
- **Flat files** (the improver): `FailedAudio.cleanup` and Clear history… then need only one more extension.
- **The second try places a line only by overlap** (the improver): put one after another, the nearest turn can be the neighbour line's.
- **Existing code reused** (the improver): `Voices.speech` and a mapped read of the lines for the second try, `edit` and `change` for Detect again, `recogniseAgain` split so that no second alert shows, `DictionaryRules.normalize` for the words.
- **A random run of two or three holders** (the improver) checks what must always hold in `CallOffer`.
- **The tests' preferences first** (the improver), so the rest of the branch leaves no more files; AppKit's warning after the first gate, an hour at most.
- **The first gate after the main bugs** (the improver); the small note bugs apart from the databases (the improver).
- **The window is refreshed as it comes back** (the critic), from the Dock or after ⌘H, in place of being kept current while nobody looks.
- **Counts in the log** (the critic): how many invented lines a meeting left out, never their text.

Left as they are:
- "Okay" and "Super" as inventions (the critic): on the test sounds Whisper never wrote them, and people say them all the time; §4.3 of the spec says so now.
- A ⚠ line deleted by hand leaves the red mark in the list until the audio goes, with no box (the critic): the author's own edit, a day at most.
- Copy keeps the ⚠ line, as it keeps the others (the critic asked for a decision).

## Global constraints

- **Call audio** leaves the private session folder only for a meeting whose people weren't told apart (§4.2): the call's side, owner-only, deleted on time. No text of a call in `lines.json`, a log or a message.
- **No network, no new permission, no schema change.** `examples/settings.json` and the author's `settings.json` stay as they are: no key is added.
- **Never reset or grant a permission** from code or a test; the microphone checks are run by the author.
- **Next item 4's ground** stays untouched: the prompt, the decoding, how phrases are cut.

## Review focus

1. `CallOffer` with two calls, releases shorter than 3 s, and a transcript that starts or ends in between.
2. Where the kept audio goes, and that it goes away.
3. A failed change that leaves notes and the store in step.
4. An entry that a person said and `Inventions` leaves out.

## File structure

| File | What |
|---|---|
| `ShepitTests/TestDefaults.swift` (new), the model tests | Task 1 |
| `ShepitCore/CallOffer.swift` | Tasks 2, 3, 4, 7 |
| `AppHost+Calls`, `AppHost+Meetings`, `Permissions`, `HomeModel`, `MenuModel` | Tasks 3, 4 |
| `ShepitCore/Inventions.swift` (new), `PhraseCutter`, `MeetingQueue`, `MeetingSession` | Task 5 |
| `ShepitCore/SQLiteFile.swift`, `MeetingStore`, `DictationStore` | Task 6 |
| `ShepitCore/SpeakerDetection.swift` (new), `MeetingSession`, `MeetingNote`, `MeetingPage`, `CallPanel` | Task 7 |
| `ShepitCore/KeptCall.swift` (new), `FailedAudio`, `MeetingStore+Speakers.swift` (new), `MeetingsModel`, `MeetingsView` | Task 8 |
| `MeetingNote`, `MeetingsModel` | Task 10 |
| `MeetingStore+People`, `NameImport`, `MeetingsModel`, `PeopleView`, `MainView` | Task 11 |
| `Dictionary`, `DictionaryPage`, `DictionarySection`, `DictationsModel`, `AppIcons`, `AppHost` | Task 12 |
| `MainWindow`, `WindowNavigation` | Task 13 |

## Tasks

### Task 1: The tests' preferences (§10)

- **The change:** `testDefaults()` in `ShepitTests`: a suite in a temporary folder (`UserDefaults(suiteName:)` with a path, tried on 2026-12-18), for every model test. `SettingsModelTests`' and `WindowNavigationTests`' own clean-up goes.
- `make test`, and no new file in `~/Library/Preferences` after it. Commit `Tests leave no preferences behind`.

### Task 2: A transcript ends with its call (§4.1) (risky)

- **Tests first** (`CallOfferTests`):
  - started by hand at 0, Teams takes the microphone at 20 and lets it go at 600: `.ended` at 603, `.stop` at 613. The same for a browser and Slack once seen; never seen, no stop;
  - Keep recording at a drop: the call is taken again and confirmed, its next end shows `.ended` again; with no call after it, nothing, also when a holder that never counts lets the microphone go;
  - Keep recording pressed while the retake is still in its 3 s: the next end asks again;
  - an app set to Off: no panel, no look, no `current` with no transcript; started by hand during it, or before it: `.ended` at its end; the transcript done and the call still on: `current` is nil again and nothing is looked for;
  - an app turned Off while its offer is up: the panel goes, and the offer counts as hidden;
  - an unseen Chrome and a look whose answer takes 2 s, `callAutoStopSeconds` 30: `.stop` 30 s after the countdown began.
  - Rewritten, as they pin the old design: `aTranscriptWithoutACallIsNeverStopped` (now: with no call at all), `keepRecordingKeepsItForTheRestOfTheSession` (now: until the next call's end), `anAppSetToOffIsNotWatchedAndAHandStartedTranscriptStaysOrdinary`.
- **The change:**
  - `offer(_:_:)`: any session becomes `ours` once a call is confirmed, and a counting end goes back to `.open`. `Session.awaitsCall` goes.
  - The countdown begins only when a confirmed call ends. Keep recording sets the end back to `.open`; `End.kept` goes.
  - `follows(_ source:, _ settings:)`: an app set to Off is followed only while a session runs. `.took` stores every holder and begins only a followed one. `advance` drops a call no longer followed (`.record(.hidden)` for one offered), and begins the next followed holder when there is no call.
  - `notCalls: Set<Int32>`: holders whose look said no, cleared on release. Only a holder not in it makes the stop countdown wait.
- `make test`. Commit `Calls: a transcript started by hand ends with its call, also one that starts later`.

### Task 3: A newer call takes the place of one with no transcript (§4.1) (risky)

- **Tests first:**
  - a huddle seen and dismissed, Teams at 100: `.offer` for Teams at 103, `current` Slack until then and Teams after; Teams ends: `current` is the huddle with its name and picked language, no panel; the huddle's end: nil;
  - the huddle's offer still up when Teams comes: it stays until 103, then `.record(.hidden, .slack)` and Teams' offer;
  - Teams set to Auto: the countdown and the start are Teams';
  - Chrome on a page with no Meet during a huddle: the huddle stays `current` through every look; a Meet tab seen at the next look takes the place;
  - Teams joins while an unseen Chrome is being looked at: Teams takes the place at its 3 s, the late answer changes nothing;
  - a transcript of the huddle runs: Teams changes nothing; the huddle's end begins the countdown, Teams counted cancels it (as today);
  - Start pressed on the huddle while Teams is in its 3 s: the transcript is the huddle's, and Teams never takes its place;
  - Teams joined while a start is on its way (`.start` sent, no `.sessionStarted` yet): the huddle stays;
  - Teams' transcript, the huddle open before it: Teams' end stops the transcript although the huddle goes on; with Keep recording, the huddle's end asks;
  - a short release of either call (under 3 s) keeps its place; a longer one doesn't;
  - Teams lets the microphone go within its 3 s: nothing changes.
  - **What always holds** (a seeded random run of a few hundred events over three holders, with and without a transcript): no `.start` while a session runs or a start is on its way; no `.stop` while a confirmed call holds the microphone; `current` is nil or a confirmed call; ticks end once nothing can change.
  - Rewritten: `aSecondAppIsIgnoredUntilTheFirstCallEnds` (Zoom at 10 gets its offer at 13); the second half of `aCheckedHolderNotSeenDoesNotHoldUpAnAppsCall` (Teams at 5 takes the place of a seen Meet or Slack at 8); `theNextCallIsAnAppBeforeACheckedHolder` (Zoom, at 11, is offered at 14, before Teams lets go).
- **The change:**
  - `newer: Call?`, the other app's call on its way: its 3 s, its looks, and its short releases are the same steps as `call`'s, so `advance`'s pending and checking cases, and `.took`'s and `.released`'s, work on either `Call`. A candidate is a followed holder of another kind that isn't in `earlier`, an app before a checked holder, then the one looked at longest ago; an app takes over from a checked one that still waits. Only while `call` is confirmed, no session runs and no start is on its way; `.sessionStarted` clears `newer`.
  - `earlier: [Call]`, the calls that gave their place, the latest last, kept as answered (`.quiet`), with `releasedAt` for a short release; a retake clears it, and one past 3 s is dropped when the list is next read.
  - When `call` ends: an app holder not yet answered (`newer` goes on with its progress), then the latest of `earlier`, then a checked holder. While a session runs, unanswered holders of both kinds go before `earlier`, as today.
  - `.found` goes to the call of that kind that waits for it. `needsTick` while `newer` is there.
  - **The name lookup** (`AppHost.callEvent`): cancelled when `current`'s app is no longer the one it was started for.
  - **Start by hand** (`AppHost.startMeeting()`): with `callOffer.current`, its looks and `LaterScan` pass that app to the existing `scan(only:)`, the transcript's app is that one even when no window gives a name, and `MuteWatch` gets it. With none, every app as today.
- `make test`. Commit `Calls: a call joined while another is open gets its own offer`.

### Task 4: The microphone's prompt, and a start that can't happen (§4.4, §7)

- **Tests first:**
  - `CallOfferTests`: `.startRefused` after the offer's Start brings the offer back with its full time, and so does one after an automatic start, as an offer; after Home's Start for a dismissed call nothing comes back; with the call gone nothing comes back, and the next transcript isn't counted as that start;
  - `HomeModelTests`, `MenuModelTests`: never asked: "Shepit hasn't asked for the microphone yet" with Allow…; refused and allowed: as today.
- **The change:**
  - `CallOffer.starting` is set by every `.start`, with the outcome to count if there is one, and cleared by `.sessionStarted` and `.startRefused`.
  - `AppSnapshot.microphoneNotAsked` beside `microphoneDenied`; `Permissions.microphoneNotAsked`, `Permissions.askMicrophone() async`.
  - `run(.start)`: a start by hand under way → its dialog, if open, comes to the front; a transcript still active → "Transcript is finishing"; a model missing → as today; each then sends `.startRefused`. Never asked → a notice ("Allow the microphone", "The transcript starts once it is allowed"), the prompt, then `callEvent(.startCurrent)` if the call is still of that app, with its name and language as they are then; otherwise `.startRefused`. Refused in the prompt → that start fails as any other, with the alert that says where to allow it.
  - `startMeeting(title:…)` sends `.startRefused` when a panel's start throws.
  - `startMeeting()` by hand and the meeting hotkey ask first, with `startingByHand` set, before the name dialog; refused → the alert, no dialog.
  - README: one-time setup step 2, Home's row, the "no microphone access" row.
- `make test`. Commit `Microphone: a meeting asks for it; a start that fails gives the offer back`.

### Task 5: Words nobody said (§4.3)

- **Tests first:**
  - `InventionsTests`: «Увага на екран!», "увага на екран" → out; «Увага на екран, зараз покажу» → stays; "pull request, code review, GitHub" with those terms in that order → out, also after the replace rules; one term alone, or terms in another order → stays; «Дякую!» and "Thank you." under the threshold → out, over it → stays; «Дякую, до завтра», "Okay", "Super" → stay at any;
  - `PhraseCutterTests`: a phrase's `voice` is the mean of its frames from its first spoken one to the one its end falls in; a phrase cut at 25 s has the mean of its part;
  - `MeetingSessionTests`: an invented phrase leaves no entry, counts no words and names no language.
- **The change:**
  - `Phrase.voice`, from the frames `PhraseCutter` keeps already, and `MeetingChunk.voice`. `Inventions.isInvented(_ text:, voice:, terms:)`, compared through `DictionaryRules.normalize`. `MeetingSession.recognized` drops such segments before the languages and the entries, and logs their count at Stop. `MeetingConfig.terms`: the dictionary's terms while `meetingDictionary` is on.
  - **The threshold is measured on this code**, not taken from §12, whose mean had a frame more: the same synthetic sounds and spoken thanks through `SileroVAD` and `PhraseCutter`. It goes where no spoken one is lost, with room to spare; if the two can't be parted so, the lone thank-you stays in the note and §4.3 says why.
- `make test`. Commit `Meetings: «Увага на екран», the dictionary read back and an invented thank-you aren't written`.

### Task 6: The databases: no lock to open, and an undo that covers a failed commit (§4.5, §8) (risky)

- **Tests first:**
  - `SQLiteFileTests`: an open and a read while another connection holds the write lock give no error and don't wait; a read of a file deleted just before it doesn't create it; a version 1 file still upgrades; a new file of each store still has its version row;
  - `MeetingStoreTests`: a `COMMIT` that can't run (a reader on another connection, the wait set short) puts back the notes of `change`, the lines of `delete`, the title and the place of `rename`, and the note of `remove(trash:)`; a `change` that fails inside a transaction that goes on undoes only its own notes, once; `add` with a path already listed gives nil, and any other refusal throws.
- **The change:**
  - `SQLiteFile`: `sqlite3_open_v2`, creating only for `run`; `schema_version` and its first row are made in `open` for every file, the row only after a `SELECT` finds none, and leave the stores' schemas; the busy wait is a property the tests set.
  - `MeetingStore.transaction` keeps the undo steps: each level runs and drops the steps added since it began when it fails, its `COMMIT` included; the outermost forgets them once it is done. `change` (with `NotesNotPutBack`), `delete`, `rename` and `remove(trash:)` (the note's place in the Trash) add theirs; `change`'s own loop goes.
  - `INSERT … ON CONFLICT (path) DO NOTHING`, and on the key for people.
- `make test`. Commit `Databases: an undo that covers a failed commit, no lock to open, a read never creates a file`.

### Task 7: People who weren't told apart: a second try, and in red (§4.2) (risky)

- **Tests first:**
  - `SpeakerDetectionTests`: the whole audio gives turns → one try; nothing or an error → the second hears only the lines, one after another, and its turns land on the right lines; a line with no turn of its own there stays unplaced, although its neighbour's is next to it; both empty → `.tooShort`; the last one throws → `.failed`; no detector → `.noModel`;
  - `MeetingSessionTests`: each reason writes its one ⚠ line at the note's end, after the last entry, and gives `record.speakers` nil; a broken `call.wav` → `.noAudio`; no call lines → no ⚠ line; people found → none;
  - `MeetingNoteTests`: each line reads back to its reason; a note without one gives nil;
  - `MeetingPageTests`: the page has the reason while a line is still under the call's label; its ⚠ line is in neither the rows nor the paragraphs, also as the note's last entry with Join lines; every line given to someone → no reason;
  - `CallOfferTests`: `.ready` with a problem stays past 8 s with no ticks, and goes with Close, Name people, or for good with a new call's offer; without one as today;
  - engines (`MeetingModelsTests`): silence gives no turns instead of an error.
- **The change:**
  - `Diarizer.run` returns no turns for FluidAudio's `noSpeechDetected`, matched as an error.
  - `SpeakerDetection.run(audio: URL, lines:, detect:)`: the whole file, then `Voices.speech` with no limit and a read of those parts only; each line's label and sample, or why nobody. `MeetingSession.stop` calls it in place of its own block; the microphone's detection stays as it is.
  - `MeetingNote.Undetected` (`tooShort`, `noModel`, `noAudio`, `failed`): its English line, `init?(line:)`, and its text for the window (looked up).
  - `CallOffer.Event.sessionFinished(entries:detail:problem:)`, `Panel.ready(detail:problem:)`, `Panel.Text.problem`: red in `CallPanelView`, under the title. `ready` has no end with a problem, and `needsTick` doesn't count it. `panel-test` gets that state. When the panel isn't the call's, the overlay says it with the warning symbol.
  - `MeetingPage.page` takes the line out of the entries first and gives `Page.undetected`; the red box in `FinishedMeeting` with its title and why (its buttons are Task 8's).
  - A failure's kind goes to the log (`loggable`).
- `make test`, pictures to the author. Commit `Meetings: speaker detection tries twice, and says in red when nobody was told apart`.

### Task 8: The call's audio kept for a day, and Detect again (§4.2) (risky)

- **Tests first:**
  - `KeptCallTests`: the audio and its lines kept as 0600, over an older meeting's of the same number; hours 0 keeps nothing; found until its time, not after; not found for another path or start, or with a missing or broken `.json`; delete;
  - `FailedAudioTests`: the cleanup takes kept calls past their time and leaves newer ones;
  - `MeetingSessionTests`: after `onFinished` nothing is left in the session's folder, kept or not; interrupted: nothing kept;
  - `MeetingStoreTests`: placing people moves only lines still under the call's label, numbers after a `Person N` made by hand, keeps samples, is what Reset people goes back to, writes the note's headers and takes its ⚠ line out, and puts the note back when it or its `COMMIT` fails; a second whose number of lines changed places nobody;
  - `MeetingsModelTests`: Detect again with people found, with nobody, with no model, with the audio gone meanwhile, while a transcript runs; Delete audio; removing the meeting deletes its audio.
- **The change:**
  - `MeetingSession.undetected: (why, audio, lines)?`: the audio stays in the session's folder until `onFinished` returns, then the folder goes; `active-meeting` goes before it, as today.
  - `KeptCall`: `keep` (a move, then 0600), `find`, `delete`, `ids`. The `.json` has the note's path, the meeting's start, and each call line's place, times and how many lines its second had. `AppHost`'s `onFinished` keeps it once the meeting has its id; not listed → not kept.
  - `FailedAudio.cleanup` takes `.json` too; `AppHost` runs it every hour as well as at launch.
  - `MeetingStore.placeSpeakers(_:labels:samples:)` in one `change`, which gets a `note:` step for the ⚠ line.
  - `MeetingsModel.detectAgain` through `edit`; `deleteAudio`, `kept: [Int: Date]` (read with the list), `detecting: Int?`; the detector comes from `AppHost`, nil without the model. `recogniseAgain` is split, so that people found are recognised without its alert.
  - The box: until when, Delete audio, Detect again or Download… (`.openModels`), a spinner while it works. The list's red mark while the audio is kept.
  - `MeetingsModel.remove` deletes the kept audio. Clear history…'s text and Keep failed audio's hint name calls.
- `make test`, pictures to the author. Commit `Meetings: the audio of a meeting with nobody told apart is kept for a day, with Detect again`.

### Task 9: GATE 1 — the main bugs on the installed app

- The author is asked for the install. J1–J6 and J9–J12 on calls as they come, H8 with them; J7 and J8 on the debug build's test folder, Claude first. Remarks are fixed here.
- Tasks 10–13 go on while the author uses this build; a remark from a call goes before them.

### Task 10: Notes of other tools, and what an empty transcript leaves (§4.5)

- **Tests first:**
  - `MeetingNoteTests`: front matter after a BOM; a title as `>-`, `|`, a folded plain and a folded quoted value; `\n`, `\t`, `\x41`, `\u0404`, `\\`, `\"`; `settingTitle` and `settingLanguage` replace a title of several lines and leave the rest byte for byte;
  - `NoteWriter`: the folders it made go with an empty note; one it found, or with another file in it, stays;
  - an entry's text with a line break (a hand-edited replace value) is one line in the note (§11);
  - `MeetingsModelTests`: Locate note… with the same file through a link names the meeting that has it.
- **The change:** one reader of front matter fields (key, lines, value) for `parse` and `setting`; `NoteWriter.made`, the folders `create` made, taken by `removeEmptyNote` and a failed `start` with `rmdir`, deepest first; `MeetingsModel.locate` compares files by `fileResourceIdentifier`.
- `make test`. Commit `Notes: titles other tools write, no empty folders, Locate note… compares files`.

### Task 11: People and Import names (§5, §6)

- **Tests first:**
  - `MeetingVoicesTests`: `merge` and `rename` of You throw and change nothing;
  - `MeetingStoreTests`: clearing the name of "Olena" from the note's label makes "Person 3" when 1 and 2 are taken, in the lines, their first labels, the declined pairs and the note; clearing a `Person N`, or you, is as today;
  - `MeetingsModelTests`: a failed change's message has no path;
  - `NameImportTests`: lines 2 hours ahead of a meeting give the same shift as without; a meeting whose first line comes after 20 quiet minutes isn't moved; a meeting and a file both under a minute → `TooShort`; a short meeting with a long file → as today.
- **The change:** `MeetingStore.YouStays`; `setName` with no name; `MeetingsModel.failed` takes `NoteNotChanged.reason`; `NameImport.align` gets the meeting's duration and moves lines by whole quarters of an hour only when they fall outside it; `.help(name)` on People's rows; one line for the sidebar's names, and its column as wide as they need.
- `make test`. Commit `People and Import names: You stays, a cleared label, another time zone, files too short to check`.

### Task 12: Dictations and Dictionary (§8)

- **Tests first:**
  - `DictionaryTests`: "Коміт готовий. Коміт тут" with `коміт → commit` gives "Commit готовий. Commit тут"; in the middle of a sentence, or heard in small letters, "commit"; "GitHub" and "iPhone" as written; `fired` has the rule's word as it is; «Foo» and «foo»: editing one leaves one; changing one to another phrase leaves the other; a term and a drop phrase twice in the file count once;
  - `DictionaryPageTests`: an edit of either field clears the row's error;
  - `DictationsModelTests`: an app's missing icon is asked for again after `reload`;
  - `DictionaryStoreTests`: a rule added by hand a moment ago refuses the row under the row.
- **The change:** `applyReplacements` (a capital at the text's start or after `.`, `!`, `?`, `…`); `setRule`; `validateDictionary`; `RuleEdit`'s fields; `DictionarySection.save` reads the file first (`SettingsModel.readDictionary()`); `.help` with the whole text on chips and rules; `AppIcons.forgetMissing()` from `DictationsModel.reload`; `AppHost.clearHistory` deletes `history.log`; README's lines on it.
- `make test`. Commit `Dictionary and Dictations: capitals, twin rules, hints, icons, the old history file`.

### Task 13: The window, and AppKit's warning (§8, §9, §11)

- **Tests first:** `WindowNavigationTests`: a person gone after an edit in Meetings makes `canGoBack` and its hint change without a change of place (observed with `withObservationTracking`).
- **The change:**
  - `MainWindow.windowDidBecomeKey` refreshes the lookups and Home too, so the window is current as it comes back from the Dock or after ⌘H; `windowWillClose` clears the search.
  - `WindowNavigation.describe` reads what each section's changes set (`meetings.reads` and `meetings.meetings`, `people.people`), so the arrows are drawn again.
  - **AppKit's warning, an hour at most of looking:** Dictations with 5,000 entries in the debug build with a test folder, scrolled by a script, stopped in `lldb` where the warning is logged. From Shepit's code: fixed here. From SwiftUI's `List`: its stack goes into `docs/future-ideas.md`.
- `make test`. Commit `Window: current as it comes back, the arrows follow changes`.

### Task 14: GATE 2 — the whole branch on the installed app (§10)

- First, what needs no install, on the debug build with a test folder: the cleared label, the narrow window in English and Ukrainian (J14). Claude looks first and sends pictures.
- Then the author is asked for the install, and runs J13–J16 and what Gate 1 left. Remarks are fixed here.

### Task 15: Docs and version

- README, `docs/architecture.md` (Call offer, Meeting transcripts, Voices, Owner-only and what is kept), `docs/future-ideas.md` (Next item 3 to "Done lately", each bug's place marked done or why not, "Known bugs: left open"), the checklist's results.
- Version 0.14.0: `Info.plist`, `docs/releases/0.14.0.md`, `CHANGELOG.md`.
- Then the end-of-branch reviews (`docs/process.md` §5), and the question "open the PR?".

## Open questions

- Task 5: whether a threshold parts the invented thank-yous from the spoken ones on this code's mean.
- Task 13: where AppKit's warning comes from.
- Task 9: whether a huddle and a Teams call at once can be had; if not, J3, J4 and H8 go to "Need to test later".

## Progress

- 2026-12-18: the spec approved by the author; this plan and J1–J16 written.
- 2026-12-18: the plan reviewed by the critic and the improver ("What the plan review found"): two gates, the databases before the kept audio, 15 tasks.
- 2026-12-19: the plan approved by the author («Починай»).
- 2026-12-19: Task 1 done: every model test takes `testDefaults()`, a suite in the temporary folder; `make test` leaves no new file in `~/Library/Preferences` (reviewed with Task 2).
- 2026-12-19: Task 2 done: a call confirmed while a transcript records is its call, whoever started it; only a confirmed call's end begins the stop countdown, so `End.kept` and `Session.awaitsCall` are gone; an app set to Off is followed only while a transcript runs.
- 2026-12-19: Task 3 done: `newer` (another app's call on its way) and `earlier` (the calls that gave their place); one `wait` for both the call's and the newer one's 3 s and looks; `nextHolder` says who comes after a call. A random run of 40 × 400 events checks what always holds. Start by hand during a call Shepit follows walks only that app's windows, and the name lookup stops when the call's app changes.
- 2026-12-19: the review of Tasks 1 and 2 found no bug in a real sequence. Taken with Task 4: an app turned Off while its look is out counts no offer; the Off test has the call after the start too. The stop countdown waits for a new holder's first look, as before, so it ends 30 s after that look's answer, not after it began (the plan's wording).
- 2026-12-19: Task 4 done: `.startRefused` gives an offer's start back and forgets a start whose call is over; `starting` is set by Home's Start too. A panel's start waits for macOS's prompt and goes on through `.startCurrent`; a start by hand asks before its dialog. `microphoneNotAsked` in Home and the menu. README's setup and troubleshooting.
- 2026-12-19: Task 5 done, smaller than planned: `Inventions` leaves out «Увага на екран» on its own and a run of two or more dictionary terms. The lone thank-you stays, as the plan allowed: on a wider measurement neither the voice detector's mean nor a second hearing in English told an invented one from a spoken one (spec §12), so `Phrase.voice` isn't there either.
- 2026-12-19: Task 6 done: `SQLiteFile` opens without the write lock and creates only on a write; `schema_version` is made in `open` for every file; `MeetingStore.transaction` keeps the undo steps, and each level puts back its own, a failed `COMMIT` included; `ON CONFLICT (path)`.
- 2026-12-19: the review of Tasks 3 and 4 found no bug in a real sequence. Taken with Task 7: macOS's prompt is asked for once, and not again when it gave no answer; a restored call with no name is asked for it; a start belongs to the app it was pressed for; a second process of an answered call's app is the same call; tests for an app turned Off with two calls open and for Slack's gap; the random run sends refusals, Home's Start and names too. Left: a call that joins while the name dialog of another is open takes its place, and the transcript then ends with that one.
- 2026-12-19: Task 7 done: `SpeakerDetection.run`, the whole audio and then the lines alone, placed only by overlap; `MeetingNote.Undetected` as the note's last line, which the page takes out of the entries and shows as the red box; `.ready` with a problem stays, in red, with no ticks. The start's notice now names the page that has the model (Engines and models).
- 2026-12-19: the review of Tasks 5 and 6 found nothing severe. Taken with Task 8: a note that can't be moved back isn't also written at its old place; only the terms the prompt has room for count as read back; a phrase of invented words leans to no language; tests for an outer failure after an inner change, for a note that can't go back, and for one invented segment of two.
- 2026-12-19: Task 8 done: `KeptCall` (`failed/meeting-<id>.wav` and `.json`), checked by the meeting's start and not by the note's path, which a rename changes; `MeetingStore.placeSpeakers`; Detect again, Delete audio and Download the model… in the red box; the red mark in the list; the failed audio's cleanup every hour. Pictures of the panel's red line and of the box in its three states sent to the author.
- 2026-12-19: Task 10 done before Gate 1, while the install waits for the author: one reader of the front matter for `parse` and `setting`, with a BOM, values on several lines and YAML's escapes; `NoteWriter.remove` takes the folders it made; Locate note… compares files (`MeetingsModel.use`). An entry's line break was already a space (`entryTextIsOneLine`).
- 2026-12-19: Task 11 done: `YouStays`; a cleared name that is the row's own label makes it the next free "Person N" (the window's check for "nothing changed" hid this case too); a failed change names the note once; `NameImport.inside` for another time zone, whole hours first; `TooShort`. Hover and one-line names in People and the sidebar, to be looked at in the narrow window at Gate 2.
- 2026-12-19: Task 12 done: a small-letter replacement keeps the sentence's capital; twin rules are one; a term or drop phrase counts once; a rule row's error goes with the next edit, and Save reads the file first; hints on chips and rules; a missing icon is looked for again with the section; Clear history… deletes `history.log`.
- 2026-12-19: the review of Tasks 7 and 8 found no bug that leaks audio or harms a note. Taken with Task 13: the host deletes the session's audio right after keeping it, whatever came of that; a quit during the microphone's detection ends there; the audio and its `.json` are kept both or neither; Detect again checks that the call is still kept after the detection; nobody to place says so and deletes the audio, and so does giving every line by hand; the hourly cleanup refreshes the window; one `recognise` for Detect again and Recognise voices again.
- 2026-12-19: Task 13 done: the window is refreshed as it becomes key, and closing it clears the search; the arrows follow what the sections read after each change. AppKit's warning isn't Shepit's: reproduced in a test window (5,000 entries), all 11 were AppKit's own row heights asking for the table's size while they are being cached (`_cacheRowSpansInRange` → `_updateTableViewSize` → `_cacheRowSpansInRange`), inside the update of SwiftUI's `List` (`OutlineListCoordinator.diffRows`), with no Shepit frame; it comes with every change of the list's rows. It stays (spec §11).
- 2026-12-19: the narrow window, looked at in a test window: the cause of "Meet-ings" was the sidebar's width. `.navigationSplitViewColumnWidth(190)` stood under `.toolbar(removing:)` and was lost, so the column was 148 pt wide; as the outermost modifier it holds (198 pt). The narrowest window is 810 pt instead of 760, so the pages keep the room they had. Names in People are cut on one line; Ukrainian and the hover are for J14.
- 2026-12-19: Task 15's docs written before the gates, so that the end-of-branch reviews read them: README, `docs/architecture.md`, `docs/future-ideas.md` (each bug's place, "Known bugs: left open"), version 0.14.0 with its notes. The checklist's results come with the gate. `make test` passes.
- 2026-12-19: the review of Tasks 10 to 13 found nothing high. Taken: a page whose lines can't be read no longer deletes the kept audio as if every line had been given; comments and empty lines after a field of the front matter stay where they are and out of its value; Clear history…'s question names older versions' dictations too; tests for the declined names under a new label, the kept call written both or neither, and the cleanup's answer. Left: `NameImport.inside` takes the earliest whole-hour shift that fits, not the smallest, as a meeting's lines mostly begin at its start (only the sheet's "the file starts …" can be off); a sentence's capital at the start of a live draft's tail, as Whisper writes it; an app's icon put on this Mac while Dictations is open, to be looked at in the gate.
- 2026-12-20: the end-of-branch reviews found nothing that loses a transcript, stops one during its call or harms a note. The author picked all eight fixes Claude advised: a kept call for 24 hours at most; a new transcript waits until the last one is listed and named (`meetingListing`), which a start in that fraction of a second bypassed; the kept call goes only to the meeting with its start; the box, the README and the notes say it is all the Mac played; the folder is out of Time Machine; a shorter time holds at once, and a clock set back doesn't lengthen it; `call.wav` is 0600 from its first byte; two lines of the docs. Left, as advised: a transcript started during Detect again (slower, not wrong); the window's refresh on every return, Locate note…'s look at every file, a rename during another change; audio kept without the speaker model (spec §13); `call.wav` after a quit in the last milliseconds (deleted at the next launch); Detect again by today's Remember voices; odd hand-made notes and files; the microphone's first prompt from an automatic start.
- 2026-12-20: 0.14.0 installed (f940a00, the author's yes), one install for both gates: J1–J16 and H8 are with the author.
- 2026-12-20: the author's checks on the installed 0.14.0: J1, J3, J13, J15 and J16 pass. J14 fails: a window made narrow shows its middle. The content needs more (976 pt with a meeting open) than the window allowed, and the minimum set by hand was reset to 0 by the hosting controller; now the window takes its minimum from its content. Two remarks more, done here: the panel's countdown stood on while the pointer, having left the card, stayed within 20 points of it, and went on up to 2 s late (`PointerHold`, `onPointer`); Home's dictations get their apps' icons.
- 2026-12-20: the author's `/thermo-nuclear-code-quality-review`, all six points taken: `CallOffer` has one list of the apps that hold the microphone instead of five pieces of state (642 lines to 556; 2,000 random runs); the session keeps the call's audio itself, by the meeting's start; one answer to whether a transcript can start (`meetingControl`); `FrontMatter` in a file of its own; only a change deletes the kept audio; a rule is saved in one try, an app's missing icon isn't remembered, `CallOfferTests` is three files. What differs on screen: when the call ends and another is on already, the transcript goes on with it at once, with no "Call ended" in between. J1 to J6, J10, J12 and H8 are to be looked at on this build.
- 2026-12-20: the old and the new call logic run beside each other on 9,000 random worlds. They differ for over 12 s in 23 of 3,000 with one call at a time and 42 of 3,000 with two; the ones looked at are the new one's favour: it knows when a second app really took the microphone, so a transcript started by hand ends with a short call the old one missed. Found in both and fixed: a transcript whose call ended went on with an open huddle of an app set to Off.
- 2026-12-20: the review of the simplifications found five small things in rare orders of events, all taken: a Meet or Slack call joined long after its app took the microphone is the newer call; an automatic start that is due isn't lost to a call that counts in the same second; a call of an app set to Off goes as soon as the transcript it was followed for has finished; no ticks for an older call that waits for the newer one's end; a saved rule clears the window's old error. Left: after Keep recording, a transcript whose call ended still goes with an open huddle of an app set to Off, as the author asked it to go on.
- 2026-12-20: 0.14.0 installed again (06c6241), the build to check: J14, J17, J18, then J1 to J6, J9, J10, J12 and H8 on calls.
- 2026-12-22: the author's checks on 06c6241: J1, J3, J4, J9 and H8 pass. J2 fails twice over, both found in macOS's log:
  - **The call was never seen.** Chrome held the microphone for 12 s (11:51:39.8 to 11:51:51.7). The look at about 4 s saw no Meet tab (Chrome was still busy joining), and the next was due 10 s later, after the end. So the transcript had no call to end with.
  - **Meet got no microphone.** The transcript was started before joining, so the call tap was idle: with `kAudioAggregateDeviceTapAutoStartKey` its start waits for the first sound. When Chrome then opened the Bluetooth headset's microphone (music mode to call mode), macOS's audio server tried to start the waiting tap at the same moment, and every audio start waited 14 s and failed (`StartIOThread … 0x3C`) until the transcript was stopped. The same freeze was seen once with Slack on 2026-12-14 (Slack plan). A transcript started during a call isn't touched by it: sound is already playing.
- 2026-12-22: the first cause of J2 fixed: a look that sees no call is followed by three more 3 s apart, then by one every 10 s as before (`CallOffer.lookRetry(after:)`). The tests of `CallOffer` pass (97); the full `make test` waits, as the author is on calls. The second cause, the idle call tap, waits for a trial with the headset.
- 2026-12-22: the review of the quicker look found no bug; its four small points taken (a test for a holder that waits for another's look, three lines of docs and comments). `make test` passes (929).
- 2026-12-23: the second cause of J2 found for sure and fixed. With `kAudioAggregateDeviceTapAutoStartKey` the tap waits for the first sound; if another process opens a Bluetooth headset's microphone before any sound plays, macOS's audio server blocks. Reproduced with Shepit's own commands: `Shepit tap-test 60 a.wav` idle, then `Shepit capture-test 7 dir` in a second process, with the headset as the default microphone and nothing playing: 4 rounds of 4 froze (`StartIOThread … 0x3C` every 14 s; one microphone start took about 70 s). Without the key 3 of 3 rounds were clean. Chrome joining a Meet froze nothing in 4 joins with the key: it played a sound first, which woke the tap; that order isn't guaranteed: on 2026-12-22 macOS's log shows no sound from Chrome before the microphone.
  - The tap now runs from Start, on silence too (about 94 blocks a second), and hears a tone at its right pitch and time, also after the headset changed to call mode. The silence filled by the clock stays for restarts.
- 2026-12-23: the review of the tap fix found nothing in the code; `make test` passes (929). 0.14.0 installed again (452fabc, the author's yes), the build to check: J2 and J14 first, then J5 to J7, J10, J12, J17 and J18.
- 2026-12-24: the author's check on 452fabc: J2 passes, with the headset.
- 2026-12-24: J5 passes (452fabc). The author found Shepit "hung" after Start meeting transcript in the 🎙 menu while dictating. A sample of the process showed the name dialog waiting for its answer behind the window in front. Two causes, both older than this branch:
  - **The dialog could go unseen.** `NSApp.activate()` is only a request since macOS 14, and the dialog stood at the normal window level, under the app in front.
  - **All of Shepit waited with it.** `runModal()` ran inside a task, which holds the main actor: in a trial app no other task ran while the dialog was open (0 steps in 1.2 s), and all of them did with the dialog run outside the task (11 steps).
  - Fixed in one place, `Dialogs.swift`, for the name dialog, Add word, errors and the question before Quit. Two tests, which fail with the old way. Checks J19 and J20 added.
- 2026-12-24: the review of the dialog fix found one real bug, fixed: timers stood still under a dialog (the recording clock, the longest dictation, a transcript's second). `TimerBox` now goes on under dialogs, and the dictation panel uses it too. Small points taken: Add word pressed twice at once opens one dialog; the dialog is raised again when another app comes to the front. `make test` passes (932). Not tried on a screen: over an app in full screen (J20), and whether the dialog takes the typing at once (J19).
- 2026-12-24: 0.14.0 installed again (2f517c6, the author's yes), the build to check: J19 and J20 first, then J6, J7, J10, J12, J14, J17 and J18.
- 2026-12-24: the installed Shepit (2f517c6) did not start, and not because of its code: macOS left it suspended before its first line, as it did Calculator opened the same way. The Mac had run for 52 days, and macOS's number for each launched app had passed 32 bits (`0x1-0b0c1fb7`; loginwindow: "Unable to get PID for context", status -600, for every app since at least 11:30). Woken with SIGCONT it runs, but macOS does not know it (no windows of its own). A restart of the Mac is needed before J19 and the other checks. After an install, look at the process state (`ps -o stat`, not `T`), not only that the process exists.
- 2026-12-24: after the Mac was restarted Shepit starts as it should, and the author's checks on 2f517c6 pass: J19 and J20.
- 2026-12-24: on 2f517c6 J6, J7, J14, J17 and J18 pass too. J12 fails: after Cancel on Teams' screen before joining, Teams held the microphone about 41 s more (macOS's log), and the transcript went on until 12 s after that. On 2026-11-13 (C10) Teams let it go at once.
  - Fixed: that screen closing begins the countdown (`.leftBeforeJoining`; spec §4.1). The review found that a lobby, or a call slow to open, could have been taken for Cancel; now a Teams window that can be a call's, or no Teams window in sight, ends nothing, and the countdown waits for a look under way.
  - Left from the review: a language picked on the panel isn't carried over (it could pass to the next meeting); after Keep recording only a call seen again asks at its end.
  - `make test` passes (942). Not tried on a real Teams screen: how its window behaves on Cancel and on joining is known only from its title (2026-11-12). J12 again, J21 and J22 (a lobby) check it.
- 2026-12-25: 0.14.0 installed again (69305b0, the author's yes), the build to check: J12, J21 and J10, then J22 when a meeting has a lobby.
- 2026-12-25: J12 on 69305b0, half of it. The screen's window is called "Meeting join" and is gone on Cancel (`invalidUIElement`), as the fix expects; "Call ended" came within 6 s, while Teams held the microphone for 34 s. But the phrase said before Cancel isn't in the note: the transcript had no line and was removed.
  - Why: most likely Teams' microphone was off. Seven minutes later Teams opened that screen with it off by itself, and its button reads right both ways ("Unmute mic", then "Mute mic" once turned on). What is said while muted is left out, as designed (spec §11).
  - A second try with the microphone on (00:58): "Call ended" within about 4 s of Cancel, and lines were written, as speaker detection ran at Stop. The phrase is there (the author), and the microphone was off the first time.
- 2026-12-25: J12, J21 and J10 pass on 69305b0. J8, J11 and J22 are put off ("Need to test later"). Every check of the branch is marked or put off. Two small things seen go to "Known bugs: left open": Shepit's open window comes along with the name dialog, and an empty transcript is removed without a reason.
- 2026-12-25: the author's second `/thermo-nuclear-code-quality-review`, on the whole branch with the pull request open. Four points; the author picked the first two, and the other two are in "Known bugs: left open".
  - **The microphone watch** decides in `MuteFollow` (ShepitCore), with tests; before, it was a timer's closure with six captured variables and none. One thing is new: a window title that can't be read no longer clears "this was the screen before joining", which would have lost a Cancel (found by reading, not seen on a call). The old and the new logic told the same on 20,000 random runs in which every title is read; with titles lost they differ in 633 of 20,000, never by a Cancel fewer.
  - **`MeetingSession.stop()`** has speaker detection in `detectCallSpeakers()` and `sampleYourVoice()`; nothing changes for the user.
  - The review of both found no bug. Its test gaps are closed: a control found after that screen starts anew, one that never reads, a call still opening, and a quit while speaker detection finds people. Left: with the join screen's title unreadable and the call's new window without a title yet, "Call ended" can come for a few seconds, until the next look sees the call; the old code had the same with a title it had read.
- 2026-12-25: 0.14.0 installed again (66c3aa2, the author's yes), the build to check: J12 once more.
- 2026-12-25: J12 passes on 66c3aa2 too. Nothing is left to check before the merge; J8, J11 and J22 stay put off.
