# Auto test checklist: Shepit

Claude's checks on a running build (`scripts/try.sh --check`), done before the author is asked to look: what needs no call, no voice and no judgement of the look. The author's checks are in `docs/manual-test-checklist.md`. How both fit in the work is in `docs/process.md` (§8).

- **Sections:** one per part, with the part's letter; a number is used once across both lists.
- **Result:** ✅ or ❌ with the date, the commit and what showed it (a screenshot, a file, a log line). Empty means not checked yet. Reading the code is not a check.
- **Can't be done by Claude:** the check moves to the manual list, with why.

## Known bugs

What was fixed in 0.14.1, after the part.

| # | Scenario | Expected | Result |
|---|---|---|---|
| J23 | Settings → Meetings, "Rules by meeting name": a rule of an app that is Off and one of an app that isn't, the window at its narrowest and at its default size, in English and in Ukrainian, Language for each meeting on and off; type a name | The whole name shows and can be typed, with Save beside it; no menu or button is cut off, nor in the apps' rows above; "then" is on one line | ✅ 2026-12-26, 2429f3b, invented rules, all eight cases. Before (0.14.0): ❌, the name had no width left even at 1076 pt |
| J24 | The call panel with Language for each meeting on (`Shepit panel-test`), in English and in Ukrainian, also with Auto-detect picked on the menu | Both buttons show their whole names beside the language menu | ✅ 2026-12-26, b02f2ea (the panel hasn't changed since) |
| J25 | Two rules; type a name in the second without saving; ↑; ↓; then remove the first | The typed name goes with its rule, still with Save, and isn't written to settings.json | ✅ 2026-12-26, 2429f3b; also: Add rule while typing leaves the cursor in the field |
| J26 | Add rule, type a name, Enter, remove the rule, Add rule | The new rule's name is empty, with no Save | ✅ 2026-12-26, 2429f3b |

## First-run wizard

The models come from this Mac in X7 and X8, through a local server.

| # | Scenario | Expected | Result |
|---|---|---|---|
| X1 | First start with nothing: no settings, no models, no data | The wizard opens by itself on page 1; no file but `first-setup` and the language; no request to the network | In part, 2026-12-26, c8ef5cc and f3e5f92: a window opens by itself, only `first-setup` (`open`) is made, `settings.json` isn't touched (macOS here has Ukrainian), no connection is open. The page itself, and the menu bar's menus right after it: not seen yet |
| X2 | Quit in the middle; start. Then Later; start | The wizard is there again; after Later it isn't, and Home has "Finish setting up" | In part, 2026-12-26, c8ef5cc and f3e5f92: quit in the middle, a window opens again; with `closed` none does. The buttons: not yet |
| X3 | A start with a database in the databases folder and no model | No wizard; Home has the one row | In part, 2026-12-26, c8ef5cc and f3e5f92, with `stats.sqlite` and with `meetings.sqlite` in a folder of its own: no window, no `first-setup`. Home's row: not seen yet |
| X4 | All three pages, English and Ukrainian, light and dark, the narrowest and the default window | Everything is whole, nothing cut off, the bottom buttons in sight | In part, 2026-12-26: every page and state drawn off screen by the app's own code (not the running window), all eight cases: whole. In the narrowest window page 1 scrolls to the field that has the cursor |
| X5 | Change each setting in the wizard; look in Settings and in `settings.json` | The same values; nothing written that wasn't changed | |
| X6 | Open it from Settings → General with calls set differently for each app | "Different for each app"; nothing changes until a choice is picked | |
| X7 | Download, with the models served from this Mac: progress, another page, the window closed, the end | Bytes grow; the status and the row follow; at the end the model loads and the error and the orange dot are gone without a restart | |
| X8 | The server stops in the middle; Continue; quit in the middle, start, Download. Then too little space (a small disk image as the copy's models folder); then a damaged file | The three texts of §5; Continue goes on from where it was | |
| X9 | ⌥Space (the copy's hotkey) without a model, and while it downloads | It says so at once, nothing is recorded | |
| X10 | Home without a model, both cases of §6; the menu; the icon's tooltip | Plain words, and the hint names the button on the page | |
| X16 | A new person's launch at login (Shepit Check has an entry of its own in Login Items) | No entry while the wizard is open; one after Done with the switch on; none after Done with it off. Last, `"build/check/Shepit Check.app/Contents/MacOS/Shepit" login-item off`: else the copy starts at every login | |
| X17 | The window on Settings → General, the model and the microphone ready: Open… beside Set up Shepit | The field for trying has the cursor; typing goes into it | |
| X18 | Download with `tests/model-server.py --slow 20`, go to another app until it ends, come back by the Dock | The field for trying has the cursor without a click | |
| X19 | The server stopped with the window closed; open Shepit → Finish setting up | The reason and Continue on the row; one line in the log with what went wrong | |
