# Auto test checklist: Shepit

Claude's checks on a running build (`scripts/try.sh --check`), done before the author is asked to look: what needs no call, no voice and no judgement of the look. The author's checks are in `docs/manual-test-checklist.md`. How both fit in the work is in `docs/process.md` (§8).

- **Sections:** one per part, with the part's letter; a number is used once across both lists.
- **Result:** ✅ or ❌ with the date, the commit and what showed it (a screenshot, a file, a log line). Empty means not checked yet. Reading the code is not a check.
- **Never run Shepit Check's program from a shell** without `DICTATION_HOME`: only `open` gives the copy its own folder. Run directly, also with a command it doesn't know (`help`), it starts as a second Shepit on the author's own data.
- **Can't be done by Claude:** the check moves to the manual list, with why.

## Known bugs

What was fixed after the part: J23–J26 in 0.14.1, J27 in the next version.

| # | Scenario | Expected | Result |
|---|---|---|---|
| J23 | Settings → Meetings, "Rules by meeting name": a rule of an app that is Off and one of an app that isn't, the window at its narrowest and at its default size, in English and in Ukrainian, Language for each meeting on and off; type a name | The whole name shows and can be typed, with Save beside it; no menu or button is cut off, nor in the apps' rows above; "then" is on one line | ✅ 2026-12-26, 2429f3b, invented rules, all eight cases. Before (0.14.0): ❌, the name had no width left even at 1076 pt |
| J24 | The call panel with Language for each meeting on (`Shepit panel-test`), in English and in Ukrainian, also with Auto-detect picked on the menu | Both buttons show their whole names beside the language menu | ✅ 2026-12-28, 28deffa, window captures in both languages and themes |
| J25 | Two rules; type a name in the second without saving; ↑; ↓; then remove the first | The typed name goes with its rule, still with Save, and isn't written to settings.json | ✅ 2026-12-26, 2429f3b; also: Add rule while typing leaves the cursor in the field |
| J26 | Add rule, type a name, Enter, remove the rule, Add rule | The new rule's name is empty, with no Save | ✅ 2026-12-26, 2429f3b |
| J27 | The call panel's main button in every state (`Shepit panel-test light` and `dark`), in English and in Ukrainian, and in each accent colour of Settings → Appearance, with another app in front | It has the accent colour and reads clearly, and the other button is plain; both take a click, the language menu opens, VoiceOver's names are there; the panel isn't key and the app in front stays in front | ✅ 2026-12-28, 28deffa: window captures of every state, and of the offer in all nine colours; the clicks were made inside the test copy, not with a mouse. Before (0.15.0): ❌ in light, white text on an almost white button |

## First-run wizard

The models come from this Mac in X7 and X8, through a local server.

| # | Scenario | Expected | Result |
|---|---|---|---|
| X1 | First start with nothing: no settings, no models, no data | The wizard opens by itself on page 1; no file but `first-setup` and the language; no request to the network | ✅ 2026-12-27, 9de6e22: page 1 opens by itself, only `first-setup` (`open`) is made, `settings.json` isn't touched (macOS here has Ukrainian); no connection was open at f3e5f92. The menu bar's menus right after it: not seen |
| X2 | Quit in the middle; start. Then Later; start | The wizard is there again; after Later it isn't, and Home has "Finish setting up" | ✅ 2026-12-27, 9de6e22: stopped in the middle of a download and started, page 1 is there again; after Later `first-setup` says `closed`, and Home has "Finish setting up" |
| X3 | A start with a database in the databases folder and no model | No wizard; Home has the one row | ✅ 2026-12-27, 9de6e22 for Home's one row; the start with `stats.sqlite` and with `meetings.sqlite` (no window, no `first-setup`): c8ef5cc and f3e5f92 |
| X4 | All three pages, English and Ukrainian, light and dark, the narrowest and the default window | Everything is whole, nothing cut off, the bottom buttons in sight | In part, 2026-12-27, 9de6e22, the running window: English dark and Ukrainian light at 980 points, all three pages; Ukrainian light at the narrowest, page 1. The other cases only drawn off screen, 2026-12-26: whole |
| X5 | Change each setting in the wizard; look in Settings and in `settings.json` | The same values; nothing written that wasn't changed | ✅ 2026-12-27, 9de6e22: language, calls, name, voices, history, statistics, launch at login: only these keys were written, and Settings shows the same (the name and the voices were read in the file only). The hotkey and the notes folder weren't changed |
| X6 | Open it from Settings → General with calls set differently for each app | "Different for each app"; nothing changes until a choice is picked | ✅ 2026-12-27, 9de6e22 |
| X7 | Download, with the models served from this Mac: progress, another page, the window closed, the end | Bytes grow; the status and the row follow; at the end the model loads and the error and the orange dot are gone without a restart | ✅ 2026-12-27, 9de6e22: the percent on Home and the bytes on the row grow; the window closed at 44%, the model came whole and was loaded, and Home says Ready without a restart. The menu bar's icon: not seen |
| X8 | The server stops in the middle; Continue; quit in the middle, start, Download. Then too little space (a small disk image as the copy's models folder); then a damaged file | The three texts of §5; Continue goes on from where it was | ✅ 2026-12-27, 9de6e22: cut at 300 MB, Continue went on from there; stopped at 427 MB and started, Download went on from there. A 60 MB disk: "Not enough space on the disk: 1.65 GB is needed". A damaged file: refused, nothing left. Cancel leaves nothing. No server at all: "The download server doesn't answer" |
| X9 | ⌥Space (the copy's hotkey) without a model, and while it downloads | It says so at once, nothing is recorded | |
| X10 | Home without a model, both cases of §6; the menu; the icon's tooltip | Plain words, and the hint names the button on the page | In part, 2026-12-27, 9de6e22: Home without a model and while it downloads, the hint under Start transcript in both. The menu and the icon's tooltip: not seen |
| X16 | A new person's launch at login (Shepit Check has an entry of its own in Login Items) | No entry while the wizard is open; one after Done with the switch on; none after Done with it off. Last, `DICTATION_HOME="$PWD/build/check/home" "build/check/Shepit Check.app/Contents/MacOS/Shepit" login-item off`: else the copy starts at every login | ✅ 2026-12-27, 9de6e22, by macOS's own log of login items: none in 27 seconds of the open wizard, one with Done, none after Done with the switch off |
| X17 | The window on Settings → General, the model and the microphone ready: Open… beside Set up Shepit | The field for trying has the cursor; typing goes into it | ✅ 2026-12-27, e70ba3e |
| X18 | Download with `tests/model-server.py --slow 20`, go to another app until it ends, come back by the Dock | The field for trying has the cursor without a click | ✅ 2026-12-27, e70ba3e, with `--slow 30`; back by `open`, which does what a click in the Dock does |
| X19 | The server stopped with the window closed; open Shepit → Finish setting up | The reason and Continue on the row; one line in the log with what went wrong | In part, 2026-12-27, 9de6e22: the reason and Continue are on the row (the window was on Home, not closed). The line is in the log, but macOS shows it as `<private>`: `docs/future-ideas.md`, "Left open" |
| X22 | Change beside the hotkey, on the setup's page 1 and in Settings → Hotkeys: Esc; a key alone, then Esc. The cancel key's own field: another key, then Esc | The hotkey stays as it was, and the note about the wrong key goes away; the cancel key becomes Esc again | ✅ 2026-12-27, 3a7965b: in English and Ukrainian, on the setup's page and on the meeting transcript's hotkey; the cancel key in English |
