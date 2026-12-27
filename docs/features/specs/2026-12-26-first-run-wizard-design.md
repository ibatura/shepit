# First-run wizard: design

- **Date:** 2026-12-26
- **Status:** Approved by the author on 2026-12-26. Changed since, while the plan was written and reviewed: a broken download is kept over a restart too (§5); a wizard quit in the middle comes back whatever was made meanwhile (§7.1); a line for a hotkey that does nothing (§4.1); how a missing model is found out (§9).
- **Place in the build order:** "First-run wizard" in `docs/future-ideas.md`, "Next". It also takes "Home shows a program's error when a model is missing" from "Left open" → "Known bugs".
- **Builds on:**
  - the window shell design, `2026-11-13-window-shell-design.md`: one window, Home, a Dock icon only while the window is open;
  - the settings review design, `2026-11-23-settings-review-design.md`: Home as a status page with "Needs attention" (§5), Engines and models (§4);
  - the known bugs design, `2026-12-18-known-bugs-design.md` §7: who asks for the microphone;
  - the visual style, `2026-11-11-visual-style/`: native controls, one accent colour, one main button per view.
- **Drawings:** `2026-12-26-first-run-wizard-drawings.html` in this folder; the last three ("Остаточний вигляд") are the look, the ones before them are how it was chosen.

## 1. Intent

The author, 2026-12-03: a dialog with only the simplest settings Shepit can't work without, so that someone who doesn't know it at all can download it and start using it.

Today such a person opens Shepit and sees nothing: no window, only a new icon in the menu bar with an orange dot. What they have to do is in the README, and the script that does half of it comes only with the source code (§12). This part shows them what is needed, does what Shepit can do itself, and ends with their first dictated text.

## 2. Decided by the author

**Round 1 (2026-12-26), drawn:** (A) step by step in a small window of its own, (B) everything on one page of Shepit's window, without the sidebar (recommended), (C) a card on Home.

- **More than the minimum.** The author: «Так, але дивись, а якщо ми будемо додавати ще потім якісь кроки… це мінімум мені не дуже підходить… Якісь налаштування зразу ж вибирати, щоб воно працювало. Наприклад, чи дозволяти войси, чи дозволяти статистику». So the wizard also asks for the choices a person should make at the start, remembering voices and statistics among them, and it has to take new ones later. They weren't sure the look (B) fits that, so it was drawn again.

**Round 2 (2026-12-26), drawn:** the same rows with more settings, as (D) three pages by topic, Dictation, Calls and Privacy, or (E) one long page.

- **D, three pages by topic** (recommended). A new setting later is one more row on its page.

**Round 3 (2026-12-26), one question at a time:**

- **One more setting: the dictation hotkey** (recommended), changed next to the field for trying it. Not asked: the calls' language, Shepit's own language and theme.
- **One speech model, no choice** (recommended): whisper.cpp large-v3-turbo. The same button also takes the small models for calls. The others stay in Settings.
- **It opens by itself once, then by a button** (recommended): "Finish setting up" on Home while something is missing, and a button in Settings → General at any time.
- **Going on is always possible** (recommended), drawn as "States of the rows": Next and Done always work, the model goes on downloading after the window is closed, what isn't done stays on Home, and a broken download goes on from where it stopped.
- **The calls' sound is asked for in the wizard, by a button** (recommended), though Shepit can't see the answer.

## 3. Goals, non-goals, anti-goals

**Goals**

1. A person with nothing set up gets from the first start to their first dictated text without reading the README.
2. They choose the settings that matter at the start: language, hotkey, calls, name, folder, voices, history, statistics, launch at login. Each has a sensible value already.
3. Nothing is a dead end: a refused permission, no internet, no space and "Later" each say what to do next.
4. Shepit says in plain words that a model is missing, everywhere it shows it.

**Non-goals**

- A choice of models, the calls' language, the interface's language and theme: Settings.
- The App Store build and the built-in manual, tasks of their own. The wizard only has to work for someone who has the app and no checkout, so it names no script and no file.
- A download that goes on while Shepit isn't running.

**Anti-goals**

- No download, and no question from macOS, that the person didn't press a button for.
- No tour of features, no tips, no account.
- Nobody who already uses Shepit sees the wizard by itself, and none of their settings change.

## 4. The wizard

**Where.** In Shepit's own window, without the sidebar: the pages' names on top, the rows under them, Later/Back and Next/Done at the bottom, always in sight. The window's title is "Set up Shepit". The rows are at most 560 pt wide, in the middle; a low window scrolls them.

**The pages' names** can be clicked in any order. One that was left with Next has a tick.

**The buttons.** Page 1: Later and Next. Page 2: Back and Next. Page 3: Back and Done. All of them always work. Later, Done and closing the window end the wizard; Later and Done show Home.

**One blue button on a page:** the first row that waits for the person (Download, then Allow…), or Next when none does.

**Every choice is written to `settings.json` at once,** as in Settings: there is nothing to apply at the end, and a choice made before Later is kept. The controls are those of Settings, so the same setting shows the same thing in both.

### 4.1 Page 1, Dictation

Above the rows, one line for someone who has never seen Shepit: "Shepit types what you say, in any app, and writes down your calls. Everything stays on this Mac."

| Row | What it shows |
|---|---|
| 1 Language you dictate in | The three choices of Settings. Always ticked: it has a value (§7.3) |
| 2 Speech model | §5 |
| 3 Microphone | Never asked: "So Shepit can hear you", Allow… asks macOS. Allowed: ticked. Refused: "Refused. Turn Shepit on in System Settings", Open… goes to that page |
| 4 Accessibility | "To put the text where the cursor is. Without it the text waits on the clipboard", Allow… asks macOS and opens that page. Allowed: ticked, by itself within 2 seconds |

**Try it,** under the rows: "Press ⌥Space, say something, and press it again. It works the same in any app.", the hotkey with its Change (the recorder from Settings, with its warnings about a hotkey that is taken; Esc leaves it as it was), and a text field.

- The sentence names the hotkey as it is set, and in Hold mode says to hold the key and let it go.
- Under it, for a hotkey that does nothing: "Nothing happens? Another app may use these keys: change them here." macOS doesn't tell Shepit about that. What it does tell, that the keys couldn't be taken, is shown in orange, as in Settings → Hotkeys.
- The field takes the cursor when the page opens and everything it needs is there, so the text has somewhere to go.
- While the model is missing or downloading: "You can try it as soon as the model is downloaded", and no field. While the microphone isn't allowed: "You can try it as soon as the microphone is allowed".
- It is a real dictation: the card, the sounds, the dictionary, history and statistics as they are set. A person who doesn't want it kept turns history off on page 3, or deletes it in Dictations.
- **Dictation into Shepit's own window needs no Accessibility:** Shepit puts the text into its own field itself. So the first dictation works whatever the person did with row 4.

### 4.2 Page 2, Calls

| Row | What it does |
|---|---|
| When a call starts | Offer (default), Auto or Off, for Teams, Zoom, Google Meet and Slack together, with what the choice does under it. If the apps differ already (someone opened the wizard again), it shows "Different for each app" and changes nothing until one is picked |
| Your name | As in Settings → Meetings: the macOS account's name until another is typed |
| Folder for notes | As in Settings → Meetings: "On this Mac" by default, Choose… |
| Sound of the call | "So a transcript has the others too, not only you", Allow… (§8) |
| Remember voices | Off. "To name people by their voice in later calls. Voice prints stay on this Mac" |

### 4.3 Page 3, Privacy

| Row | What it does |
|---|---|
| Dictation history | On. "Keeps the text you dictated, so nothing is lost" |
| Statistics | On. "Only numbers: how many words, how many calls" |
| Launch at login | On (§7.4) |

Under the rows: "Everything is kept on this Mac. Shepit uses the internet only when you press Download." And where Shepit goes when the window is closed, as its Dock icon goes with it: "Shepit stays in the menu bar, at the top of the screen. Open Shepit again to see this window."

### 4.4 More pages and rows later

The pages are a list in `ShepitCore`, and a page's rows are its view. A new setting is a row; a new topic is a page, and the names on top, Next, Back and Done follow the list. The narrowest window has room for four or five names in Ukrainian.

## 5. The speech model

**What Download takes:** every model that the settings need and this Mac lacks, in one go: for a new person large-v3-turbo with whisper.cpp's voice detection, then Silero VAD and speaker detection, 1.65 GB together. For someone who chose other engines it is theirs. The row and its size speak of all of it as "Speech model": nobody new needs the names. They stay in Engines and models.

| State | The row says | Button |
|---|---|---|
| Missing | "Turns speech into text on this Mac. 1.65 GB, once" | Download |
| Downloading | A bar and "640 MB of 1.65 GB" | Cancel |
| Checking what came | A full bar and "Checking…" | Cancel |
| Downloaded | Ticked, "Downloaded" | |
| No internet, or the connection was lost | "No internet connection. 640 MB is here already" | Continue |
| The server doesn't answer or answers with an error | "The download server doesn't answer. 640 MB is here already" | Continue |
| Not enough space, found before anything is downloaded, or on the way | "Not enough space on the disk: 1.65 GB is needed" | Try again |
| What came is damaged (its checksum differs) | "The download was damaged" | Try again |
| Anything else | macOS's own words | Try again |
| A build without the models' list (a developer's) | "This build can't download models" | |

- **Progress is in bytes,** for every model, in Engines and models too. Today it counts files, so the big one stands at 0%.
- **Continue goes on from where it stopped,** if the server allows it, and otherwise starts the file over. What came is kept beside the models as `….part`, also when Shepit was quit in the middle: Download then goes on from there. Cancel deletes it, and so does a full disk.
- **A half-done model is never used:** it gets its name only when every file's checksum is right, as today.
- **The download goes on** on another page, on Home, and with the window closed. Quitting Shepit stops it.
- **The Mac doesn't fall asleep by itself** while a model downloads: 1.65 GB is 10–30 minutes, and people walk away. Closing the lid still does it; then Continue.
- **One download at a time,** as today: while one runs from Engines and models, the wizard shows it as its own.
- **When it is finished Shepit loads the model at once,** so Home's status, the menu bar's orange dot and the try-it field are right without a restart or a first failed dictation. This holds for a download from Engines and models too.

## 6. Without a model, elsewhere

**The status** (Home, the menu, the icon's tooltip) in place of `Error: modelMissing("/Users/…`: "The speech model isn't downloaded", and while it downloads "Downloading the speech model… 40%". Other errors stay as they are.

**Home, "Needs attention".**

- **The setup isn't finished:** the dictation model is missing, or macOS was never asked for the microphone. One row says so in place of the rows for the models, the microphone and Accessibility: "Shepit isn't ready yet", under it what is missing in plain words ("The speech model isn't downloaded · The microphone isn't allowed"), and "Finish setting up", which opens the wizard.
- **Otherwise the rows are today's:** a refused microphone, no Accessibility and a missing model for another job each have their own button, one click from the cure.
- While the model downloads, the row says "The speech model is downloading: 40%".

**The hint under Start transcript** names the button that is on the same page: "To start a transcript, download the model: Download… above" or "To start a transcript, finish setting up: the button above". The menu keeps "download the model in Settings", as it has no such button.

**The menu** has "Finish setting up…" in the same case as Home, in place of its lines about the microphone and Accessibility.

**⌥Space without the model** says so at once: "The speech model isn't downloaded yet: open Shepit to finish setting up", or "The speech model is still downloading: 40%". Nothing is recorded. Today it records, and fails afterwards.

## 7. When it opens

### 7.1 By itself, once

At a start, when **all** of these hold:

- it has never opened by itself on this Mac;
- there is no `dictations.sqlite`, `stats.sqlite` or `meetings.sqlite` in the databases folder: nobody has used Shepit here;
- the dictation model is missing, or macOS was never asked for the microphone.

So someone who used `scripts/install.sh`, which downloads the models, still gets it, with the model's row ticked. Someone who updates Shepit doesn't.

A small file in the data folder, `first-setup`, says `open` from the moment it opened by itself and `closed` after Later, Done or closing the window. Quitting in the middle leaves `open`, and then the wizard is there again at the next start, whatever else is true by then: Shepit writes `stats.sqlite` as soon as the model loads, so a database no longer means that someone used it. macOS's own "Quit & Reopen" after a permission would otherwise leave a new person with no window at all.

### 7.2 By a button

"Finish setting up" on Home and in the menu (§6), and "Set up Shepit" with Open… in Settings → General. It opens on page 1, and changes nothing by itself. It shows the settings as they are.

### 7.3 The language chosen beforehand

Only when the wizard opens by itself and `settings.json` has no `language`: Ukrainian if it is among the languages macOS is set to, otherwise English. Today it is Ukrainian for everyone, and English speech then comes out wrong.

### 7.4 Launch at login

At a new person's first start Shepit adds itself to the login items only when the wizard ends, and only if the switch is still on. Today it does so at once, with a notification from macOS, before the person knows what Shepit is.

## 8. The calls' sound

macOS lets a program hear the Mac's sound only after asking, in Shepit's name, when the program first starts to listen; and it has no call that says what the person answered.

- **Allow…** listens for a moment, and drops what it hears: nothing is kept. macOS asks if it never did.
- **Then** the row says "If macOS asked, press Allow there. Shepit can't see the answer: you can check it in System Settings", with Open… to that page. The row is never ticked, and is no reason for "Shepit isn't ready yet".
- **While a transcript runs** the button is off: Shepit is listening already.
- **To be tried on the real app before it is built:** that macOS's question comes up from such a short listen and stays until it is answered. If it doesn't, the row only tells that macOS will ask at the first transcript, and to press Allow then.

## 9. Structure

**`ShepitCore`**, tested without the app:

- `Setup`: the pages; page 1's rows as data (mark, text, button, progress) from `AppSnapshot`, with the blue button; whether the wizard opens by itself; the language chosen beforehand; the `first-setup` file.
- `AppSnapshot` gets the download that runs or failed, and says which models the settings need and this Mac lacks. The status, Home, the menu, the wizard and ⌥Space all ask that one place, the disk, so they can't disagree; what the engine said when it failed to load is for other failures.
- The actions "open the wizard", "download what is missing" and "cancel".
- `HomeModel`, `MenuModel` and `statusLine`: §6.
- `ModelDownloader`: bytes, going on, the errors in plain words; `ModelCatalog`: each model's size.

**The app:** the wizard's view with its pages, shown by `MainView` in place of the sidebar and the section; `AppHost+Setup` for opening, ending and the calls' sound; several downloads one after another in `ModelDownloads`, and what follows a download. `Paster` stays as it is; the paste into Shepit's own field is decided before it.

**`scripts/try.sh`** gets a way to start as a new person does: no models and no language in the settings. The author looks at the gates with it.

**No new key in `settings.json`.**

## 10. Tests and checks

### 10.1 Tests

- **Setup:** each row's states, the blue button, the try-it line for each state and mode; opening by itself in every combination of §7.1, a databases folder elsewhere included; the language; the file's two values, a missing and an unreadable file.
- **Downloader,** with a server made up in memory: bytes grow and never fall back; a cut connection goes on with a range and the file is whole, by a new downloader too; a server that ignores the range or refuses it starts over; no space; a wrong checksum; Cancel leaves nothing.
- **The sizes** match the models on this Mac, where they are downloaded.
- **A dictation into Shepit's own window:** when the text is put in, and when it is pasted as anywhere else.
- **Home and the menu:** the status, the one row and the rows of today, both hints; nobody with everything set up sees a change.
- **Strings:** English and Ukrainian, by `make test`.

### 10.2 Auto checks (Claude, in Shepit Check, invented data)

| # | Scenario | Expected |
|---|---|---|
| X1 | First start with nothing: no settings, no models, no data | The wizard opens by itself on page 1; no file but `first-setup` and the language; no request to the network |
| X2 | Quit in the middle; start. Then Later; start | The wizard is there again; after Later it isn't, and Home has "Finish setting up" |
| X3 | A start with a database in the databases folder and no model | No wizard; Home has the one row |
| X4 | All three pages, English and Ukrainian, light and dark, the narrowest and the default window | Everything is whole, nothing cut off, the bottom buttons in sight |
| X5 | Change each setting in the wizard; look in Settings and in `settings.json` | The same values; nothing written that wasn't changed |
| X6 | Open it from Settings → General with calls set differently for each app | "Different for each app"; nothing changes until a choice is picked |
| X7 | Download, with the models served from this Mac: progress, another page, the window closed, the end | Bytes grow; the status and the row follow; at the end the model loads and the error and the orange dot are gone without a restart |
| X8 | The server stops in the middle; Continue; quit in the middle, start, Download. Then too little space (a small disk image as the copy's models folder); then a damaged file | The three texts of §5; Continue goes on from where it was |
| X9 | ⌥Space (the copy's hotkey) without a model, and while it downloads | It says so at once, nothing is recorded |
| X10 | Home without a model, both cases of §6; the menu; the icon's tooltip | Plain words, and the hint names the button on the page |
| X16 | A new person's launch at login (Shepit Check has an entry of its own in Login Items) | No entry while the wizard is open; one after Done with the switch on; none after Done with it off |

The models come from this Mac in X7 and X8, from a local server with the models already here, so nothing is downloaded from the internet. The address is in Shepit Check's own `Info.plist`, written by `scripts/try.sh --check`; the released app's has none, and every file's checksum is the same pinned one.

### 10.3 Manual checks (the author)

| # | Scenario | Expected |
|---|---|---|
| X11 | The tried build as a new person: the wizard to the first dictated text, by voice | The text is in the field, without the README |
| X12 | Download for real: 1.65 GB from the internet; turn Wi-Fi off in the middle, on again, Continue | It goes on from where it was, and dictation works at once |
| X13 | Allow… for the calls' sound, on a Shepit macOS never asked for | macOS's question comes up; with Allow a transcript has the others' voices |
| X14 | Microphone and Accessibility on a Shepit macOS never asked for; a dictation into the wizard's field with Accessibility still refused | The rows follow by themselves; the refused one leads to System Settings; the text is in the field all the same |
| X15 | The author's own Shepit after the update | No wizard, nothing else changed |

X13 and X14 need a macOS that never asked: Shepit Check, whose permissions are its own, or another user account.

## 11. My calls

Claude's decisions, not asked one by one:

- One blue button on a page, on the first thing to do.
- The line about Shepit on page 1, and the two lines under page 3's switches.
- Dictation into Shepit's own window without Accessibility (§4.1).
- "Shepit isn't ready yet" replaces the separate rows only while the model is missing or the microphone was never asked (§6). With only Accessibility missing Home keeps its own row, whose button is one step shorter.
- Closing the window counts as Later. Quitting doesn't (§7.1).
- The Ukrainian/English choice from macOS's languages (§7.3); the login item only after the wizard (§7.4).
- The name on page 2 is saved when the page is left, not only with Save: a new person won't look for that button.
- The Mac stays awake during a download, and Cancel throws away what came (§5).
- What came of a broken download is kept over a restart (§5). macOS's own way of going on asks the address the first request was sent on to, and Hugging Face's holds for an hour or so; asking the first address again for the rest works at any time.
- "1.65 GB" rather than 1.6: it is the real sum.
- The wizard asks nothing at the end about what wasn't done; Home does.

## 12. The state today (0.14.1)

Read in the code on 2026-12-26; what was also seen on a clean copy (Shepit Check) is marked "seen".

**What a person with only the app meets, in order:**

1. **Opening Shepit shows nothing** (seen: no window, and no file made). It is a menu-bar app and opens no window by itself. The icon can also be hidden behind the notch. It has an orange dot at once, as the dictation model can't load.
2. **It registers itself to start at login** (`launchAtLogin` is on by default); macOS says so in a notification of its own.
3. **⌥Space records without a model.** The first press asks for the microphone and says to try again. The second records, and only after the recording it fails: "Transcription failed: modelMissing("/Users/…")", with the audio kept.
4. **Home** shows "Error: modelMissing("/Users/…" as the dictation's status. "Needs attention" lists the missing models by their technical names, and Download… there opens Settings → Engines and models.
5. **Three separate downloads** there, one at a time, each started by hand: whisper.cpp large-v3-turbo (1.6 GB), Silero VAD (1 MB), pyannote + WeSpeaker (21 MB), in a list of eight models.
6. **The big download shows no progress.** It counts files, not bytes: 0% for all of the 1.6 GB, then 50%, then done.
7. **A broken download starts over** from nothing, with macOS's error text under the row.
8. **After the download nothing reloads.** The status keeps the error, and the orange dot stays, until the next dictation or a restart.
9. **Accessibility** is asked for only from Home or the menu. Without it a dictation ends on the clipboard, and a notice says so.

**What Shepit can't work without:**

| | Dictation | A transcript |
|---|---|---|
| A speech model (turbo by default for all three jobs, 1.6 GB; 1.8 GB of memory) | yes | yes |
| Voice detection, Silero VAD (1 MB) | no | yes |
| Microphone | yes | yes: it asks at Start |
| The language you speak | yes, for anyone who doesn't dictate in Ukrainian: the default is Ukrainian, whatever macOS speaks, and English speech then comes out wrong | no: Auto-detect |

**What only makes it better:**

- **Accessibility:** pastes the text; without it the text is on the clipboard. For calls it reads the meeting's name and the mute button, and without it Meet and Slack calls aren't found.
- **System Audio Recording:** without it a transcript has only your own voice.
- **Speaker detection** (21 MB): without it every other voice stays "Participants".
- **Your name:** already the macOS account's full name; only a transcript shows it.

**What `scripts/install.sh` does that the app alone doesn't:** downloads the three models; writes `settings.json` and `dictionary.json` from `examples/`; prints the three steps left. Without the two files Shepit works on its defaults, and writes each file at the first change. What differs is the meeting hotkey (⌃⌥M is in the example only), an example rule for calls, and the author's example terms.

**Permissions, and whether Shepit can see them:**

| | Asked today | Can Shepit see it is given? |
|---|---|---|
| Microphone | at the first dictation, a transcript's Start, Home, the menu | yes, at once, and also whether it was refused or never asked |
| Accessibility | Home, the menu | yes, at once, with no restart |
| System Audio Recording | by macOS, at the first transcript's Start | no: macOS has no public call for it. Shepit notices only a silent call, after 2 min of your own speech |

**Tried on 2026-12-26 with a local server:** macOS's downloader gives the bytes as they come (`URLSessionTask.progress`), and after a lost connection it goes on from where it stopped (`downloadTaskResumeData`): a 6 MB file cut at 3.2 MB was finished with a `Range` request and matched byte for byte.
