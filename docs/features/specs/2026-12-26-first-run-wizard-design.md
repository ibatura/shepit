# First-run wizard: design

- **Date:** 2026-12-26
- **Status:** first draft; the questions are being asked in rounds.
- **Place in the build order:** "First-run wizard" in `docs/future-ideas.md`, "Next". It also takes "Home shows a program's error when a model is missing" from "Left open" → "Known bugs".
- **Builds on:**
  - the window shell design, `2026-11-13-window-shell-design.md`: one window, Home, a Dock icon only while the window is open;
  - the settings review design, `2026-11-23-settings-review-design.md`: Home as a status page with "Needs attention" (§5), Engines and models (§4);
  - the known bugs design, `2026-12-18-known-bugs-design.md` §7: who asks for the microphone;
  - the visual style, `2026-11-11-visual-style/`: native controls, one accent colour, one main button per view.
- **Drawings:** `2026-12-26-first-run-wizard-drawings.html` in this folder.

## 1. Intent

The author, 2026-12-03: a dialog with only the simplest settings Shepit can't work without, so that someone who doesn't know it at all can download it and start using it.

Today such a person opens Shepit and sees nothing: no window, only a new icon in the menu bar with an orange dot. What they have to do is in the README, and the script that does half of it comes only with the source code (§12). This part shows them what is needed, does what Shepit can do itself, and ends with their first dictated text.

## 2. Decided by the author

**Round 1 (2026-12-26), drawn:** (A) step by step in a small window of its own, (B) everything on one page of Shepit's window, without the sidebar (recommended), (C) a card on Home.

- **More than the minimum.** The author: «Так, але дивись, а якщо ми будемо додавати ще потім якісь кроки… це мінімум мені не дуже підходить… Якісь налаштування зразу ж вибирати, щоб воно працювало. Наприклад, чи дозволяти войси, чи дозволяти статистику». So the wizard also asks for the choices a person should make at the start, remembering voices and statistics among them, and it has to take new ones later. They weren't sure the look (B) fits that, so it was drawn again.

**Round 2 (2026-12-26), drawn:** the same rows with more settings, as (D) three pages by topic, Dictation, Calls and Privacy (recommended), or (E) one long page.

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
