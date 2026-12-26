# First-run wizard: implementation plan

**Goal:** a person with only the app gets from its first start to a first dictated text without the README, chooses the settings that matter on the way, and is told in plain words what is missing, in the wizard and everywhere else. For everyone who already uses Shepit nothing opens and nothing changes, but a missing model and a download now speak plainly.

**Architecture:**
- **`ShepitCore`:**
  - `ModelDownloader`: writes what comes straight into `….part`, tells bytes, and goes on from the part's size with a `Range` request to the first address.
  - `ModelDownload` (new): several models downloaded one after another, as data: how far, what came, why it stopped (`DownloadProblem`).
  - `LoadState.missing`; `AppSnapshot`: the download, what is missing, whether the setup is finished; `HomeModel`, `MenuModel`, `statusLine` from these.
  - `Setup` (new): the pages, page 1 as data, the blue button, when it opens by itself, the language chosen beforehand, the `first-setup` file.
- **The app:** `ModelDownloads` runs a `ModelDownload` and loads the model at the end; `AppHost+Setup` opens and ends the wizard and asks for the calls' sound; `SetupView` with its three pages, shown by `MainView` in place of the sidebar and the section.

**Spec:** `docs/features/specs/2026-12-26-first-run-wizard-design.md` ("the spec"; cited as §N). Approved by the author on 2026-12-26.

**Branch:** `claude/first-run-wizard-5bf588`, from `main` at 0.14.1.

## Execution notes

- **The author is away from the Mac.** Everything that needs them there waits on one list, in Progress: the access prompt for Shepit Check, macOS's permission prompts, a voice, the gate. The tasks go on without it. Tasks 1–3 need no look; Tasks 5 and 6 are built and tested as far as they go, and looked at when Shepit Check may be used.
- **Task 1 is risky:** it is the only code that writes the models, and the installed Shepit's come through it after the update. Its reviewer follows every way out of a download (finished, cut, refused, cancelled, no space, wrong checksum, quit) and what is on the disk after each.
- **Task 5 is risky:** the first start is met once and can't be tried again by the person. Its reviewer goes through every way into and out of the wizard, and through a start of someone who already uses Shepit.
- **One gate,** Task 7, for the whole wizard: its pages only make sense together.
- **The calls' sound (§8) isn't known to work** from a short listen, and only macOS's own prompt can tell. Task 6 builds it, the gate tries it in Shepit Check, and §8 says what the row becomes if it doesn't.
- **Strings:** each task that adds a text on screen adds its Ukrainian (`make strings`, `scripts/strings.py todo` and `fill`), so `make test` is green after each. The wording is that of the spec's drawings.

## Global constraints

- **No network but Download.** Tests use a server made up in memory; Shepit Check downloads only from this Mac (Task 4).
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
| `ShepitCore/ModelDownloader.swift`, `scripts/download-models.sh` | Task 1 |
| `ShepitCore/ModelDownload.swift` (new), `ModelCatalog`, `Settings/ModelDownloads.swift`, `Settings/EnginesSection.swift` | Task 2 |
| `ModelHost`, `StatusText`, `AppSnapshot`, `HomeModel`, `MenuModel`, `AppHost`, `Window/HomeSection.swift` | Task 3 |
| `ShepitCore/Setup.swift` (new), `scripts/try.sh`, `tests/model-server.py` (new) | Task 4 |
| `AppHost+Setup.swift` (new), `Window/SetupView.swift` (new), `MainWindow`, `MainView`, `AppHost`, `SettingsSections` | Task 5 |
| `Window/SetupView.swift`, `AppHost+Setup.swift` | Task 6 |

## Tasks

### Task 1: A download tells its bytes and goes on after a break (§5) (risky)

- **Tests first** (`ModelDownloaderTests`; the stub answers `Range`, can stop after some bytes with a lost connection, and can ignore or refuse the range):
  - bytes grow, never fall back, and end at the files' sum;
  - a lost connection: `.offline` with what came, the part is on the disk, the model isn't; the next `install`, by a new downloader, asks only for the rest and the file is whole. In a folder model the files already whole aren't asked for again;
  - the range ignored (200): the file starts over and is right, with no old bytes before it; refused (416): starts over once; a server's error (403, 500): the problem, and what came is kept;
  - a checksum that differs, at once and after going on: `.damaged`, and the part is gone; the next try starts over;
  - too little space before the start: `.noSpace` with nothing asked for; a write that fails for space: the part is gone;
  - Cancel: nothing is left, also after an earlier break;
  - `DownloadProblem` for each error of §5's table.
- **The change:**
  - A data task whose delegate appends to `….part` as the bytes come, in place of `download(from:)`. Tried on 2026-12-26: macOS's resume data asks the address the request was sent on to, and Hugging Face's lives about an hour; the first address, asked for `bytes=<size>-`, works at any time, and `scripts/download-models.sh` does the same. `Accept-Encoding: identity`, or the size of a compressed answer would be wrong for the range. No cache.
  - For each entry: the part's file has the right checksum → next; it has bytes → `Range` from its size; 206 appends, 200 empties it first, 416 deletes it and asks once more.
  - `install(_ jobs:, space:, progress:)`: `progress` gets bytes so far, over all the jobs, at most once per 4 MB and at each file's end, and `checking` while a file over 100 MB is hashed. `space` gives the free bytes of the models' disk (`volumeAvailableCapacityForImportantUsage`), a closure for the tests.
  - `DownloadJob.bytes`: the job's size, known beforehand (`ModelCatalog`, Task 2's table goes in here).
  - What stays after a failure: the part, if it holds bytes and the failure is the network's or the server's; otherwise nothing.
  - `scripts/download-models.sh` stops at a folder's `….part` ("refusing to overwrite partial download"), and the app can now leave one: it deletes it and starts that model over. `install_test.sh` says so.
- `make test`. Commit `Models: a download shows its bytes and goes on after a break`.

### Task 2: Several models in one download, and what follows it (§5)

- **Tests first:**
  - `ModelDownload`: the bytes over all its models as each one finishes; the percent; a model added to a running one; the problem's texts, with and without bytes that came;
  - the sizes in `ModelCatalog` against the models on this Mac, each where it is downloaded (`sizeOnDisk`).
- **The change:**
  - `DownloadItem` moves from the app to `ShepitCore`, with `bytes`.
  - `ModelDownload`: `items` (what is still to come, the running one first), `received`, `total`, `checking`, `problem`. The app's `ModelDownloads` has one, `nil` when nothing runs or stopped, in place of `running`, `progress` and the network's `errors` (an error of Delete… stays with its row).
  - `download(_ items:)`: starts, goes on after a problem, or adds to the one that runs. `cancel()` ends all of it. Apple's assets stay as they are, a download with no size.
  - While it runs, `ProcessInfo.beginActivity(.idleSystemSleepDisabled)`.
  - **After each model** (`onFinished`, in place of `onChange`, which nobody set): the lookups are read again, and if the model is the one dictation uses, or the live draft's while there is one, it is loaded and the status read again at once, not at the next poll.
  - Engines and models: the running model's row has the bar with "640 MB of 1.65 GB", the ones behind it "Waiting"; a problem's text and Continue or Try again on the row where it stopped.
- `make test`. Commit `Models: several downloaded in a row, and loaded when they are here`.

### Task 3: Plain words without a model (§6, but the wizard's button)

- **Tests first:**
  - `ModelHostTests`: `.missing` after a load without the model, also when it was loaded before the model was deleted and unloaded; `.loaded` once it is there and `preload` ran; another error is still `.failed`;
  - `statusLine`: `.missing`, the same while dictation's model downloads ("Downloading the speech model… 40%") and while only another one does; the icon has the problem's mark for `.missing`;
  - Home's hint under Start transcript: Download… above; while it downloads; Apple Speech on an old macOS (as today: there is no Download… for it);
  - the message for ⌥Space: missing, downloading, there; Apple Speech never blocks.
- **The change:** `LoadState.missing`, set in `ensureLoaded` for `EngineError.modelMissing`; `AppSnapshot.download`; `dictationBlocked` asks the disk (`ModelCatalog.isDownloaded`) before the meeting's rule. The sentence itself is built in `ShepitCore`, so it is tested.
- `make test`. Commit `Without a speech model Shepit says so, in place of a program's error`.

### Task 4: The setup as data (§4, §7) and a copy to try it in

- **Tests first** (`SetupTests`):
  - page 1's rows in each state of §4.1 and §5, and their buttons; the blue button: the model, then the microphone, then Accessibility, then Next; a model that downloads doesn't wait for the person;
  - the try-it line: no model, downloading, no microphone, ready; toggle and hold; another hotkey;
  - `opensByItself` in every combination of the file (none, `open`, `closed`, unreadable: as `closed`), a database, a missing model and a microphone never asked for;
  - the language: Ukrainian anywhere in macOS's list, also `uk-UA`; none of it; an empty list;
  - `setupUnfinished`, Home's one row in place of the others with each combination of what is missing, today's rows otherwise; the menu's item in the same cases, in place of its microphone and Accessibility lines; the hint that names the button above;
  - rewritten, as they pin today's rows: in `HomeModelTests` the microphone never asked for and `downloaded = []`; in `MenuModelTests` the same.
- **The change:**
  - `Setup.swift`: `SetupPage` (`dictation`, `calls`, `privacy`, with titles), `SetupModel.build(_ view: AppSnapshot) -> Setup` with the rows as `Setup.Row` (mark, title, detail, bar, button), `opensByItself`, `language(preferred:)`, `FirstSetup` (the file `first-setup` in the data folder: `open`, `closed`).
  - `AppSnapshot`: `missing: [DownloadItem]` (what the jobs need and this Mac lacks, from `HomeModel.missingModels`, which then reads it), `setupUnfinished` (dictation's model missing, or the microphone never asked for).
  - `AppAction`: `openSetup`, `downloadModels`, `cancelDownload`. `Home.Warning.detail`.
  - **`scripts/try.sh --first`:** start as a new person: `--new`, no models, no dictionary, and in `settings.json` only what a tried copy needs (its hotkeys, calls off, the two keys shared with the installed one). With `--check` and without.
  - **Shepit Check downloads only from this Mac:** `try.sh --check` writes `ShepitModelServer` = `http://127.0.0.1:8750` and `NSAllowsLocalNetworking` into the copy's `Info.plist`, and `ModelSources` reads its host from there; without the key, as in every build, it is huggingface.co. The checksums are the pinned ones either way. `tests/model-server.py` serves this Mac's models under Hugging Face's paths, with `--slow`, `--cut <bytes>` and `--damage`.
  - `tests/try_test.sh`: `--first`, and the key is in the check copy only.
- `make test`. Commit `Setup as data: its rows, when it opens, and what Home and the menu say`.

### Task 5: The wizard opens: page 1 (§4, §4.1, §7) (risky)

- **Tests first** (`SetupWindowTests` in `ShepitTests`, as far as a window isn't needed): opening on page 1; Next and Back over the list of pages; Later, Done and closing end it; a section asked for by the menu ends it and shows that section; `Open Shepit` doesn't.
- **The change:**
  - **`MainWindow`:** `WindowModel.setup: Setup?` (nil: the wizard isn't shown) and the page. `MainView` shows `SetupView` in place of the split view. `show(_ section)` with a section ends the wizard first; `.openModels` passes `.settings`, so it does too. `windowWillClose` ends it; quitting closes no window, so the file stays `open`.
  - **`AppHost+Setup`:** `startSetup()` at the end of `start()`: `opensByItself` → the language, if the file has none and it isn't the default; `first-setup` = `open`; the window. `endSetup()`: `closed`, and the login item if the wizard opened by itself. `syncLoginItem()` in `start()` waits while the file is, or becomes, `open`. The databases are looked for before anything opens one.
  - **`SetupView`:** the pages' names, the page in a grouped `Form` at most 560 pt wide, and the bottom buttons outside its scroll. The rows' marks have names for VoiceOver ("Done", "To do", "Needs attention"). `ProblemBanner` on top, as elsewhere.
  - **Page 1:** the line about Shepit, the four rows, the try-it part with `ShortcutField` and a field that takes the cursor when it can be used.
  - **A dictation into Shepit itself** (`AppHost.paste`): Shepit is in front, the dictation began in it (or the setting to go back to the first app is off), and an editable text view has the cursor → the text goes in with `insertText`, with no clipboard and no Accessibility. Otherwise `Paster`, as today.
  - "Set up Shepit" with Open… in Settings → General.
- `make test`. Commit `The first start opens Shepit's setup: model, permissions, a first dictation`.

### Task 6: Calls and Privacy, and the calls' sound (§4.2, §4.3, §8)

- **Tests first:** the one choice for all apps from `callModes` (the same everywhere, different, an app missing), and that setting it writes one key with every app.
- **The change:**
  - Pages 2 and 3 with the controls of Settings: `ChoicePicker` for the calls, `SettingField` for the name, `FolderRow`'s picker, toggles through `SettingsModel.binding`, `setLaunchAtLogin` with its problem text.
  - `askForCallSound()`: a `CallTap` with nobody listening for 2 s. Off while a transcript runs. After it the row says how to check, with Open… to System Settings; a tap that couldn't start says why.
- `make test`. Commit `Setup: calls, what Shepit keeps, and the sound of a call`.

### Task 7: Looked at, then the GATE

- **Auto checks X1–X10** in Shepit Check, with `tests/model-server.py`; the results in the list.
- **The design reviewer** on the pictures: the three pages, page 1 in each state, Home and Settings → General; English and Ukrainian, light and dark, the narrowest and the default window. What Claude advises to fix is fixed.
- **GATE,** the author at the Mac: `scripts/try.sh --first` (X11, X12) and Shepit Check for macOS's prompts (X13, X14).

### Task 8: Docs

- **README:** the first start as it is now; Home, the menu, Settings → General; Troubleshooting's lines about the orange dot and "download the model in Settings"; Privacy: what a download asks. `scripts/install.sh`'s last lines point to Shepit's window.
- **`docs/architecture.md`:** the setup and the downloads. **`docs/future-ideas.md`:** the task leaves "Next" and the Home bug leaves "Known bugs"; what was left open goes to "Left open". The checklists, J11's expected result too, as the microphone's button is now "Finish setting up".
- Commit `Docs: the first-run wizard`.

Then the end of the branch, as `docs/process.md` §5 and §6 say. Every reviewer is asked: the branch changes `app/Sources`, and touches the network, files and permissions.

## Open questions

- None that block. The calls' sound (§8) is settled at the gate.

## Progress

- 2026-12-26: the spec approved; this plan written.
