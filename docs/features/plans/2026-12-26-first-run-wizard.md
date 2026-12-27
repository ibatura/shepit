# First-run wizard: implementation plan

**Goal:** a person with only the app gets from its first start to a first dictated text without the README, chooses the settings that matter on the way, and is told in plain words what is missing, in the wizard and everywhere else. For everyone who already uses Shepit nothing opens and nothing changes, but a missing model and a download now speak plainly.

**Architecture:**
- **`ShepitCore`:**
  - `ModelDownloader`: writes what comes straight into `….part`, tells bytes, and goes on from the part's size with a `Range` request to the first address.
  - `ModelDownload` (new): several models downloaded one after another, as data: how far, what came, why it stopped (`DownloadProblem`).
  - `AppSnapshot.missing`: the models the settings need and this Mac lacks, from the disk alone. The status, Home, the menu, the wizard and ⌥Space all read it.
  - `Setup` (new): the pages, page 1 as data, the blue button, when it opens by itself, the language chosen beforehand, the `first-setup` file.
- **The app:** `ModelDownloads` runs a `ModelDownload` and loads the model at the end; `WindowNavigation.setup` is the page the wizard is on, and going to any section ends it; `AppHost+Setup` opens and ends it and asks for the calls' sound; `SetupView` has its three pages, shown by `MainView` in place of the sidebar and the section.

**Spec:** `docs/features/specs/2026-12-26-first-run-wizard-design.md` ("the spec"; cited as §N). Approved by the author on 2026-12-26.

**Branch:** `claude/first-run-wizard-5bf588`, from `main` at 0.14.1.

## Execution notes

- **The author is away from the Mac.** Everything that needs them there waits on one list, in Progress: the access prompt for Shepit Check, macOS's permission prompts, a voice, the gate. The tasks go on without it. Tasks 1–4 need no look; Tasks 5 to 7 are built and tested as far as they go, and looked at when Shepit Check may be used.
- **Task 1 is risky:** it is the only code that writes the models, and the installed Shepit's come through it after the update. Its reviewer follows every way out of a download (finished, cut, refused, cancelled, no space, wrong checksum, quit) and what is on the disk after each.
- **Task 5 is risky:** the first start is met once and can't be tried again by the person. Its reviewer goes through every way into and out of the wizard, and through a start of someone who already uses Shepit.
- **One gate,** Task 8, for the whole wizard: its pages only make sense together.
- **The calls' sound (§8) isn't known to work** from a short listen, and only macOS's own prompt can tell. §8 wants it tried before it is built, which needs the author at the Mac; so it is a task of its own, Task 7, the last before the gate, and is built first and tried at the gate only if the author agrees.
- **Strings:** each task that adds a text on screen adds its Ukrainian (`make strings`, `scripts/strings.py todo` and `fill`), so `make test` is green after each. The wording is that of the spec's drawings.

**What the plan review found** (2026-12-26; the critic, 13 points, and the improver, 9), and was taken into the tasks:
- **A wizard quit in the middle comes back whatever the databases say** (both): Shepit writes `stats.sqlite` at the first model load, so the plan's first rule would have ended the wizard, and the login item with it, right after the download.
- **macOS's languages are read before Shepit puts its own over them** (the critic, tried): `main.swift` sets `AppleLanguages`, and the wizard would have seen only that.
- **One source for "the model is missing", the disk** (the improver), in place of a new `LoadState` beside it: less code, and the places that say it can't disagree.
- **The wizard's page lives in `WindowNavigation`,** and any section chosen ends it (the improver): `.openModels` names no section when it opens the window (both), and the tests have a rig already.
- **A second download while one runs is ignored** (the improver; the critic showed how adding to it goes wrong twice). What came is on the disk, so nothing else has to be remembered.
- **Every change of a download redraws the window** (the critic), not the 2-second poll.
- **The hotkey's own problem on page 1, and a line for the one macOS doesn't tell** (the critic).
- **Tasks cut so that each builds** (both): `AppHost.perform` lists every action, and the sizes belong with the bytes.
- **The redirect** (the critic): `Range` goes on through it, tried on 2026-12-26; the check's server redirects as Hugging Face does.
- **One test over every answer of the server,** with the same three things true after each (the improver); a model two jobs share counts once; free space is asked of a folder that exists.
- **`URLSession.bytes` isn't used** (the improver, measured): 800 MB took 0.3 s through a delegate, and minutes of a full core through `bytes`.
- **The script's test has a home and a `curl` of its own** (the critic): it would otherwise work on the author's models.
- **What no task built** (the critic): the page's tick, the window's title, "This build can't download models", the check of the login item, the dictation without Accessibility.
- **The name is saved when page 2 is left** (the improver asked): `SettingField` saves only with Enter or Save.

Left as it is:
- X8's "too little space" stays a check in the running app (both would drop it): a small disk image as the copy's models folder does it, and also tries what macOS says of the space there.
- Page 2 doesn't take `FolderRow` whole (the improver): its field would show a new person `~/.local/share/dictation/meetings`, where the drawing says "On this Mac". Only its folder picker is shared.

## Global constraints

- **No network but Download.** Tests use a server made up in memory; Shepit Check downloads only from this Mac (Task 4). The one exception is the author's own X12.
- **The author's own** `settings.json`, data, models and preferences: not read (but the models, as the tests do), never written.
- **Never ask for, reset or grant a permission** from a test or a script.
- **Someone who already uses Shepit:** no wizard by itself, no key written, no file made, no login item touched.
- **No new key in `settings.json`,** no schema change.

## Review focus

1. A broken download: what is on the disk, and that Continue can't make a wrong file.
2. When the wizard opens by itself, and that it never does for someone who uses Shepit.
3. A new person's dead ends: a refused permission, a closed window, a quit in the middle, a hotkey that is taken.
4. The three places that say what is missing (the wizard, Home, the menu) agree with each other.

## File structure

| File | What |
|---|---|
| `ShepitCore/ModelDownloader.swift`, `ModelCatalog`, `Settings/ModelDownloads.swift` (its call), `scripts/download-models.sh`, `tests/models_test.sh` (new) | Task 1 |
| `ShepitCore/ModelDownload.swift` (new), `Settings/ModelDownloads.swift`, `Settings/EnginesSection.swift`, `AppHost` | Task 2 |
| `StatusText`, `AppSnapshot`, `HomeModel`, `MenuModel`, `AppHost` | Task 3 |
| `ShepitCore/Setup.swift` (new), `InterfaceLanguage`, `main.swift`, `scripts/try.sh`, `tests/model-server.py` (new) | Task 4 |
| `AppHost+Setup.swift` (new), `Window/SetupView.swift` (new), `WindowNavigation`, `MainWindow`, `MainView`, `AppSnapshot`, `HomeModel`, `HomeSection`, `MenuModel`, `AppHost`, `SettingsSections` | Task 5 |
| `Window/SetupPages.swift` (new), `SettingsModel`, `MeetingsSection` | Task 6 |
| `AppHost+Setup.swift`, `Window/SetupPages.swift` | Task 7 |

## Tasks

### Task 1: A download tells its bytes and goes on after a break (§5) (risky)

- **Tests first** (`ModelDownloaderTests`; the stub answers `Range` and can stop after some bytes):
  - **one test over what the server can do**: 206, the range ignored (200), 416, 403, 500, a lost connection at the start and in the middle, a wrong checksum, no space while writing. After each: the model is there only with the right checksums; the part is there only after a failure of the network or the server, and only with bytes in it; the next `install`, by a new downloader and with a healthy server, gives the right files;
  - after a break only the rest is asked for, and in a folder model the files already whole aren't;
  - bytes grow, never fall back, and end at the total; a file that two jobs share counts once;
  - too little space beforehand: nothing is asked for. No models folder yet: its parent is asked; no answer: the download goes on;
  - Cancel leaves nothing, also after an earlier break;
  - `DownloadProblem` for each error of §5's table;
  - the sizes against the models on this Mac, each where it is downloaded.
- **The change:**
  - A data task whose delegate appends to `….part` as the bytes come, in place of `download(from:)`, with a continuation that `didCompleteWithError` resumes and `withTaskCancellationHandler` cancels. Not `URLSession.bytes`: minutes of a full core for one model. Tried on 2026-12-26: macOS's resume data asks the address the request was sent on to, and Hugging Face's lives about an hour; the first address, asked for `bytes=<size>-`, is redirected with its range and works at any time, as in `scripts/download-models.sh`. `Accept-Encoding: identity`, or a compressed answer's size would be wrong for the range. No cache.
  - For each entry: the part's file has the right checksum → next; it has bytes → `Range` from its size; 206 appends, 200 empties it first, 416 deletes it and asks once more.
  - `install(_ jobs:, space:, progress:)`: `progress` gets `(received, checking)`, at most once per 4 MB and at each file's end. `space`, a closure for the tests, is `volumeAvailableCapacityForImportantUsage`, or the plain capacity when that says nothing.
  - It goes on throwing the errors it throws; `DownloadProblem(error)` puts them in §5's words.
  - The sizes in `ModelCatalog` (bytes): ggml turbo 1624555275, ggml large-v3 3095033483, its voice detection 885098; WhisperKit turbo 1619531263, large-v3 3090319899, tokenizer 2764732; Parakeet 632169729; Silero VAD 1065897; speaker detection 21621101. `DownloadJob.bytes` from there.
  - `ModelDownloads` turns the bytes into its fraction, until Task 2.
  - `scripts/download-models.sh` stops at a folder's `….part` ("refusing to overwrite partial download"), and the app can now leave one: it deletes it and starts that model over. `tests/models_test.sh`, in `make test`: a `HOME` and a `curl` of its own.
- `make test`. Commit `Models: a download shows its bytes and goes on after a break`.

### Task 2: Several models in one download, and what follows it (§5)

- **Tests first** (`ModelDownloadTests`): the bytes over all its models as each one finishes; the percent; the texts, with and without bytes that came.
- **The change:**
  - `DownloadItem` moves from the app to `ShepitCore`, with `bytes` and its jobs.
  - `ModelDownload`: `items` (what is still to come, the running one first), `received`, `total`, `checking`, `problem`. The app's `ModelDownloads` has one, `nil` when nothing runs or stopped, in place of `running`, `progress` and the network's `errors` (an error of Delete… stays with its row).
  - `download(_ items:)`: ignored while one runs; otherwise it starts with these, and an old problem goes. Continue passes what is still missing. `cancel()` ends all of it. Apple's assets stay as they are, a download with no size.
  - While it runs, `ProcessInfo.beginActivity(.idleSystemSleepDisabled)`.
  - `onChange`, which nobody set: `AppHost` redraws the window and the icon at each change of the download. After each model it looks at the disk again, and loads the model if dictation uses it, or the live draft while there is one; then it reads the load's state at once, not at the next poll.
  - Engines and models: the running model's row has the bar with "640 MB of 1.65 GB"; a problem's text and Continue or Try again on the row where it stopped.
- `make test`. Commit `Models: several downloaded in a row, and loaded when they are here`.

### Task 3: Plain words without a model (§6, but the wizard's button)

- **Tests first:**
  - `AppSnapshot.missing` for the settings' jobs, with the live draft off, two jobs on one model, Apple Speech left out;
  - `statusLine` when idle: missing; dictation's model downloading ("Downloading the speech model… 40%"); only another one downloading; there, but failed to load ("Error: …", as today). The icon has the problem's mark when it is missing. While recording and transcribing, as today;
  - Home's hint under Start transcript: Download… above; while it downloads; Apple Speech on an old macOS (today's words: there is no Download… for it);
  - ⌥Space's message: missing, downloading, there; Apple Speech never blocks.
- **The change:** `missing: [DownloadItem]`, computed from `settings`, `downloaded` and `meetingModels`, which `HomeModel.missingModels` then reads; `AppSnapshot.download`; `dictationBlocked` asks the disk first and takes its sentence from `ShepitCore`. `start()` looks which models are here, or the icon would say "missing" until a window or the menu opens.
- `make test`. Commit `Without a speech model Shepit says so, in place of a program's error`.

### Task 4: The setup's rules, and a copy to try it in (§4.1, §5, §7)

- **Tests first** (`SetupTests`):
  - page 1's rows in each state of §4.1 and §5, and their buttons; a build that can't download; the blue button: the model, then the microphone, then Accessibility, then Next; a model that downloads doesn't wait for the person;
  - the try-it line: no model, downloading, no microphone, ready; toggle and hold; another hotkey; the hotkey's problem;
  - `opensByItself`: the file `open` → yes, whatever else; `closed` or unreadable → no; no file → only with no database and with the model missing or the microphone never asked for;
  - the language: Ukrainian anywhere in macOS's list, also `uk-UA`; none of it; an empty list.
- **The change:**
  - `Setup.swift`: `SetupPage` (`dictation`, `calls`, `privacy`, with titles), `Setup.build(_ view: AppSnapshot)` with the rows as `Setup.Row` (mark, title, detail, bar, button), `opensByItself`, `language(macOS:)`, `FirstSetup` (the file `first-setup` in the data folder). `AppSnapshot.canDownload`.
  - `main.swift` keeps macOS's list of languages (`InterfaceLanguage.macOS`) before it puts Shepit's own over it.
  - **`scripts/try.sh --first`:** start as a new person: `--new`, no models, no dictionary, and in `settings.json` only what a tried copy needs: its hotkeys, calls off, and without `--check` the two keys shared with the installed one. Shepit Check has an app id of its own, so there launch at login is left at its default.
  - **Shepit Check downloads only from this Mac:** `try.sh --check` writes `ShepitModelServer` = `http://127.0.0.1:8750` and `NSAllowsLocalNetworking` into the copy's `Info.plist`, and `ModelSources` reads its host from there; without the key, as in every build, it is huggingface.co. The checksums are the pinned ones either way. `tests/model-server.py` serves this Mac's models under Hugging Face's paths, through a redirect as there, with `--slow`, `--cut <bytes>` and `--damage`.
  - `tests/try_test.sh`: `--first`, and the key is in the check copy only.
- `make test`. Commit `Setup: its rules, and a copy that starts as a new person's`.

### Task 5: The wizard opens: page 1 (§4, §4.1, §6, §7) (risky)

- **Tests first:**
  - `WindowNavigationTests`: Next, Back and a page's name; the ticks; any section chosen ends the wizard, the one it was on too, `openSettings` and `openMeeting` as well; no step of it in back and forward;
  - `setupUnfinished` (dictation's model missing, or the microphone never asked for): Home's one row in place of the others with each combination of what is missing, today's rows otherwise; the menu's item in the same cases, in place of its microphone and Accessibility lines; the hint that names the button above;
  - rewritten, as they pin today's rows: in `HomeModelTests` the microphone never asked for and `downloaded = []`; in `MenuModelTests` the same;
  - a dictation into Shepit itself: Shepit in front and the dictation begun there, or the setting to go back to the first app off, with a text field → put in; each of these missing → pasted.
- **The change:**
  - **`WindowNavigation.setup: SetupPage?`,** nil when the wizard isn't shown. `section`'s `didSet` clears it; `setupEnded` tells `AppHost`. `MainView` shows `SetupView` in place of the split view, with the window's title. `windowWillClose` ends it; quitting closes no window, so the file stays `open`. Later and Done go to Home.
  - **`AppHost+Setup`:** `opensByItself` is asked once, right after the settings are read and before anything opens a database. If yes: the language, if the file has none and it isn't the default; `first-setup` = `open`; no `syncLoginItem()` in this `start()`; the window at its end. When the wizard ends: `closed` if it had opened by itself, and `syncLoginItem()`, which does nothing when macOS and the setting agree already.
  - **`AppAction`:** `openSetup`, `downloadModels`, `cancelDownload`. `Home.Warning.detail`, drawn by `HomeSection`.
  - **`SetupView`:** the pages' names, the page in a grouped `Form` at most 560 pt wide, and the bottom buttons outside its scroll. The rows' marks have names for VoiceOver ("Done", "To do", "Needs attention"). `ProblemBanner` on top, as elsewhere.
  - **Page 1:** the line about Shepit, the four rows, the try-it part with `ShortcutField` (its `refuse` as in Hotkeys), the hotkey's problem, and a field that takes the cursor when it can be used.
  - **A dictation into Shepit itself** (`AppHost.paste`): the text goes into the text view that has the cursor with `insertText`, with no clipboard and no Accessibility. Otherwise `Paster`, as today.
  - "Set up Shepit" with Open… in Settings → General.
- `make test`. Commit `The first start opens Shepit's setup: model, permissions, a first dictation`.

### Task 6: Calls and Privacy (§4.2, §4.3)

- **Tests first:** the one choice for all apps from `callModes` (the same everywhere, different), and that choosing writes one key with every app; the name typed and not saved is saved when the page is left or the wizard ends, and an unchanged one writes nothing.
- **The change:** `SetupPages.swift` with pages 2 and 3, from the controls of Settings: `setCallModes(_:)` beside `setCallMode`, `SettingField` for the name, `FolderRow`'s folder picker with "On this Mac" or the chosen folder beside it, toggles through `SettingsModel.binding`, `setLaunchAtLogin` with its problem text.
- `make test`. Commit `Setup: calls, and what Shepit keeps`.

### Task 7: The sound of a call (§8)

- `askForCallSound()`: a `CallTap` with nobody listening for 2 s, the three calls of `TapTest`. Off while a transcript runs. After it the row says how to check, with Open… to System Settings; a tap that couldn't start says why.
- `make test`. Commit `Setup asks for the sound of a call`.

### Task 8: Looked at, then the GATE

- **Auto checks X1–X10 and X16** in Shepit Check, with `tests/model-server.py`; the results in the list.
- **The design reviewer** on the pictures: the three pages, page 1 in each state, Home and Settings → General; English and Ukrainian, light and dark, the narrowest and the default window. What Claude advises to fix is fixed.
- **GATE,** the author at the Mac: `scripts/try.sh --first` (X11, X12) and Shepit Check for macOS's prompts (X13, X14). In the first one the Launch at login switch is the installed Shepit's own: left alone.

### Task 9: Docs

- **README:** the first start as it is now; Home, the menu, Settings → General; Troubleshooting's lines about the orange dot and "download the model in Settings"; Privacy: what a download asks. `scripts/install.sh`'s last lines point to Shepit's window.
- **`docs/architecture.md`:** the setup and the downloads. **`docs/future-ideas.md`:** the task leaves "Next" and the Home bug leaves "Known bugs"; what was left open goes to "Left open". The checklists, J11's expected result too, as the microphone's button is now "Finish setting up".
- Commit `Docs: the first-run wizard`.

Then the end of the branch, as `docs/process.md` §5 and §6 say. Every reviewer is asked: the branch changes `app/Sources`, and touches the network, files and permissions.

## Open questions

- May the calls' sound be built before it is tried (Task 7)? The author, 2026-12-26: «Будувати зараз». It is tried at the gate (X13); if macOS doesn't ask from so short a listen, the row only says that it will at the first transcript.

## Progress

- 2026-12-26: the spec approved; this plan written, reviewed by the critic and the improver, and changed. The author, on the plan as changed: «Так».
- Task 1, 2026-12-26. Different from the plan: a file two jobs share counts twice in both the bytes and their total (885 KB of 1.65 GB), so the two agree without a list of files seen. Its review found one bad thing, fixed: a Cancel in the moment before the request started could leave the download hanging until a restart. A full disk while writing has no test (the reviewer tried it on a disk image, X8 does too).
- Task 2, 2026-12-26. The downloader now also tells what is here before it asks for more: Continue with still no internet said that nothing had come. After its review the free space is asked for all the models before the first. Left: Continue after one model is whole counts from what is still to come ("0 of 22.7 MB"), as the plan has it.
- Task 3, 2026-12-26. While the models a transcript needs are on their way, the hint says to wait, which the spec left open. After its review: no orange dot in the first 2 seconds of a start, and a model a script put there is loaded as a downloaded one is.
- Task 4, 2026-12-26. `downloadModels` and `cancelDownload` came with it, as page 1's buttons name them. The model server was tried with `curl`: a cut answer, the rest of it, a damaged one. Its review found that the server gave out any file of this Mac's behind a second slash: fixed, with a test. The check of the free space no longer reads the models here on the main thread.
- Task 5, 2026-12-26. `ShortcutField` got a look with Change beside the keys, as in the drawing. SwiftUI gives no title to a window that opens on the setup ("Untitled"), so the window has it from the beginning. Shepit Check started as a new person: `first-setup` says `open`, no database, no key written; quit in the middle, it still says `open`. Its review found that the field for trying had no cursor when the setup took the place of a window already open (Settings → General → Open…), so the first dictation went nowhere; fixed, to be seen in Shepit Check (X17). Also after it: an error in `settings.json` never opens the setup by itself, and the hotkeys' errors send to Settings, not to the file. Left: the glue in the app (`beginFirstSetup`, the window's closing) has no tests, only X1–X3; macOS 14 and 15 weren't tried.
- Task 6, 2026-12-26. Launch at login only writes the setting; the login item follows when the setup ends, also when it was opened again (§7.4). So the switch there shows no problem with the login item, and in a setup opened again it isn't followed if Shepit quits before the end; the next start does. The first row says both the apps and what the choice does. After its review: the name typed here has a draft of its own (one left unsaved in Settings → Meetings was saved by going through the setup), and is saved also when Shepit quits; page 2 says that Meet and Slack calls need Accessibility, and that a synced folder uploads the notes.
- Task 7, 2026-12-26. Not tried yet: only macOS's own prompt can tell (X13). What Allow… did is kept while Shepit runs, so the row says it also after another page. After its review Allow… stays the blue button when it failed.
- Task 8, 2026-12-26, the part without the author: X1–X3 as far as they go without clicks, and every page and state drawn off screen by the app's own code, in both languages, light and dark, 980 and 612 points wide. The names of the pages got room below, where a scrolled page touched them. The design reviewer on 78 of these pictures: seven points, five fixed (the field for trying has a border; the hotkey is drawn as a key, as in #g1; a failed Allow… for the call's sound has Try again and Open…; «будь-якій» isn't split; the row in Settings → General is spaced as its neighbours). Two left:
  - In the narrowest window, page 1 with everything ticked opens scrolled to the field for trying, so its first rows are above the edge: the cursor is there, and a dictation must be seen where it lands. The window opens larger than that.
  - Orange text is pale in light mode (2.2:1; the drawing had a darker orange). It is the system orange of all of Shepit's warnings, so it is changed everywhere or nowhere: in `docs/future-ideas.md`.
- Task 9 and the reviews of the whole branch, 2026-12-26 (d213bea): code, everyday, Swift, security, and `/thermo-nuclear-code-quality-review` by Claude itself. Nothing severe. Fixed:
  - **Downloads:** Cancel stops a checksum too; a model that is here is read twice before the rest, not three times; Shepit with no window isn't slowed down while it downloads; the free space is asked of the disk a linked models folder is really on; what the server said goes to the log; Engines and models forgets a break when the model came another way.
  - **The setup:** its end always closes `first-setup`; with an error in `settings.json` its Allow… and Download still work; only the dictation hotkey's own trouble shows under it, and says to choose others there; the field for trying takes the cursor again when the person comes back to the window; page 3 says what stays kept with the history off, and that a synced folder uploads the notes.
  - **A call before the setup is finished:** the panel says to wait for the model, or to finish setting up, not to download it in Settings.
  - **The language:** `examples/settings.json` named Ukrainian, so after `scripts/install.sh` macOS's language was never asked; the key is gone from it.
  - One place says which button of a page is the main one, and one opens System Settings' pages.
- Left after these reviews, with why:
  - A stopped download can't be thrown away with a button (its `.part` stays until the model is downloaded): in `docs/future-ideas.md`.
  - A dictation with Shepit in front and no field with the cursor goes only to the history, while the panel says Done: older than this branch, in `docs/future-ideas.md`.
  - "Not enough space" names the whole size also when a part is here: more than needed, never less.
  - Home says "The speech model isn't downloaded" when only the models for calls are missing: so says page 1's row, and one row has them all.
  - Apple Speech picked by hand on a macOS without it: page 1's row is ticked, Home warns. Nobody new gets there.
  - `scripts/download-models.sh` run during Shepit's own download of the same model breaks that download; the checksum catches it.
- The task reviewer on these fixes, 2026-12-26 (a40060c): four small points, all fixed (page 2 with an error in `settings.json`, the README on `language`, two tests).
- The author on what was left, 2026-12-26 (asked about the pale orange, a stopped download, a dictation with no field): «Лишити все». Still open: the author's trial of the build (Task 8's GATE, X11–X15, X20, X21), and Claude's checks that need clicks in Shepit Check (the rest of X1–X10, X16–X19), which wait for the author's leave at the Mac. The pull request, the author: «Після того як я перевірю».
- Task 8, 2026-12-27, the author: «простестуй ти спочатку». Clicked through in Shepit Check, with the author's leave for computer use: X1–X8, X16 and X19, with what wasn't seen written in the list. Nothing in the setup needed a fix. Not run: X9, the menu and the tooltip (they need the whole screen), X17 and X18 (they need the microphone allowed for Shepit Check). One mistake of the check itself: Shepit Check's program was run from a shell and worked for about 2 minutes on the author's own data. By the files' dates only `stats.sqlite` changed, and by the code that is a model's load; the login item it made was removed.
- The author's trial in Shepit Check, 2026-12-27 (e70ba3e, a first start, the models from this Mac): the download and the microphone's question worked. One remark: Change beside the hotkey can't be left with Esc. Fixed in 3a7965b; the task reviewer found nothing in the code, and its two points on the docs are done. The first dictation by voice came most likely from the author's own Shepit, with its own hotkey: the copy had none in its history. Tried again with ⌃⌥⌘Space, the copy typed it itself, with Accessibility not allowed (X14). X17 and X18 passed. Allow… for the calls' sound brings macOS's question (X13), so the 2 seconds are enough on macOS 26. Put off with the pull request, the author: «Відкривай PR»: X12, X15, X20, X21.
- Found on the way, 2026-12-27, older than the branch: `make test` wrote the author's `meeting-names.json` at every run (a test's made-up "Planning"). Fixed here, as each run of this branch's tests did it; a full run now changes none of the author's files, by their sizes and dates. The entry it added is left for the author to decide.
