# Known bugs, fixed together: implementation plan

**Goal:** every bug of Next item 3 fixed, with a test where it can have one, or marked in `docs/future-ideas.md` with why not (spec §11). First the four that matter most to the author: a transcript started by hand stops with its call, a meeting whose people weren't told apart says so and can be detected again, «Увага на екран» isn't written, a meeting asks for the microphone.

**Architecture:**
- **`ShepitCore`:**
  - `CallOffer`: a transcript belongs to the first call confirmed while it records; Keep recording answers one end; a newer call takes the place of one with no transcript; a start that failed gives the offer back.
  - `SpeakerDetection` (new): the two tries of speaker detection and why they gave nobody, used at Stop and by Detect again.
  - `KeptCall` (new): the call's audio of one meeting in `failed/meeting-<id>/`, with the lines' places and times.
  - `Inventions` (new, small): what Whisper writes that nobody said.
  - `MeetingNote`, `MeetingStore`, `SQLiteFile`, `NameImport`, `Dictionary`, `RuleEdit`: the smaller bugs.
- **The app:** the microphone's prompt, the red box and the red line, hints, the window's refresh.

**Spec:** `docs/features/specs/2026-12-18-known-bugs-design.md` ("the spec"; cited as §N). Approved by the author on 2026-12-18.

**Branch:** `claude/known-bugs-fixed-9895f2`, from the local `known-bugs` (`main` at 36f0f9d, v0.13.0, plus docs commits).

## Execution notes

- **Task 1 and Task 2 are risky:** every call goes through `CallOffer`. Their reviewer reads every event and phase, and checks that with one call at a time the offers, names, countdowns and effects stay as they are: every existing `CallOfferTests` test passes as it is, except the three Task 1 names.
- **Task 5 and Task 6 are risky:** they touch the end of every meeting, and keep call audio. Their reviewer follows the audio file through every way out of a session (Stop, a failed start, an interrupt, a crash, a failed listing) and checks that it is deleted in each, except where §4.2 keeps it.
- **Task 7 is risky:** it changes how every database opens and how every note change is undone. Its reviewer reads every caller of `transaction`, `change` and `SQLiteFile.init`, and runs `EXPLAIN QUERY PLAN` on what Tasks 6–8 add.
- **Looking before installing:** the branch's debug build runs beside the installed Shepit with a test folder (`DICTATION_HOME`), as earlier branches did. `Shepit panel-test` shows the panel. Only the gate installs, after the author's yes.
- **Heavy work** (the engine tests, the measurement of Task 4) waits while a call holds the microphone: `Shepit call-watch` says.
- **Synthetic audio** is made with `say` and the system sounds into the scratch folder, never from a call, and isn't committed.
- **Strings:** each task that adds a text on screen adds its Ukrainian (`make strings`, `scripts/strings.py todo` and `fill`), so `make test` is green after each.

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
| `ShepitCore/CallOffer.swift` | Tasks 1, 2, 3, 5 |
| `ShepitCore/Inventions.swift` (new), `PhraseCutter`, `MeetingQueue` | Task 4 |
| `ShepitCore/SpeakerDetection.swift` (new), `MeetingSession`, `MeetingNote`, `MeetingPage` | Task 5 |
| `ShepitCore/KeptCall.swift` (new), `FailedAudio`, `MeetingStore+Speakers.swift` (new) | Task 6 |
| `ShepitCore/SQLiteFile.swift`, `MeetingStore`, `MeetingNote`, `DictationStore` | Task 7 |
| `MeetingStore+People`, `NameImport`, `MeetingsModel`, `PeopleView`, `MainView` | Task 8 |
| `Dictionary`, `DictionaryPage`, `DictionarySection`, `DictationsModel`, `AppIcons`, `AppHost` | Task 9 |
| `MainWindow`, `WindowNavigation`, `ShepitTests/TestDefaults.swift` (new) | Task 10 |

## Tasks

### Task 1: A transcript ends with its call (§4.1) (risky)

- **Tests first** (`CallOfferTests`):
  - started by hand at 0, Teams takes the microphone at 20 and lets it go at 600: `.ended` at 603, `.stop` at 613. The same for a browser and Slack once seen; never seen, no stop;
  - Keep recording at a drop: the call is taken again and confirmed, its next end shows `.ended` again; with no call after it, nothing;
  - Keep recording pressed while the retake is still in its 3 s: the next end asks again;
  - an app set to Off: no panel, no look, no `current` with no transcript; started by hand during it, or before it: `.ended` at its end; the transcript done and the call still on: `current` is nil again and nothing is looked for;
  - an app turned Off while its offer is up: the panel goes;
  - an unseen Chrome and a look whose answer takes 2 s, `callAutoStopSeconds` 30: `.stop` 30 s after the countdown began.
  - Rewritten, as they pin the old design: `aTranscriptWithoutACallIsNeverStopped` (now: with no call at all), `keepRecordingKeepsItForTheRestOfTheSession` (now: until the next call's end), `anAppSetToOffIsNotWatchedAndAHandStartedTranscriptStaysOrdinary`.
- **The change:**
  - `offer(_:_:)`: any session becomes `ours` once a call is confirmed, and an end that counts or is `.kept` goes back to `.open`. `Session.awaitsCall` goes.
  - `follows(_ source:, _ settings:)`: an app set to Off is followed only while a session runs. `.took` stores every holder and begins only a followed one; `advance` drops a call no longer followed, and begins the next followed holder when there is no call.
  - `notCalls: Set<Int32>`: holders whose look said no, cleared on release. Only a holder not in it makes the stop countdown wait.
- `make test`. Commit `Calls: a transcript started by hand ends with its call, also one that starts later`.

### Task 2: A newer call takes the place of one with no transcript (§4.1) (risky)

- **Tests first:**
  - a huddle seen and dismissed, Teams at 100: `.offer` for Teams at 103, `current` Slack until then and Teams after; Teams ends: `current` is the huddle with its name and picked language, no panel; the huddle's end: nil;
  - the huddle's offer still up when Teams comes: it stays until 103, then `.record(.hidden, .slack)` and Teams' offer;
  - Teams set to Auto: the countdown and the start are Teams';
  - Chrome on a page with no Meet during a huddle: the huddle stays `current` through every look; a Meet tab seen at the next look takes the place;
  - Teams joins while an unseen Chrome is being looked at: Teams takes the place at its 3 s, the late answer changes nothing;
  - a transcript of the huddle runs: Teams changes nothing; the huddle's end begins the countdown, Teams counted cancels it (as today);
  - Teams' transcript, the huddle open before it: Teams' end stops the transcript although the huddle goes on;
  - a short release of either call (under 3 s) keeps its place;
  - Teams lets the microphone go within its 3 s: nothing changes.
- **The change:**
  - `newer: Call?`, the other app's call on its way: its 3 s and looks are the same steps as `call`'s, so `advance`'s pending and checking cases move to one function on a `Call` that says when it counts. A candidate is a followed holder of another kind that isn't in `earlier`, an app before a checked holder, then the one looked at longest ago; only while `call` is confirmed and no session runs.
  - `earlier: [Int32: Call]`: calls that gave their place, kept as answered (`.quiet`), with `releasedAt` for a short release. When `call` ends: an unanswered app holder, then the latest of `earlier`, then a checked holder; while a session runs, unanswered holders of both kinds go first, as today.
  - `.found` goes to the call of that kind that waits for it. `needsTick` while `newer` is there.
  - **Start by hand** (`AppHost.startMeeting()`): with `callOffer.current`, its looks and `LaterScan` walk only that app (`scan(only:)`), its app is the transcript's even when no window gives a name, and `MuteWatch` gets it. With none, every app as today.
- `make test`. Commit `Calls: a call joined while another is open gets its own offer`.

### Task 3: The microphone's prompt, and a start that can't happen (§4.4, §7)

- **Tests first:**
  - `CallOfferTests`: `.startRefused` after the offer's Start brings the offer back with its full time, and so does one after an automatic start, as an offer; after Home's Start for a dismissed call nothing comes back; `.sessionStarted` after a refusal counts once;
  - `HomeModelTests`, `MenuModelTests`: never asked: "Shepit hasn't asked for the microphone yet" with Allow…; refused: as today; allowed: nothing.
- **The change:**
  - `AppSnapshot.microphone: MicrophoneAccess` (`allowed`, `notAsked`, `denied`) in place of `microphoneDenied`; `Permissions.microphone` reads it, `Permissions.askMicrophone() async` asks.
  - `run(.start)`: the name dialog open → it comes to the front; a transcript still active → "Transcript is finishing"; a model missing → as today; each then sends `.startRefused`. Never asked → a notice ("Allow the microphone", "The transcript starts once it is allowed"), the prompt, then `callEvent(.startCurrent)`: with the call's name and language as they are then, and nothing when the call has ended. Refused → that start fails as any other, with the alert that says where to allow it.
  - `startMeeting(title:…)` sends `.startRefused` when a panel's start throws.
  - `startMeeting()` by hand and the meeting hotkey ask first, before the name dialog; refused → the alert, no dialog.
  - README: one-time setup step 2, Home's row, the "no microphone access" row.
- `make test`. Commit `Microphone: a meeting asks for it; a start that fails gives the offer back`.

### Task 4: Words nobody said (§4.3)

- **Tests first:**
  - `InventionsTests`: «Увага на екран!», "увага на екран" → out; «Увага на екран, зараз покажу» → stays; "pull request, code review, GitHub" with those terms in that order → out; one term alone, or terms in another order → stays; «Дякую!» and "Thank you." under the threshold → out, over it → stays; «Дякую, до завтра» → stays at any;
  - `PhraseCutterTests`: a phrase's `voice` is the mean of its frames from its first spoken one to the one its end falls in; a phrase cut at 25 s has the mean of its part;
  - `MeetingSessionTests`: an invented phrase leaves no entry, counts no words and names no language.
- **The change:**
  - `Phrase.voice` and `MeetingChunk.voice`. `Inventions.isInvented(_ text:, voice:, terms:)`. `MeetingSession.recognized` drops such segments before the languages and the entries. `MeetingConfig.terms`: the dictionary's terms while `meetingDictionary` is on.
  - **The threshold is measured on this code**, not taken from §12, whose mean had a frame more: the same synthetic sounds and spoken thanks through `SileroVAD` and `PhraseCutter`. It goes where no spoken one is lost; if the two can't be parted so, the lone thank-you stays in the note and §4.3 says why.
- `make test`. Commit `Meetings: «Увага на екран», the dictionary read back and an invented thank-you aren't written`.

### Task 5: People who weren't told apart: a second try, and in red (§4.2) (risky)

- **Tests first:**
  - `SpeakerDetectionTests`: the whole audio gives turns → one try; nothing or an error → the second hears only the lines, one after another, and its turns land on the right lines; both empty → `.tooShort`; the last one throws → `.failed`; no detector → `.noModel`;
  - `MeetingSessionTests`: each reason writes its one ⚠ line at the note's end, after the last entry, and gives `record.speakers` nil; a broken `call.wav` → `.noAudio`; no call lines → no ⚠ line; people found → none;
  - `MeetingNoteTests`: each line reads back to its reason; a note without one gives nil;
  - `MeetingPageTests`: the page has the reason while a line is still under the call's label, its ⚠ line isn't among the rows; every line given to someone → no reason;
  - `CallOfferTests`: `.ready` with a problem stays past 8 s and goes with Close, Name people, or a new call's offer; without one as today;
  - engines (`MeetingModelsTests`): silence gives no turns instead of an error.
- **The change:**
  - `Diarizer.run` returns no turns for FluidAudio's `noSpeechDetected`.
  - `SpeakerDetection.run(audio:lines:detect:)`: the two tries, giving each line's label and sample, or why nobody. `MeetingSession.stop` calls it in place of its own block; the microphone's detection stays as it is.
  - `MeetingNote.Undetected` (`tooShort`, `noModel`, `noAudio`, `failed`): its English line, `init?(line:)`, and its text for the window (looked up).
  - `CallOffer.Event.sessionFinished(entries:detail:problem:)`, `Panel.ready(detail:problem:)`, `Panel.Text.problem`: red in `CallPanelView`, under the title. `panel-test` gets that state. When the panel isn't the call's, the overlay says it with the warning symbol.
  - `MeetingPage.Page.undetected`; the red box in `FinishedMeeting` with its title and why (its buttons are Task 6's).
  - A failure's kind goes to the log (`loggable`).
- `make test`. Commit `Meetings: speaker detection tries twice, and says in red when nobody was told apart`.

### Task 6: The call's audio kept for a day, and Detect again (§4.2) (risky)

- **Tests first:**
  - `KeptCallTests`: kept in `meeting-<id>/` as 0700 and 0600 with its lines; hours 0 keeps nothing; found until its time, not after; a folder with a missing or broken `lines.json` isn't found; delete;
  - `FailedAudioTests`: the cleanup takes kept calls past their time, leaves newer ones and anything that isn't Shepit's;
  - `MeetingSessionTests`: after `onFinished` nothing is left in the session's folder, kept or not; interrupted: nothing kept;
  - `MeetingStoreTests`: placing people moves only lines still under the call's label, numbers after a `Person N` made by hand, keeps samples, is what Reset people goes back to, writes the note's headers and takes its ⚠ line out, and puts the note back when it fails; removing a meeting deletes its kept audio;
  - `MeetingsModelTests`: Detect again with people found, with nobody, with no model, while a transcript runs; Delete audio.
- **The change:**
  - `MeetingSession.undetected: (why, audio, lines)?`: the audio stays in the session's folder until `onFinished` returns, then the folder goes; `active-meeting` goes before it, as today.
  - `KeptCall`: `keep`, `find`, `delete`, `ids`. `AppHost`'s `onFinished` keeps it once the meeting has its id; not listed → not kept.
  - `FailedAudio.cleanup` takes `meeting-*` folders too; `AppHost` runs it every hour as well as at launch.
  - `MeetingStore.placeSpeakers(_:labels:samples:)` in one `change`, which gets a `note:` step for the ⚠ line.
  - `MeetingsModel.detectAgain`, `deleteAudio`, `kept: [Int: Date]` (read with the list), `detecting: Int?`; the detector comes from `AppHost`, nil without the model. People found are then recognised as Recognise voices again does.
  - The box: until when, Delete audio, Detect again or Download… (`.openModels`), a spinner while it works. The list's red mark while the audio is kept.
  - `MeetingsModel.remove` deletes the kept audio (a meeting's number can be used again). Clear history…'s text and Keep failed audio's hint name calls.
- `make test`. Commit `Meetings: the audio of a meeting with nobody told apart is kept for a day, with Detect again`.

### Task 7: Notes, files and databases (§4.5, §8) (risky)

- **Tests first:**
  - `SQLiteFileTests`: an open and a read while another connection holds the write lock give no error and don't wait; a read of a file deleted just before it doesn't create it; a version 1 file still upgrades; a new file still gets version 1;
  - `MeetingStoreTests`: a `COMMIT` that can't run (a reader on another connection, the wait set short) puts back the notes of `change`, the lines of `delete`, the title and the place of `rename`, and the note of `remove(trash:)`; `add` with a path already listed gives nil, and any other refusal throws;
  - `MeetingNoteTests`: front matter after a BOM; a title as `>-`, `|`, a folded plain and a folded quoted value; `\n`, `\t`, `\x41`, `\u0404`, `\\`, `\"`; `settingTitle` and `settingLanguage` replace a title of several lines and leave the rest byte for byte;
  - `NoteWriter`: the folders it made go with an empty note; one it found, or with another file in it, stays;
  - an entry's text with a line break (a hand-edited replace value) is one line in the note (§11).
- **The change:**
  - `SQLiteFile`: `sqlite3_open_v2`, creating only for `run`; the first version row is written after a `SELECT` finds none, and leaves the three schemas; the busy wait is a property the tests set.
  - `MeetingStore`: `INSERT … ON CONFLICT (path) DO NOTHING`, and on the key for people; a list of undo steps that `change`, `delete`, `rename` and `remove(trash:)` fill, run when the transaction, its `COMMIT` included, fails.
  - `MeetingNote`: one reader of front matter fields (key, lines, value) for `parse` and `setting`.
  - `NoteWriter.made`, the folders `create` made; `removeEmptyNote` and a failed `start` take them with `rmdir`, deepest first.
  - `MeetingsModel.locate`: files compared by `fileResourceIdentifier`.
- `make test`. Commit `Notes and databases: an undo that covers a failed commit, notes of other tools, no lock to open`.

### Task 8: People and Import names (§5, §6)

- **Tests first:**
  - `MeetingVoicesTests`: `merge` and `rename` of You throw and change nothing;
  - `MeetingStoreTests`: clearing the name of "Olena" from the note's label makes "Person 3" when 1 and 2 are taken, in the lines, their first labels, the declined pairs and the note; clearing a `Person N`, or you, is as today;
  - `MeetingsModelTests`: a failed change's message has no path;
  - `NameImportTests`: lines 2 hours ahead of a meeting give the same shift as without; a meeting whose first line comes after 20 quiet minutes isn't moved; a meeting and a file both under a minute → `TooShort`; a short meeting with a long file → as today.
- **The change:** `MeetingStore.YouStays`; `setName` with no name; `MeetingsModel.failed` takes `NoteNotChanged.reason`; `NameImport.align` gets the meeting's duration and moves lines by whole quarters of an hour only when they fall outside it; `.help(name)` on People's rows; one line for the sidebar's names, and its column as wide as they need.
- `make test`. Commit `People and Import names: You stays, a cleared label, another time zone, files too short to check`.

### Task 9: Dictations and Dictionary (§8)

- **Tests first:**
  - `DictionaryTests`: "Коміт готовий. Коміт тут" with `коміт → commit` gives "Commit готовий. Commit тут"; in the middle of a sentence, or heard in small letters, "commit"; "GitHub" and "iPhone" as written; `fired` has the rule's word as it is; «Foo» and «foo»: editing one leaves one; changing one to another phrase leaves the other; a term and a drop phrase twice in the file count once;
  - `DictionaryPageTests`: an edit of either field clears the row's error;
  - `DictationsModelTests`: an app's missing icon is asked for again after `reload`;
  - `DictionaryStoreTests`: a rule added by hand a moment ago refuses the row under the row.
- **The change:** `applyReplacements` (a capital at the text's start or after `.`, `!`, `?`, `…`); `setRule`; `validateDictionary`; `RuleEdit`'s fields; `DictionarySection.save` reads the file first (`SettingsModel.readDictionary()`); `.help` with the whole text on chips and rules; `AppIcons.forgetMissing()` from `DictationsModel.reload`; `AppHost.clearHistory` deletes `history.log`; README's lines on it.
- `make test`. Commit `Dictionary and Dictations: capitals, twin rules, hints, icons, the old history file`.

### Task 10: The window, the tests' preferences, AppKit's warning (§8, §9, §10)

- **Tests first:** `WindowNavigationTests`: a person gone after an edit in Meetings makes `canGoBack` and its hint change without a change of place (observed with `withObservationTracking`).
- **The change:**
  - `MainWindow.isOpen` is true for a minimized window; `windowWillClose` clears the search.
  - `WindowNavigation.describe` reads what each section's changes set (`meetings.reads` and `meetings.meetings`, `people.people`), so the arrows are drawn again.
  - `testDefaults()` in `ShepitTests`: a suite in a temporary folder (`UserDefaults(suiteName:)` with a path, tried on 2026-12-18), for every model test; `SettingsModelTests`' and `WindowNavigationTests`' own clean-up goes.
  - **AppKit's warning, two hours at most of looking:** Dictations with 5,000 entries in the debug build with a test folder, scrolled by a script, stopped in `lldb` where the warning is logged. From Shepit's code: fixed here. From SwiftUI's `List`: its stack goes into `docs/future-ideas.md`.
- `make test`, and no new file in `~/Library/Preferences` after it. Commit `Window: a minimized window stays current, the arrows follow changes; tests leave no preferences`.

### Task 11: GATE — the installed app (§10)

- First, what needs no install: the debug build with a test folder shows the red box in its three states, the list's mark, the cleared label, the narrow window in English and Ukrainian, and `Shepit panel-test` the panel with its red line. Claude looks first and sends pictures.
- Then the author is asked for the install, and runs J1–J16 of `docs/manual-test-checklist.md`, calls included; H8 with them. Remarks are fixed here.

### Task 12: Docs and version

- README, `docs/architecture.md` (Call offer, Meeting transcripts, Voices, Owner-only and what is kept, Interface language), `docs/future-ideas.md` (Next item 3 to "Done lately", each bug's place marked done or why not, "Known bugs: left open"), the checklist's results.
- Version 0.14.0: `Info.plist`, `docs/releases/0.14.0.md`, `CHANGELOG.md`.
- Then the end-of-branch reviews (`docs/process.md` §5), and the question "open the PR?".

## Open questions

- Task 4: whether a threshold parts the invented thank-yous from the spoken ones on this code's mean.
- Task 10: where AppKit's warning comes from.
- Task 11: whether a second huddle or Teams call can be had at the gate; if not, J3 and H8 go to "Need to test later".

## Progress

- 2026-12-18: the spec approved by the author; this plan and J1–J16 written.
