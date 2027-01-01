# Manual acceptance checklist — Shepit

The author's checks: real calls, voice, devices, macOS permissions, and how it looks. One section per part, each check with its number (a letter per part). Claude's own checks are in `docs/auto-test-checklist.md` since 2026-12-26; the parts before that have all of theirs here. How they fit in the work is in `docs/process.md`.

- **Result:** ✅ passed or ❌ failed (note what happened), with the date; empty means not checked yet.
- **Put off:** a check the author leaves for later moves to "Need to test later" at the bottom, with its reason, and keeps its number.
- **End of a branch:** every check of the branch is marked, put off, or removed with the author's OK.
- **Real meetings:** only counts and short fragments are written here.

## Dictation

Date: 2026-10-24  Engine: whisper.cpp large-v3, then large-v3-turbo

| # | Scenario | Expected | Result |
|---|---|---|---|
| N1 | Toggle: ⌥Space, speak 10 s Ukrainian with 2 English terms, ⌥Space (TextEdit) | Panel: the rhombus meter, Listening, the timer and the draft text; then Transcribing…; text pasted; terms in Latin || ✅ |
| N2 | Same with a 30 s dictation; time stop → paste; repeat in the Lua tool with the same model | Shepit ≤ ~6 s and not slower than Lua || ✅ 31 s → 2.77 s (large-v3); same clip Lua server 2.73–2.85 s vs Shepit 2.78–2.88 s |
| N3 | Mode ▸ Hold to talk; hold ⌥Space, speak, release | Text pasted; settings.json now has "mode": "hold" || ✅ |
| N4 | Hold mode: quick tap (< 0.3 s) | Nothing happens || ✅ after recorder fix (was "Nothing recognized": lost start audio) |
| N5 | Esc while recording | "Cancelled", nothing pasted; Esc works normally afterwards in other apps || ✅ |
| N6 | Paste into Terminal, a browser text field, Slack, VS Code | Text appears in each; clipboard restored afterwards || ✅ (⌘V within 1 s still pastes the dictation — restore delay, as in Lua) |
| N7 | Start recording in Slack, switch to TextEdit, stop | Text pasted into Slack || ✅ |
| N8 | Ukrainian keyboard layout active | Hotkeys and paste still work || ✅ |
| N9 | Record 2 s of silence | "Nothing recognized"; no «Дякую за перегляд!» pasted || ✅ |
| N10 | First word of a dictation started right after ⌥Space | Not cut off || ✅ after recorder fix (first audio: built-in 0.17 s, MOMENTUM 4 0.52 s; was 1–3 s) |
| N11 | ⌃⌥D with a word selected → type the right spelling → Add | Rule in dictionary.json; next dictation uses it || ✅ |
| N12 | Recent ▸ click an entry | Full text copied, the Copied notice || ✅ |
| N13 | Engine ▸ whisper.cpp large-v3-turbo (while idle) | settings.json gets "engines"; status "Ready — whisper.cpp large-v3-turbo" || ✅ |
| N14 | Break settings.json (delete a comma), save, open the menu | ⚠ line names the error; dictation still works with the last good settings || ✅ |
| N15 | Remove Shepit from Accessibility, dictate | Notice "Text copied — allow Accessibility…"; text on the clipboard; menu shows the Accessibility line || skipped (would need re-granting Accessibility) |
| N16 | Microphone ▸ pick another device; then unplug/turn off that device mid-recording | Recording continues on the default, or stops and transcribes what it has || ✅ continued on the MacBook mic |
| N17 | Rebuild (`scripts/build-app.sh`) and relaunch | Accessibility and Microphone still granted || ✅ (≈10 rebuilds during the session, permissions kept) |
| N18 | Start the Lua tool again (Hammerspoon ▸ Reload Config) | Within ~2 s Shepit shows "Hotkey taken"; ⌥Space reaches the Lua tool only || skipped — user: the Lua tool will be removed after the switchover |

## Meeting transcripts (phase 3)

Date: ____  Engine: whisper.cpp large-v3-turbo  Headphones: ____

| # | Scenario | Expected | Result |
|---|---|---|---|
| M1 | First Start on this Mac | macOS asks for System Audio Recording; after Allow the call is recorded ||
| M2 | Start → talk and play call audio 1 min → Stop | Note appears at once, fills a few seconds behind; after Stop `[Person N]` labels; menu shows recording / finishing / detecting speakers || ✅
| M3 | Note open in Obsidian during the call | Obsidian shows new lines as they come; an edit in a written line stays || ✅
| M4 | Name dialog: accept the detected name; empty; Cancel | Name in the file name and front matter; no name; Cancel → no file, no session ||
| M5 | ⌥Space dictation during a meeting | Pasted as usual, not slower; that speech is not in the transcript || ✅
| M6 | Switch output (headphones ↔ speakers) mid-call | Call audio continues after ~1 s; note keeps filling; on speakers the call is not repeated under your name (at most a few misheard lines) || ✅
| M7 | Turn off the Bluetooth headphones mid-call | Both streams continue on other devices, or a `⚠ … stopped` line and a notice; nothing hangs ||
| M8 | Quit Shepit mid-call | Asks first; Quit → note ends with `⚠ Recording interrupted at …` (`⚠ Запис перервано о …` before 0.11); no audio left in `$TMPDIR/dictation` || ✅
| M9 | 1-hour call | "phrases waiting" stays low; speaker detection after Stop < 2 min; memory sane ||
| M10 | Copy last meeting transcript | Clipboard has the note without front matter || ✅
| M11 | Rename speakers… in the last note; same name for two Persons | Headers renamed and merged; text untouched || ✅
| M12 | Rename speakers in another note… on an older note | File chooser opens in the meetings folder; renamed || ✅
| M13 | Delete the speaker model (Settings → Meetings), run a meeting | Start works; notice that speakers won't be detected; labels stay `Participants` (`Співрозмовники` before 0.11) || ✅
| M14 | Delete the voice detection model | Start disabled with "(download the model in Settings)"; Download in Settings → Meetings fixes it || ✅
| M15 | Turn System Audio Recording off, run a meeting with 2+ min of your speech | Notice that call audio may not be recorded; your phrases are in the note || — skipped
| M16 | Settings → Meetings: type an invalid file name (`a:b`), then a valid one with `/` | Inline error, nothing saved; valid one shows the example and saves on Enter || ✅
| M17 | Statistics after a meeting | Meetings · hours tile counts it; Words chart stacks meeting words on dictation words || ✅
| M18 | Settings → Meetings → Block dictation during a meeting: on, press ⌥Space while recording; then off | On: no recording, a notice says dictation is off; off: dictation works as in M5 || ✅ 2026-12-02, with P11: its notice never showed until the dictation look's branch |
| M19 | Settings → Meetings → File name: ⌘A, ⌘C, ⌘V, ⌘X, ⌘Z; the same in the meeting-name and Rename dialogs | Each works as in any Mac app || ✅
| M20 | Teams call: Start with the call window open; mute in Teams, speak, unmute, speak | Name dialog shows the meeting name; only the unmuted speech is under your name || ✅ 2026-11-04 Sprint Planning: name found in 1.2 s; muted speech left out; 4 speakers, 3 short lines mislabelled
| M21 | Zoom call, then a Google Meet call (meet.new, then one from Google Calendar): Start each; mute, speak, unmute, speak | Note says Zoom / Meet; the calendar Meet's name is in the dialog; muted speech left out || ✅ 2026-11-06: Zoom recorded as Zoom, no topic (Zoom shows none), mute from "Mute my audio"; Meet name from the tab and the page, mute from «Вимкнути мікрофон»

M22 needs a repeating meeting over weeks: see "Need to test later" at the bottom.

## Call panel

Date: ____

| # | Scenario | Expected | Result |
|---|---|---|---|
| C1 | Start a call in Teams, in Zoom, in Google Meet (Chrome) | In each, one panel within 5 s with the call's name (Zoom: "Zoom call") || ✅ 2026-11-12: Teams, Zoom, Meet; the Teams pre-join title "Meeting join" is ignored since 2026-11-13 (the offer says "Teams call")
| C2 | Press Start transcript | Starts at once, no name dialog; the note has the panel's name || ✅ 2026-11-12: all three apps
| C3 | Leave the panel alone (`callOfferSeconds` 15) | Hides after 15 s; no second panel in this call; Start from the menu works || ✅ 2026-11-12 Teams
| C4 | `callOfferSeconds` 0, start a call | The panel stays until a button is pressed || ✅ 2026-11-12
| C5 | Start automatically on, start a call | Counts down 5 s, then the transcript starts || ✅ 2026-11-12 Teams
| C6 | Start automatically on, press Don't record | Nothing starts; no more panels in this call || ✅ 2026-11-12 Teams
| C7 | Press Not this call, stay in the call 1 min | No second panel || ✅ 2026-11-12 (author; the call was shorter than 1 min)
| C8 | Leave a call with a transcript running | "Call ended" counts down, then the transcript stops; in another call Keep recording leaves it running, with no second stop panel || ✅ 2026-11-12: stopped by itself in all three apps
| C9 | Switch headphones mid-call with a transcript running | No stop panel; the transcript goes on || ✅ 2026-11-12
| C10 | Dictate into another app with no call; then Start on a Teams pre-join screen and close it | No panel for dictation; after closing, the stop panel runs and no note is left || ✅ 2026-11-13: no panel for dictation; Start on the Teams pre-join screen, Cancel 19 s later: Teams released the microphone, "Call ended" counted down and the transcript stopped 15 s after Cancel (`Shepit call-watch`). The note stays when something was said. The run of 2026-11-12 did not repeat
| C11 | Two calls back to back: the second starts while the first transcript is still finishing (detecting speakers) | The second call's offer appears as soon as the first transcript is ready ||
| C12 | An offer: move the pointer onto the panel in its last seconds and keep it there; then click Start transcript; another offer: leave the pointer on it | The countdown stands while the pointer is on the panel; Start starts the transcript; a pointer left there holds the panel 10 s at most | ✅ 2026-12-17 (installed c687a92, a real Google Meet offer) |

## Main window: shell, Home, Settings

Date: ____

| # | Scenario | Expected | Result |
|---|---|---|---|
| W1 | Open the window from the menu (Open Shepit), by Settings… / ⌘,, and by launching Shepit again; move and resize it, pick sections, quit and start Shepit, open again | Open Shepit and a relaunch show the section it had last, Settings… shows Settings; the frame and both section choices are remembered ||
| W2 | Open the window, then close it with the red button and with ⌘W; minimize it and click the Dock icon | Dock icon, ⌘Tab and the Shepit / Edit / Window menu bar only while the window is open; the menu bar answers clicks right away; a minimized window comes back; dictation works after closing || 2026-11-13 in part: the Dock icon shows while the window is open (the generic icon: Shepit has none yet); the menu bar, ⌘W and a minimized window not reported
| W3 | With the window in front, dictate; then dictate with the cursor in a text field of the window | The text is pasted where the cursor is, or is on the clipboard with a notice; write down what happens || ✅ 2026-11-13: with the window in front the text is pasted where the cursor is, in the window's field too
| W4 | Watch Home → Status through a dictation and through Reload model | Recording → Transcribing → Ready; Loading… while the model reloads ||
| W5 | Change Mode, Language and Microphone on Home; then edit `mode` in `settings.json` by hand | Settings → Hotkeys / General / Dictation and the file show the change; the hand edit shows on Home within a few seconds ||
| W6 | Change each of the three engines on Home; open a picker while dictating and while a transcript runs | The engine changes for that job; the picker of a running job is off; Mode, Language and Microphone are off while their job runs ||
| W7 | Join a real call with the window open; press Not this call on the panel; press Start transcript on Home; Stop | Home shows the call's name and app; Start uses that name with no dialog; the recording card and the red Stop appear; after Stop the row says finishing, then "No call right now" or the call again || 2026-11-13 in part: Start on a Teams call; the recording card shows the timer and "Teams"; Not this call and Stop not reported
| W8 | Dictate a short and a very long text with Home open; press Copy; press All dictations | Both appear at the top within a few seconds; the long one is cut to two lines; Copy gives the whole text; All dictations opens the placeholder with Open history file ||
| W9 | Settings → Appearance: each theme and a few accent colours, without restarting Shepit; `Shepit panel-test`; open a dialog (Clear history…) | The window, the call panel and the dialog follow the theme and the colour || 2026-11-13 in part: the accent colour changes at once (it needed a restart before commit 8d46025); the theme, the call panel and a dialog not reported
| W10 | Settings → Hotkeys: record a meeting hotkey; press it with no meeting, during one, and right after Stop; try to record the dictation hotkey's keys; Remove | Starts as the menu's Start; stops; "Transcript is finishing"; the clash is refused inline; after Remove the key is gone from `settings.json` and the shortcut does nothing ||
| W11 | With the window open behind another app: Open Shepit from the 🎙 menu, then ⌘O in the open menu | The window comes to the front and takes typing, with no click on the Dock icon ||

2026-11-14: after the review fixes the author clicked through the window on the installed app and found it working; the rows above were not checked one by one.

## Main window: Meetings

Date: 2026-11-16

Design: `docs/features/specs/2026-11-14-meetings-design.md`. M10–M12 above tested menu items that this part replaced.

| # | Scenario | Expected | Result |
|---|---|---|---|
| L1 | A real call: start a transcript, open Meetings while it records, mute and unmute in the call app; Stop | The running meeting is first in the list with a red dot; time, words, phrases waiting and "Your microphone" follow; entries appear and the list follows them unless scrolled up; finishing, detecting speakers, then the meeting with its people stays chosen || ✅ 2026-11-16
| L2 | Name two people; look at the note in Obsidian; in another meeting type «Іван» in a name field | Only the `[name] time` lines of those people changed; text and front matter untouched; while typing, a list opens with the matching names, «Іван» finds «Ivan Batura» || ✅ 2026-11-16
| L3 | Type the name another person has; Cancel, then again and Merge; Merge into; Reset people… | The merge question; Cancel keeps both; Merge and Merge into give all lines to one person; Reset brings every line back and keeps the names || ❌ 2026-11-16: after Cancel the picked name stayed in the field and was saved again on the next focus change (a second question); fixed in the next commit, to check again
| L11 | Name people on the "Transcript ready" panel; the recording card during a transcript | The window opens on that meeting; the card opens the running one || ✅ 2026-11-16
| L12 | Quit Shepit during a transcript, start it again | The meeting is in the list; the note ends with "Recording interrupted" ("Запис перервано" before 0.11) || ✅ 2026-11-16
| L13 | Open the 🎙 menu | No Copy last meeting transcript, Rename speakers or Open meetings folder; Start / Stop meeting transcript is there ||
| L14 | Reveal in Finder and Copy path from a meeting's right-click menu and its ⋯ menu; the same on a meeting whose note is not found | Finder shows the note's folder with the file selected; the path is on the clipboard with the Copied notice; Reveal in Finder is off for a note not found ||
| L15 | In a finished meeting, click two people (initials, share or an empty spot), then Only highlighted people; click one of them again | Both people's lines are highlighted, each in their colour; the checkbox leaves only their lines; a second click turns one off; the name field still edits on a click ||
| L16 | Click a line → Delete line; in a person's ⋯ → Delete all their lines…, Cancel, then Delete | The line leaves the note at once (Open note); the question says how many lines; after Delete the person leaves People and their lines leave the note; the other lines of the same second can still be given ||

L4–L10 are checked in everyday use: see "Need to test later" at the bottom.

## Main window: Dictations and Dictionary

Date: 2026-11-16

Design: `docs/features/specs/2026-11-16-dictations-dictionary-design.md`.

| # | Scenario | Expected | Result |
|---|---|---|---|
| D1 | Dictate into three apps; open Dictations and Home | The entries are at the top of Dictations with their app and word count; Home shows the app; a dictation made while the section is open appears at the top ||
| D2 | A long dictation: click it, click again; Copy | Two lines with "…"; the click opens the whole text and closes it; Copy takes the whole text with the Copied notice ||
| D3 | A test home with a few thousand entries (`DICTATION_HOME`, the installed Shepit quit): every period under Show; scroll to the end and back | Each period lists only its entries, Last month by default; the list loads as it scrolls, with no jump; the period is remembered after a relaunch || ✅ 2026-11-16 (scrolling through All history is slower; the author's design remarks are under "Minor ideas" in `docs/future-ideas.md`)
| D4 | Right-click → Delete… on one entry; Cancel, then Delete | It asks first; Cancel keeps it; after Delete the entry is gone from Dictations, Home and Recent ||
| D5 | Clear history…; `historyDays` 1 and a relaunch; `saveHistory` off and a dictation | Clear asks first and empties the list; the relaunch drops entries older than a day; with history off nothing is written and the section says "History is off" ||
| D6 | Terms: + add, × on hover, drag a chip onto another | `dictionary.json` has the term at the end, without the removed one, and in the new order; terms past the limit are dimmed ||
| D7 | Replace: change a rule and press Enter; change one and click away; give a rule the heard phrase another has; − on a rule; add one in the last row | Both changes are saved; the duplicate is refused (the reason in the banner) and the row shows the old rule; the removed rule is gone; the new one is sorted in | Superseded by Y2 (2026-12-04): a rule is edited in its row, with Save |
| D8 | Drop phrases: + add and ×; Add word in the window; ⌃⌥D on a selected word in another app | The file follows; Add word opens the dialog with nothing selected; the section shows the new term and rule at once ||
| D9 | Edit `dictionary.json` by hand with the window open on Dictionary | The section shows the edit within a few seconds ||

## Main window: Statistics

Date: 2026-11-17

Design: `docs/features/specs/2026-11-17-statistics-design.md`.

| # | Scenario | Expected | Result |
|---|---|---|---|
| S1 | Overview on a real history, Last 7 days; hover a bar; dictate in another app with the window open beside it | Dictations, words, meetings and hours, time saved, each with ▲ / ▼ and a percent; the bars add up to the words; the tooltip gives a day's dictation and meeting words; the new dictation is counted at once ||
| S2 | Every period in the menu; Custom… over a few days and over one day; relaunch Shepit | Words per hour for Today and one day, per day up to Last month, per week up to 6 months, per month beyond; the menu reads "12 Nov – 16 Nov 2026" or "16 Nov 2026"; the end can't be before the start or after today; the view and the period are the same after the relaunch ||
| S3 | Dictation view, with an Auto-detect dictation in both languages | The speed table and a line per engine (points only where an engine had 3 dictations); Pasted into, the heatmap, Languages with "Ukrainian + English", Dictionary, Failures with their counts ||
| S4 | A meeting in Teams and one in Google Meet, then Meetings | Both under their app in By app, older meetings under Unknown; tiles, Length and Speaker detection follow ||
| S5 | Call offers: start one from the panel, press Not this call on one, let one hide | Call offers counts each under its outcome and app ||
| S6 | Collect statistics off; dictate once | "Statistics are off" with its button in every view, the old numbers under it; the dictation isn't counted ||
| S7 | Clear statistics…, then open each view | Every view is empty; `stats.sqlite` stays deleted while Statistics is only looked at ||
| S8 | Light and dark; a narrow and a wide window | Tiles, charts, legends and tooltips readable; nothing cut off ||

## Main window: Voices and People

Date: 2026-11-18

Design: `docs/features/specs/2026-11-17-voices-design.md`. On real calls; samples are counted read-only (`sqlite3 -readonly ~/.local/share/dictation/meetings.sqlite "SELECT count(*) FROM samples WHERE meeting = …"`), and only counts are reported.

| # | Scenario | Expected | Result |
|---|---|---|---|
| V2 | Remember voices on (People); a meeting with two remote people where you mute and unmute a few times and speak first after some minutes; name both in Meetings | People lists them with the waveform and "Saved from 1 meeting"; You says "Saved from 1 meeting, from your microphone" | ✅ 2026-11-20: the voice lines in People; nobody has 1–2 samples, so none says "too little speech to recognise yet" |
| V3 | A second meeting with one of them | After Stop the person has the name on their own, "recognised by voice" under it in Meetings, the name in the note's headers; the Transcript ready panel says "1 recognised" | 2026-11-20: one person named by voice, and rightly (the Teams transcript gives their lines to the speaker with that name); "recognised by voice" under the name. The panel cut "1 recognised" off after a 48-character name: the name goes last since then; the author sees it in everyday use (2026-11-20) |
| V4 | `voices-check`; give a recognised line to someone else, then Reset people…; `voices-check` again | The line goes to the other person and back; the counts after Reset are the same as before | ✅ 2026-11-20: a recognised line given away and back with Reset people…; voices-check the same before and after (1244 samples; at 0.70: 11 recognised, 0 wrong, 2 missed); the names stayed |
| V5 | People → Merge into: a person into another named in older meetings | It asks first; every meeting of the first goes to the second, the older notes get the kept name; the first leaves People and the second is chosen | ✅ 2026-11-20: a person named by a short name in one meeting, merged into the full name; 15 persons after, no two with one name, none without a meeting |
| V6 | People: rename a person (click the name or ✎, type, Save); then type the name another person has | Every meeting and note of the person follows; the taken name asks Merge, Keep both or Cancel; Keep both lists two people with one name | ✅ 2026-11-20: rename and Keep both, then names back; no test name or doubled name left; the notes have each name as often as the store has the lines (22 person–meeting pairs) |
| V7 | A person with a saved voice who is an unnamed `Person N` in another recent meeting: May also be in → Show…, uncheck one, Name them | The checked meetings get the name, in their notes too; the unchecked one is not suggested again | ✅ 2026-11-20: one meeting suggested (0.93 alike, 0.5 ahead) and named: 43 lines in the store and the note, no old label left. Unchecking one not tried: only one was suggested |
| V9 | A call on speakers, not headphones, with Remember voices on | Your voice heard through the call is not left as a `Person N`: it is merged into you | Passed on 2026-11-20 with nothing to merge: a 60-minute Teams call on headphones, then speakers, then headphones. No call line was more than 0.33 like the author's print (0.7 merges), so their voice didn't come back through the call and no Person N held it; 1 of the 122 microphone lines with a sample was unlike them (below 0.5). The merge into you itself is covered by tests only |
| V10 | People: Who talked how much for Last month and other periods; a person's meetings; a click on one; relaunch Shepit | Meetings, talk time, words and share follow the period, and so does the list of meetings ("No meetings in this period" when empty); older meetings show words and "–" for talk time; the click opens the meeting in Meetings; the period and the person are the same after the relaunch | ✅ 2026-11-20 |

V1 and V8 are checked in everyday use: see "Need to test later" at the bottom.

## Main window: Import names

Date: 2026-11-20

Design: `docs/features/specs/2026-11-20-import-names-design.md`, and for Meet (I11–I14, 2026-12-03) `docs/features/specs/2026-12-03-meet-import-names-design.md`. With the `.vtt` files Teams or Zoom saved, and the `.txt` Meet Caption Saver saved, of real calls; on the author's meetings only counts are reported.

| # | Scenario | Expected | Result |
|---|---|---|---|
| I1 | Meetings → a meeting with its Teams `.vtt` → Import names… → the file → Apply names | The suggested names are who spoke (check a few lines); the note's headers get them | ✅ 2026-11-20: "everything works", the author on the installed app |
| I2 | Import names… with a `.vtt` of another meeting, of the same team too | "This transcript doesn't line up with this meeting." | ✅ 2026-11-21 |
| I4 | A meeting where speaker detection split one voice into two `Person N` | The merge is offered, ticked, and done | |
| I5 | A person named differently from the file | Unticked; tick it, Apply names: the name changes | Replaced by I15 (2026-12-04) |
| I6 | A name someone already has from another meeting | People shows one person with both meetings | 2026-11-21, read-only: no name is held by two people in People (16 names); the 29 Oct meeting has no names applied yet, so the check waits for that |
| I8 | After an import | The file's path and text are in no database, setting or log | ✅ 2026-11-21, read-only: no `.vtt` name and no `Downloads/` path in the three databases, `meeting-names.json`, `dictionary.json`, `settings.json`, Shepit's preferences, the 60 meeting notes or Shepit's log of the last 2 days. ✅ 2026-12-03 for a Meet `.txt` (I11–I13), the same places, the 102 notes and Shepit's log of the last hour |
| I9 | Type a name in the sheet and click Apply names at once | The name is saved | ✅ 2026-11-20 |
| I10 | Hover over Import names… (Shepit's window active) | A hint says what it is for, after a quarter of a second | ✅ 2026-11-21, after hints were made to show at 0.25 s (macOS's delay was too slow) |
| I11 | Meetings → the Meet meeting of the author's sample → Import names… → its Meet Caption Saver `.txt` → Apply names | Five names suggested, "the file starts" about 15 minutes into the meeting; the names are who spoke (check a few lines); the note's headers get them | ✅ 2026-12-03: "everything works", the author on the installed app (`64de8a9`); afterwards all 5 people of the meeting belong to a named person (1 before, by voice) |
| I12 | Import names… with the same `.txt` on another meeting of that day | "This transcript doesn't line up with this meeting." | ✅ 2026-12-03 |
| I13 | Import names… with a `.txt` that isn't a transcript | "Shepit reads the .vtt that Teams and Zoom save and the .txt that Meet Caption Saver saves; this file is neither." | ✅ 2026-12-03 |
| I15 | Name one person wrongly on purpose (in the window), then Import names… with the meeting's file | Their row: the wrong name → the file's name, unticked, and "Named … here; the file says …". Tick it, Apply names: People shows the meeting under the file's name | ✅ 2026-12-04: "everything works, all good", the author on 029d7c1 |
| I16 | Give two people two names, where the file calls them one speaker, then Import names… | "Merge … into …: both are … in the file (N s)", unticked; ticked, Apply names merges them | ✅ 2026-12-04: "everything works, all good", the author on 029d7c1 |
| I17 | Import names… on a meeting already named as its file says | Every matched row reads "matches the file"; Apply names stays off | ✅ 2026-12-04: "everything works, all good", the author on 029d7c1 |

I14, at a Meet call where the author speaks, is in "Need to test later".

I3 and I7, with Zoom's files, are put off: see "Need to test later" at the bottom.

## Main window: Back and forward

Date: 2026-11-22

Design: `docs/features/specs/2026-11-22-back-forward-design.md`.

| # | Scenario | Expected | Result |
|---|---|---|---|
| B1 | People → a person → Open in Meetings on one of their meetings → ‹ | People with that person chosen | ✅ 2026-11-22: "it all works", the author on the installed app |
| B2 | Then › | The meeting again | ✅ 2026-11-22 |
| B3 | B1–B2 with ⌘[ and ⌘], also with the focus in the meetings list and in a name field | The same | ✅ 2026-11-22 (the name field not confirmed on its own) |
| B4 | Hover over each arrow | A hint names where it goes ("Back to People: …") | ✅ 2026-11-22 |
| B5 | Remove a meeting from the list, then go back past it | It is skipped | |
| B6 | Merge a person into another, then go back | The merged one is skipped | |
| B7 | Close the window and open it again from the 🎙 menu; then quit and launch Shepit | The arrows still work; after the launch both are greyed | |
| B8 | In Meetings, 🎙 → Settings… → ‹ | Meetings again | |
| B9 | Click the recording card, go elsewhere; after Stop, ‹ | The finished meeting, not an empty Meetings | |
| B10 | Choose a section in the list; the sidebar button, then ⌃⌘S | Icons only, each name as a hint, a click opens the section; back to the full sidebar; the chosen section keeps its colour both ways | ✅ 2026-11-22: the look "fits", after the full sidebar went back to macOS's own; the colour was lost; after the fix (b25e5e3) it keeps it |
| B11 | Collapse the sidebar, quit and launch Shepit | Still collapsed | |
| B12 | During a recording, collapsed | A red dot; its hint has the time and name; a click opens the running transcript | |
| B13 | The arrows next to the sidebar button, left of the section's name | The author keeps the place | ✅ 2026-11-22 |

## Main window: Settings review

Date: 2026-11-23

Design: `docs/features/specs/2026-11-23-settings-review-design.md`. R6–R8 change no file of the author's: R6 and R7 are real calls with the Calls part set in the window, R8 reads a copy of an old `settings.json` in a test folder.

| # | Scenario | Expected | Result |
|---|---|---|---|
| R1 | Go through the seven Settings pages | Each starts with its line; every setting of the old pages is on one of them | ✅ 2026-11-23 |
| R2 | Quit with the old Overlay or Calls page chosen (from 0.3.0), open Settings | Dictation or Meetings opens | ✅ 2026-11-23 |
| R3 | Engines and models | One line per job; Voice and Speaker detection chosen with the jobs; the models by kind, each with what it is for, "Used for: …" or "Not used: can be deleted"; Unload when idle is a menu | ✅ 2026-11-23, after the author's remarks (16a7d70) |
| R4 | Home with a model a job needs deleted, and with recent meetings; click one | Needs attention names the model, Download… opens Engines and models; Recent meetings lists 10 with app and length, a click opens the meeting | ✅ 2026-11-23 |
| R5 | The 🎙 menu, with and without a meeting; both language submenus | Groups for problems, Meeting, Dictation and Shepit; each language submenu changes only its own language, greyed while its recording runs | ✅ 2026-11-23 |
| R6 | A Teams call with Teams on Offer; then a rule "contains <its name>, then Off"; then the rule's Off changed to Auto | The offer panel with the name; then no panel, Home still shows the call with Start; then the countdown and a transcript | |
| R8 | A copy of a 0.3.0 `settings.json` with `callOffer`, `callAutoStart` and `callApps` in a test folder, read by a test build | Calls shows the same behaviour as before; nothing is written until a change in Calls, which writes `callModes` and removes the three keys | |
| R9 | The period menu in Dictations, Statistics and People: a preset, then Custom…; reopen the window | Same menu on the right in each; Custom… shows only those days; each section keeps its own period | ✅ 2026-11-23 |
| R10 | Google Meet in Chrome, Meet on Offer, a real call | The offer panel with the call's name (Task 9) | ✅ 2026-11-23: the offer came, Start worked, no stop while muted; the panel now comes in finished (7577aac) |
| R11 | Settings controls: change a text field (Your name, a folder, a rule) with Save, Enter and Esc; the number menus; rules' ↑ ↓; the → icons on Recognition and Voice and speaker detection; Clear history… and Clear statistics…; Add word | Bordered fields saved only with Save or Enter, Esc puts the text back; menus instead of − +; Max recording length in seconds; the arrows reorder rules; each → opens Engines and models; both Clear… ask in a sheet; the Add word dialog in English | ✅ 2026-11-23 |

R7, with Zoom set to Off, is put off: see "Need to test later" at the bottom.

## Query plans

Date: 2026-11-24

Design: `docs/features/specs/2026-11-24-query-plans-design.md`. Q1 reads the author's `meetings.sqlite` with `sqlite3 -readonly`, and only its version and index names.

| # | Scenario | Expected | Result |
|---|---|---|---|
| Q1 | Install; launch Shepit; read `meetings.sqlite`'s version and indexes | Version 3; `meetings_start` and `people_person` beside the five key indexes | ✅ 2026-11-24: 0.4.1 (cb9910f), version 3 with both indexes; the row counts are the same as before the install |
| Q2 | Home's recent meetings; Meetings; People: a person, Who talked how much, Delete voice… on someone | Everything as before | ✅ 2026-11-24 (the author) |
| Q3 | With Remember voices on, choose a person with unnamed voices like theirs in People; after the next meeting is listed, dictate by hotkey at once | May also be in shows a moment after the choice; the dictation starts at once | ✅ 2026-11-24 (the author); again ✅ 2026-11-25 on a3682cb, May also be in read in one step |

## Version

Date: 2026-11-21

| # | Scenario | Expected | Result |
|---|---|---|---|
| A1 | Install; 🎙 → About Shepit (and Shepit → About Shepit while the window is open) | macOS's About panel: Shepit, "Version 0.2.0 (…)" with the commit `git rev-parse --short HEAD` gives | ✅ 2026-11-21: "Version 0.2.0 (7ea3925)", the installed Info.plist says the same |
| A2 | The same after version 0.3.0 is installed | "Version 0.3.0 (…)" | |
| A3 | The same after version 0.4.0 is installed | "Version 0.4.0 (…)" | |

## App icon and menu bar

Date: 2026-11-26

Design: `docs/features/specs/2026-11-25-icon-and-name-design.md` §5, §6 and §9.

| # | Scenario | Expected | Result |
|---|---|---|---|
| G1 | Install; Finder (`~/Applications`), About Shepit, Spotlight, and the Dock and ⌘Tab with the window open | The icon fills macOS's shape, with no white square | ✅ 2026-11-26 (the author) on c1735d2, with H1. B2, the first icon, looked dated here (spec §5, round 5) |
| G2 | System Settings → Appearance → Icon & widget style: Dark, Clear, Tinted | The rhombus reads in each | ✅ 2026-11-26 (the author) |
| G3 | Privacy & Security → Accessibility and Microphone; then a dictation | Shepit with its icon in the lists; the dictation pastes | ✅ 2026-11-26 (the author) |
| G4 | The menu bar: ready, recording, transcribing, a meeting transcript, a dictation during one; a hotkey another app holds (Settings → Hotkeys), then set back; Shepit's theme against the system's; the menu open | The rhombus: plain when ready, red recording, faded transcribing; an orange dot for the problem; a red dot before it during a meeting; it follows the menu bar, not Shepit's theme | ✅ 2026-11-26 (the author); before the install, the eight icons with `Shepit menubar-test` |
| G5 | The tooltip of the menu bar icon; VoiceOver on it | Both say "Shepit:" and the status line; with a taken hotkey or a meeting transcript, also that | ✅ 2026-11-26: both "Shepit: Ready — whisper.cpp large-v3-turbo", read with the accessibility API. The hotkey and meeting parts, added after the end-of-branch review, are checked by `MenuModelTests` |

G6, macOS 14 and 15, needs another Mac: see "Need to test later" at the bottom.

## Dictation panel's look

Date: 2026-12-01

Design: `docs/features/specs/2026-12-01-dictation-look-design.md` §4–§7 and §9. Before the install, every state was seen with `Shepit overlay-test`.

| # | Scenario | Expected | Result |
|---|---|---|---|
| P1 | Style Card: a dictation with the live draft, in light and in dark | A card on the system material: the red rhombus moving, "Listening" and the time; the draft's newest words on up to two lines; "Transcribing…" with a grey wave and the time stopped; "Done" with a checkmark and the text's end, for 1 s | ✅ 2026-12-02 |
| P2 | Style Minimal: the same dictation; then Timer off | A capsule: the red rhombus and the time, the grey wave, a checkmark; no draft. With Timer off, only the rhombus | ✅ 2026-12-02 |
| P3 | The meter: silence, speech, a loud word | Still and small when silent, swelling with the voice, the whole rhombus when loud | ✅ 2026-12-02 |
| P4 | Minimal: a dictation, then `stats.sqlite`'s newest dictation (read-only); then Card and a dictation | 0 preview requests under Minimal; the draft back under Card | ✅ 2026-12-02, read-only: three dictations of 5–7 s under Minimal with 0 preview requests; those under Card with 1–4, and 18 in a 37 s one |
| P5 | Position Bottom, Top and Center; a full-screen app; the active window on the second screen | The panel in its place on the screen with the active window, over the full-screen app | ✅ 2026-12-02 |
| P6 | Accessibility: Reduce transparency, Increase contrast, Reduce motion | The card stays readable; with Reduce motion no fade-in and a still grey rhombus while transcribing | ✅ 2026-12-02 |
| P7 | Notices: Copy last dictation, Reload settings, Add word, a meeting transcript started, an error; in both styles; then Show panel off | Each in the card with its symbol and no emoji; with Show panel off, the notices still show | ✅ 2026-12-02 |
| P8 | A dictation into a text field with the panel over it; a click where the panel is | The text pastes where you dictated; the click lands on what is under the panel | ✅ 2026-12-02 |
| P9 | Settings → Dictation → Panel: Preview in each style | The card, or the capsule, then Done | ✅ 2026-12-02 |
| P10 | The author's own `settings.json` (old look keys, defaults) after the install | Shepit starts with no settings error, and Settings shows the one Panel part | ✅ 2026-12-02 |
| P11 | Block dictation on during a meeting transcript, then ⌥Space; a USB microphone unplugged mid-dictation | "Dictation is off while a meeting is recording"; "Microphone disconnected" over "Transcribing…", then the text | ✅ 2026-12-02 |
| P12 | ⌥Space and 2 s of silence; then a dictation, and Copy last dictation from the 🎙 menu while speaking; in both styles | "Nothing recognized", then the panel hides; the Copied notice over the recording, then back to Listening (or the capsule) and the dictation goes on | ✅ 2026-12-02 |
| P13 | Settings → Dictation → Microphone set to a USB microphone or AirPods, which are then disconnected; a dictation in each style; then with Show panel off | "Microphone … not found — using the system default" over the recording for a moment, then Listening (or the capsule) and the dictation goes on; with Show panel off, the notice alone | ✅ 2026-12-03 |

## Main window: Dictations section's look

Date: 2026-12-03

Design: `docs/features/specs/2026-12-03-dictations-look-design.md` §4–§7 and §9. The look (Task 2) and search (Task 5) were first seen with the author on a debug build with a test home of 5000 dictations.

| # | Scenario | Expected | Result |
|---|---|---|---|
| K1 | Dictations on the author's own history, in light and in dark | Drawing A: each day a rounded group under its title, each row the app's icon, two lines of text, "Slack · 7 words", the time and Copy; a click opens the whole text | ✅ 2026-12-03 |
| K2 | The day titles | Today in the accent colour, Yesterday, then dates with the weekday, "13 November (Friday)", and the year when it isn't this one; each with its count and words | ✅ 2026-12-03 |
| K3 | Search: a Cyrillic word typed in another case, a word after an apostrophe (’ ʼ '), a phrase | Found as typed regardless of case, every find pale yellow, the current one orange, readable in dark too; "No dictations with …" when nothing is found | ✅ 2026-12-03, test home: "everything works" |
| K4 | "3 of 24": ↑ ↓, Return and Shift-Return, ⌘G and ⇧⌘G; ⌘F, Esc and the clear button; Search all history; another section and back | Steps through the finds and wraps, the list scrolls to the current one; ⌘F goes to the field, Esc and ✕ bring the list back; Search all history searches the whole history; leaving the section clears the search | ✅ 2026-12-03, test home: "everything works" |
| K5 | A dictation with the window closed; one with Meetings shown; one with Dictations shown; one while searching for a word it has | Each is in the list at once, or when Dictations is shown again: on top under Today; while searching, on top with its finds and "of N" one higher | ✅ 2026-12-03 |
| K6 | Copy and Delete… on a row (right click) | Copy puts the text on the clipboard; after Delete… the row leaves the list and the day's count drops | ✅ 2026-12-03; the author: Delete only on a right click wasn't clear, so a trash icon now follows Copy |
| K7 | Meetings on a weekday | Today and Yesterday with the time only, This week and Last week with the weekday, then months; Today's title in the accent colour | ✅ 2026-12-03 |
| K8 | Test home: a dictation with no app, and one whose app isn't on this Mac; the trash icon after Copy | A grey square with a microphone instead of the icon; the trash icon asks, then the row leaves the list | ✅ 2026-12-03, test home |
| K9 | Test home, 5000 dictations: All history scrolled to the end, then a dictation | It pastes without a wait and is on top of the list | ✅ 2026-12-03, test home |

## Main window: Transcript format

Date: 2026-12-04

Design: `docs/features/specs/2026-12-03-transcript-format-design.md` §4 (time, T1–T6), §5 (paragraphs, T7–T12).

T1–T6 are put off: see "Transcript format: the time" in "Need to test later".

| # | Scenario | Expected | Result |
|---|---|---|---|
| T7 | A finished meeting with Join lines on (under the people, beside Reset people since 2026-12-04; "Paragraphs" until 2026-12-04) | One person's neighbouring lines read as one paragraph under one name and time; a new one starts after another person, a pause over 3 s, or a minute | ✅ 2026-12-04: "everything works, all good", the author on 029d7c1 |
| T8 | Click a paragraph of several lines; then untick Join lines, give one of its lines to someone else, and tick it again | The paragraph is shaded and a hint says to untick Join lines; nothing is given. Unticked, the line is given as before; ticked again, it stands alone, and in the note only that line's header changed | ✅ 2026-12-04, as changed after the author's remark that day (giving one line out of a paragraph "is somehow wrong"): "everything works", the author on 029d7c1 |
| T9 | Untick Join lines; quit Shepit and open it again | Every line on its own, as before; the choice is kept | ✅ 2026-12-04: "everything works, all good", the author on 029d7c1 |
| T10 | Copy with Join lines on, then off; paste into a text editor | On: each paragraph under its first header, its texts joined; off: the note as before. The note itself is unchanged | ✅ 2026-12-04: "everything works, all good", the author on 029d7c1 |
| T11 | An old meeting, listed before Voices (no talk time) | It reads as paragraphs too | ✅ 2026-12-04: "everything works, all good", the author on 029d7c1 |
| T12 | The live transcript while recording | One row per line, as before | ✅ 2026-12-04: "everything works, all good", the author on 029d7c1 |
| T13 | Highlight a person, tick Only highlighted people, then click the person again | The checkbox unticks and every line shows; Join lines and Only highlighted people sit left of Reset people, the transcript's caption alone on its row | ✅ 2026-12-04: "everything is fine", the author on a31dc1b |
| T14 | Hover over Join lines, then over Only highlighted people (also while it is greyed) | Each shows its hint after a quarter of a second: what it does | ✅ 2026-12-04: "it shows", the author on 154aefc; all hovers to be made one kind ("New ideas") |

## Main window: Dictionary section's look

Date: 2026-12-04

Design: `docs/features/specs/2026-12-04-dictionary-look-design.md` §4–§6 and §8. Y1–Y5, Y7 and Y8 are first seen on a debug build with a test home of made-up words (plan Task 3), then Y1–Y6 on the installed app with the author's own dictionary (Task 4).

| # | Scenario | Expected | Result |
|---|---|---|---|
| Y1 | The Dictionary section in light and in dark, next to drawing A | "Dictation and meetings" over Terms and Replace, "Dictation only" over Drop; three rounded groups, each with its title, count, engines tag and a grey line; the arrow after the first heading; Add word in the accent colour | ✅ 2026-12-06: "all good", the author on the debug build with the test home, after the headings and engine tags taken from their remarks; the installed app with the author's own dictionary: "yes" 2026-12-07 |
| Y2 | A rule: a click on it and on its pencil; Save and Enter; Cancel and Esc; the heard phrase of another rule; another row, then another section, with a row open; ⌘W and back with a row open; Add rule; the trash | A saved rule is in the file and sorted in; Cancel and Esc change nothing; the duplicate is refused, its reason under the row, which stays open; another row or section drops the edit; after ⌘W the row is still open as it was; the trash removes the rule at once | ✅ 2026-12-06: "it works", the author on the debug build with the test home (`dictionary.json` written); the installed app with the author's own dictionary: "yes" 2026-12-07 |
| Y3 | Terms: + add, ×, × with Full Keyboard Access, a drag; a long style prompt in Settings → Dictation | The file follows; × shows on keyboard focus; terms past the limit are dimmed | ✅ 2026-12-06: "all passed", the author on the debug build with the test home; a 180-token style prompt dimmed the last 10 of 20 terms; the installed app with the author's own dictionary: "yes" 2026-12-07 |
| Y4 | Drop: + add and × | The file follows; the built-in phrases aren't shown | ✅ 2026-12-06: "all passed", the author on the debug build with the test home; the installed app with the author's own dictionary: "yes" 2026-12-07 |
| Y5 | The arrow; Use the dictionary and style prompt in Settings → Meetings, off and on | The arrow opens Settings → Meetings; off, one heading, "Dictation only" with an orange "Off for meetings" tag, over all three groups, and Replace's hint no longer names meetings; `settings.json` gains only `meetingDictionary` | ✅ 2026-12-06: the author on the debug build with the test home; the switch wrote `meetingDictionary` and nothing else; "Off for meetings" made an orange tag at their remark (160f583); the installed app with the author's own dictionary: "yes" 2026-12-07 |
| Y6 | A transcript started from Home with no call: a word a replace rule catches, and a sentence ending with a drop phrase added for the check; once on, once off | On, the rule fires; off, it doesn't; the drop phrase stays both times. Counts or a word only (call content is confidential) | ✅ 2026-12-07 on the installed app (whisper.cpp large-v3): on, "commit" started a sentence in lower case, the rule's own spelling, and "Kubernetes" came only then; off, Whisper wrote the English words in Latin itself ("Commit", and "Deploy", which no rule has), so no rule had anything to catch, and `MeetingDictionary`'s tests cover off; the drop phrase stayed in both meetings of 2026-12-06 |
| Y7 | Test home: a `settings.json` without `meetingDictionary` | Shepit starts, and the switch is on | ✅ 2026-12-06: the debug build started on a `settings.json` without the key, and the section showed "Dictation and meetings", which it shows only with the switch on |
| Y8 | Test home: a broken `dictionary.json` | The section is read-only, and the error shows at the top of the window | ✅ 2026-12-06: "all passed", the author on the debug build with a cut-off `dictionary.json`; the file was left as it was (same checksum) |

## Main window: Meeting page

Date: 2026-12-09

Design: `docs/features/specs/2026-12-09-meeting-page-design.md` §4–§9. E1–E6 and E10 are first seen on a debug build with a test home of a made-up meeting (plan Task 2), then E1–E10 on the installed app with the author's own meetings (Task 6). Real meetings: counts and the names the alert gives only.

| # | Scenario | Expected | Result |
|---|---|---|---|
| E1 | Join lines off, a long meeting scrolled to its middle: click a line, Give this line to → New person | The line stays where it was on screen; the new person is highlighted, in People and in their line | Debug build, test home, 2026-12-10: passed; installed app 2026-12-10, the author's meetings: passed |
| E2 | Join lines on: give a single line to the person of the paragraph above it, and another to the person of the lines below it | The paragraph above doesn't move and takes the line at its end; the line that starts a paragraph stays where it was | Debug build, 2026-12-10: first the paragraph above jumped up, the more the longer it was (scrolled to with its old height); fixed with a zero-height mark at each run's top; then passed, also with a long paragraph and with its top above the screen; installed app 2026-12-10: passed |
| E3 | Give a line to someone already in the meeting | The line stays where it was; no highlight changes | Debug build, 2026-12-10: passed; installed app 2026-12-10: passed |
| E4 | A second New person | Both new people are highlighted | Debug build, 2026-12-10: passed; installed app 2026-12-10: passed |
| E5 | Delete line in the middle, then the last line | The line after takes the deleted line's place; after the last, the line before stays where it was | Debug build, 2026-12-10: passed; installed app 2026-12-10: passed |
| E6 | The transcript scrolled down: type a name for a person, Merge into, Reset people…; then the same with People on screen | Scrolled: the line at the top of the transcript stays where it was. With People on screen: People doesn't move | Debug build, 2026-12-10: passed (scrolled: a name typed, the page scrolled down, Enter; the top line stayed. People on screen: a name, Merge into and Reset people…; People didn't move). The first try of the scrolled case hung the debug build once, before the name was saved: SwiftUI's lazy stack re-placing the transcript without end; not seen again, in a second try or in scripted replays. Watch for it on the installed app; installed app 2026-12-10: passed, no hang (the author: «все працює класно») |
| E7 | Name a voice in a recent meeting, then ⋯ → Recognise voices again in an older one where it spoke (Remember voices on, within 30 days) | It names them, in People and the note's headers, and says "Recognised N people" with who | Installed app 2026-12-10: not seen, as no meeting of the last 30 days has a person without a name; Recognise voices again said "Nobody recognised" with its reason. Put off to everyday use (below) |
| E8 | Recognise voices again where everyone has a name; then with Remember voices off | "Nobody recognised" and why; off, the item is greyed and says Remember voices is off | Installed app 2026-12-10: "Nobody recognised" with its reason seen; the greyed item with Remember voices off not checked. Put off (below) |
| E9 | After the install and a meeting | `~/.local/share/dictation` is `drwx------`, the databases and the meeting's note `-rw-------` (`stat -f %Sp` on named files, so no note's name is printed) | 2026-12-10 after the install: the data folder `drwx------`; `meetings.sqlite`, `stats.sqlite`, `meeting-names.json` `-rw-------`; `dictations.sqlite` still `-rw-r--r--` (not opened yet since launch); an existing `meetings` folder keeps `drwxr-xr-x`, as §7 says. The rest put off (below) |
| E10 | Rename a meeting; Add notes… of a note and of one already listed | The note and its file are renamed; one added, one skipped, as before | Not checked: the author saw no need (2026-12-10); `MeetingsModelTests` covers Rename and Add notes… with a note already listed |

## Interface language

Date: 2026-12-11

Design: `docs/features/specs/2026-12-11-interface-language-design.md` §4–§7 and §10. Seen on the installed app at the plan's gates: U1, U2 for Settings, U3 and U10 (Task 4); U2 complete, U4 and U5 with the menus, panels, Home and Statistics (Task 6); all of them in both languages at the last gate (Task 8). At every gate: no text cut off, as Ukrainian runs longer. Real meetings: counts and short fragments only. Task 6's gate was folded into Task 8's, as the author asked to see every page at once; at Task 8's gate the author gave one answer for all ten.

| # | Scenario | Expected | Result |
|---|---|---|---|
| U1 | Settings → Appearance with an existing `settings.json` | Interface language is the first row, at Same as macOS; English and Українська are each written in their own language | Installed app (`c42ec9b`), 2026-12-14: the author went through the app in both languages: «Все гаразд» |
| U2 | Choose Українська, then Restart Shepit | The restart line shows; Shepit opens again in Ukrainian: the window and every Settings page, the 🎙 menu, the app menu, About (Settings at the first gate, the menus at the second) | Installed app (`c42ec9b`), 2026-12-14: the author went through the app in both languages: «Все гаразд» |
| U3 | Restart Shepit during a dictation, during a meeting transcript and while its speakers are detected | Greyed, with the reason in its hint; usable again once each ends | Installed app (`c42ec9b`), 2026-12-14: the author went through the app in both languages: «Все гаразд» |
| U4 | The call panel (`Shepit panel-test`, then a real call) and the dictation panel's states and notices (`Shepit overlay-test`), in Ukrainian | Every word Ukrainian; brand names as they are. Both commands follow the choice in `settings.json` | Installed app (`c42ec9b`), 2026-12-14: the author went through the app in both languages: «Все гаразд» |
| U5 | Dictations, Meetings, People and Statistics in Ukrainian | Dates as "11 грудня (пʼятниця)", a month as "Грудень 2026"; 1, 3, 5 and 21 of a counted thing in their right forms | Installed app (`c42ec9b`), 2026-12-14: the author went through the app in both languages: «Все гаразд» |
| U6 | A new transcript in the Ukrainian interface; then a meeting with an old `[Співрозмовники]` note, one of them ending with `⚠ Запис перервано о …` | The new note has `[Participants]` and English ⚠ lines; the old one reads as before: not a person, alone with Join lines, left out of Import names | Installed app (`c42ec9b`), 2026-12-14: the author went through the app in both languages: «Все гаразд» |
| U7 | Back to English, Restart Shepit | Everything English; nothing Ukrainian left but the examples of the spec's §5.6 | Installed app (`c42ec9b`), 2026-12-14: the author went through the app in both languages: «Все гаразд» |
| U8 | Same as macOS, and Shepit set to Ukrainian in System Settings → General → Language & Region → Applications; then English chosen in Shepit | Ukrainian after Shepit restarts; with English chosen, Shepit stays English | Installed app (`c42ec9b`), 2026-12-14: the author went through the app in both languages: «Все гаразд» |
| U9 | The permission prompts | `uk.lproj/InfoPlist.strings` in the installed bundle has the three; each prompt in Ukrainian when macOS next shows it while macOS's language for Shepit is Ukrainian (U8's way), in English while it is English, whatever Shepit's own choice (Shepit's permissions are changed only by the author) | Installed app (`c42ec9b`), 2026-12-14: the author went through the app in both languages: «Все гаразд»; `uk.lproj/InfoPlist.strings` has the three keys (Claude, 2026-12-14) |
| U10 | Settings → Dictation and Settings → Meetings; change the interface language, then a speech language | They say Dictation language and Meeting language; changing one kind of language never changes the other | Installed app (`c42ec9b`), 2026-12-14: the author went through the app in both languages: «Все гаразд» |

## Meeting languages

Date: 2026-12-14

Design: `docs/features/specs/2026-12-14-meeting-languages-design.md` §4–§7 and §10. F1, F2, F9 and F10's settings are first seen on a debug build with a test home and in `Shepit panel-test` (plan Task 5); the test home has no models, so every transcript (F3–F8, and F1 and F10's) is checked on the installed app with real calls (Task 6). Real calls: the language and counts only, never what was said.

| # | Scenario | Expected | Result |
|---|---|---|---|
| F1 | Language for each meeting off (and a `settings.json` without the new keys) | Settings → Meetings shows Language as today and the switch off; Calls has no language menus; the call panel has no language button; the 🎙 menu, Home and the start message as today; a transcript is in the main language | ✅ 2026-12-15: Settings (debug build), and the panel, the message and the transcript on the installed app |
| F2 | Turn the switch on; set Google Meet to Ukrainian and a Teams rule to English; then Google Meet back to Main language | The picker reads Main language with its hint; each app and rule has a language menu; `settings.json` gains `languageForEachMeeting`, `callLanguages` and the rule's `language` only; Main language takes Meet out of `callLanguages` | ✅ 2026-12-15 (debug build): the file gained only `languageForEachMeeting`, `callLanguages` (`{}` once Meet was back to Main language) and the rule's `language` |
| F3 | An offered Teams call whose name a rule gives English; Start transcript; then the next call | The panel's button says English; the transcript is in English; the next call's panel says the main language (or its own app's or rule's) | An app's language ✅ 2026-12-15 (installed, a Google Meet test call set to English, then back to Main language); a rule's ✅ 2026-12-17 on a real Google Meet call (installed c687a92; Meet back to Main language, the rule's word saved with Enter, the rule English): the call it names said English, the others the main language |
| F4 | An offered call: pick another language on the panel, then Start transcript; another call: pick one, then Home's Start transcript; a third: pick one, Not this call, then Start meeting transcript by hand | The first two transcripts are in the language picked; the third is in the app's or rule's language, not the pick; the main language is unchanged | ✅ 2026-12-15 after the fix (installed, Google Meet test calls): a pick then Not this call gives the app's language |
| F5 | An auto-started call: pick a language during the countdown; another: let the countdown run out with the menu open | The first starts in the language picked; the second starts in the language shown, its menu closes with the panel, and the 🎙 menu can change it | ✅ 2026-12-15 (installed, Google Meet test calls) |
| F6 | Start meeting transcript by hand during a call with a rule's language; change the dialog's Language; Start. Again, and Cancel | The dialog's Language is filled from the call; the transcript is in the language chosen; Cancel starts nothing and changes no setting | ✅ 2026-12-15 (installed, Google Meet test calls) |
| F7 | While a transcript records: 🎙 → This meeting's language → another language; then Stop | The recording line and Home's card name the new language; phrases recognised after the change are in it (one being recognised at that moment may not be); Meeting language (the main) is unchanged; after Stop the menu shows Meeting language as before | ✅ 2026-12-15 (installed, Google Meet test calls) |
| F8 | A transcript starts (by hand, and from a call) | "Meeting transcript started" says "Language: …" before any start notice | ✅ 2026-12-15, from a call and by hand |
| F9 | The call panel with its language button, in light and in dark (`Shepit panel-test` and a real offer); VoiceOver on the button; a click while another app is in front | The button sits left of the two buttons, as drawing A; its menu opens and takes a click while another app is in front; VoiceOver reads its language | `panel-test` ✅ 2026-12-15, light and dark: left of the buttons, picks in Offer and Auto while the countdown goes on. VoiceOver skipped by the author (2026-12-15). A real offer, with a click while Chrome was in front ✅ 2026-12-17 (installed c687a92) |
| F10 | With languages set, turn the switch off, then on again | Off: every place as in F1, and a transcript gets the main language; on: the apps' and rules' languages are back | ✅ 2026-12-15: Settings (debug build), and the transcript on the installed app |
| F11 | While a transcript records with the switch on: Meetings → the running transcript; change the language in the 🎙 menu | Its page has a Language tile after Your microphone, and the list's running row ends with the language; both follow the change | ✅ 2026-12-15 (installed, Google Meet test calls) |
| F12 | Stop a transcript that kept its language, and one whose language changed two or three times while it recorded; open each in Meetings and its note | Under the chips, a strip: one stretch for the first, one per language for the second, as long as each lasted, with its name where it fits and the start times under it; hovering a narrow stretch names it and its times; the note's front matter has `language: English`, or `language: Ukrainian → English (10:12) → Ukrainian (10:31)`; with the switch off, a new note has no `language` line and its meeting no strip | Round 5's chip ✅ 2026-12-15; the author asked for names, times and the strip (spec round 6). Installed fd7cea7: the note's line ✅ (`English → Ukrainian (22:37) → English (22:39)`), but the strip began with Ukrainian, since English lasted less than the note's minute; fixed (each stretch at least 8 points). Installed e25137b: the strip ✅ 2026-12-15 (English, Ukrainian, English) |
| F13 | Shepit in Ukrainian with Language for each meeting on: Settings → Meetings and Calls, a call panel's language button and menu, the name dialog at Start, the 🎙 menu while a transcript records, Home, the running transcript's page, a finished meeting's strip; then that meeting's note | Every word of this part Ukrainian («Основна мова», «Мова програми», «Мова цієї зустрічі: …», «Мова: …», the languages as «Українська», «Англійська»); the note's `language` line stays English (`language: English → Ukrainian (10:12)`) and the strip reads it | |

## Calls: Slack huddles

Date: 2026-12-11

Design: `docs/features/specs/2026-12-11-slack-calls-design.md` §4–§7 and §10. On the installed app with real huddles (plan Task 4). Real calls: the app, the name the panel shows and counts only; a note's `app:` and `title:` lines.

| # | Scenario | Expected | Result |
|---|---|---|---|
| H1 | Slack set to Offer; join a huddle in a DM | Within about 15 s the panel offers a transcript named after the other person, "Slack"; Start records it | Pass (2026-12-14): the person's name and "Slack"; the panel within 20 s of the huddle's microphone (a 1 s release 8 s in was held over), Start at 20 s |
| H2 | A huddle in a channel (a private one, alone) | The panel's name is the channel's | Pass (2026-12-14) |
| H3 | Slack set to Auto; then Offer with a rule "contains <part of the name>" → Auto | Auto counts down and starts; the rule starts it the same way | Pass (2026-12-18): Auto counted down and started; Offer with a rule "contains <part of the name>" → Auto started the same way. Alone and silent, so both transcripts were empty and left no note, as designed |
| H4 | During a transcript of a huddle: minimize the huddle window; then close it (not Leave) | Minimized: the mute state still follows the button. Closed: whether the huddle goes on, and whether the offer and the mute state still work | Pass. Closed (2026-12-14): the huddle goes on, and the transcript kept the other side to the end. Mute state (2026-12-18): Home followed Slack with the huddle window minimized (Slack's ⌘⇧Space brings the window back up) and with it closed (the huddle bar in the main window) |
| H5 | Muted in the huddle for 30 s, then unmuted | No "Call ended"; Home shows muted; the note leaves out your microphone while muted | Pass for Home and Call ended (2026-12-14): muted shown, the huddle's microphone held all along; the note has nothing of yours while muted. But the other person is missing from the note after the first minute: see the Progress of the plan |
| H6 | Leave the huddle | "Call ended" counts down and the transcript stops; the note says `app: Slack`; Statistics count it under Slack | Pass for the stop and the note (2026-12-14): Leave, the huddle's microphone let go, the transcript stopped 7 s later, the note says `app: Slack` with a title; Statistics count it under Slack |
| H7 | No huddle: record a voice clip (don't send it); open Settings → Audio & video in Slack | No panel | Pass (2026-12-18) |
| H9 | After the install, Settings → Meetings → Calls | Slack is listed and set to Offer; the author's other apps as they were | Pass (2026-12-14) |
| H10 | Teams open (not in a call); in a huddle, Start meeting transcript in the 🎙 menu | The name dialog has the huddle's name; the note says `app: Slack` | Pass for the name (2026-12-18): with Teams open, the name dialog had the channel's name. The note was empty (alone, silent) and so left none, as designed; `app: Slack` was seen at H6 |

## Known bugs

Spec `docs/features/specs/2026-12-18-known-bugs-design.md` §10.

| # | Scenario | Expected | Result |
|---|---|---|---|
| J1 | Start meeting transcript by hand, then join a Teams or Meet call, then leave it | "Call ended" counts down and the transcript stops | ✅ 2026-12-22, on the simpler call logic |
| J2 | During a call's transcript leave the call, press Keep recording, join again, leave again | The second leave counts down again | ✅ 2026-12-24 (452fabc). Before: ❌ 2026-12-22, Meet in Chrome with a Bluetooth headset: the call was never seen (it held the microphone for 12 s, the first look saw no Meet tab, the next was due after 10 s); started again, Meet got no microphone, as the idle call tap held macOS's audio up. Both fixed 2026-12-23 |
| J3 | A Slack huddle open with no transcript; join a Teams call; leave it; leave the huddle | Teams gets its panel with its name; after it Home offers Start for the huddle, with no second panel | ✅ 2026-12-22, on the simpler call logic |
| J4 | Both open as in J3; Start meeting transcript in the 🎙 menu | The name dialog has the Teams call's name; the note says `app: Teams` | ✅ 2026-12-22 |
| J5 | An app set to Off; join its call; Start by hand; leave | No panel on joining; "Call ended" on leaving | ✅ 2026-12-24 (452fabc) |
| J6 | A call where the other side gives only short replies ("так", "угу") | The people are told apart, or the red line and box say why not | ✅ 2026-12-24 (2f517c6) |
| J7 | The red box (the debug build's test folder): Detect again; Delete audio | Detect again works in the background and names or says nobody; Delete audio asks nothing and the button goes | ✅ 2026-12-24 (2f517c6) |
| J9 | Say «угу, бувайте» at the end of a call | No «Увага на екран» in the note | ✅ 2026-12-22: said three times at the end, no «Увага на екран» («бувайте» came out as other words, "Transcripts as good as Wispr Flow's and SuperWhisper's") |
| J10 | Start on the call panel while the name dialog is open | The dialog comes to the front, the offer comes back | ✅ 2026-12-25 (69305b0) |
| J12 | A Teams pre-join screen with the microphone on: Start, say a phrase, Cancel | "Call ended" comes within about 5 s and the transcript stops about 10 s later; the phrase is in the note (§11: said with the microphone off, it isn't) | ✅ 2026-12-25 (69305b0, and again on 66c3aa2, where the code that notices Cancel has moved to `MuteFollow`), with Teams' microphone on; with it off, as Teams opens that screen, nothing said is kept. Before: ❌ 2026-12-24 (2f517c6), Teams held the microphone 41 s after Cancel, and the transcript went on for 53 s |
| J13 | Minimize the window, dictate, bring it back from the Dock | Home has the dictation at once |✅ 2026-12-20 |
| J14 | The window at its narrowest, in every section, in English and in Ukrainian | The window stops before anything is cut off at its left; the sidebar's names are on one line; a cut name in People shows whole on hover |✅ 2026-12-24 (2f517c6). Before: ❌ 2026-12-20, a window made narrow showed its middle, without the sidebar |
| J15 | Dictionary: hover a long term and a long rule; a refused rule, then edit its field | The whole text shows; the error goes with the edit |✅ 2026-12-20 |
| J16 | Close the window while searching in Dictations; open it again | The search is empty |✅ 2026-12-20 |
| J17 | The call panel: the pointer onto it, then off it, also only just beside it | The countdown stands while the pointer is on it, and goes on within a second of leaving | ✅ 2026-12-24 (2f517c6) |
| J18 | Home, Recent dictations | Each has its app's icon, as in Dictations | ✅ 2026-12-24 (2f517c6) |
| J19 | Shepit's window closed, another app in front: Start meeting transcript in the 🎙 menu, then with the hotkey; type a name at once; click the other app; dictate into it; press Start again | The name dialog is above every window and takes the typing; it stays above after the click; the dictation is pasted; the second Start opens no second dialog | ✅ 2026-12-24 (2f517c6). Before: ❌ the same day (452fabc), the dialog was behind the app in front and Shepit did nothing until it was answered |
| J20 | J19 with the other app in full screen, with Shepit's window closed and open; ⌃⌥D on a selected word while a transcript records | The dialog is above the full-screen app; the transcript's clock and lines go on while Add word is open | ✅ 2026-12-24 (2f517c6) |
| J21 | A Teams pre-join screen: Start, then Join now | The transcript goes on, with no "Call ended" | ✅ 2026-12-25 (69305b0) |

J8, J11 and J22 are put off: see "Known bugs" in "Need to test later".

## First-run wizard

X13 and X14 need a macOS that never asked: Shepit Check (`scripts/try.sh --check`), whose permissions are its own, or another user account of the Mac.

| # | Scenario | Expected | Result |
|---|---|---|---|
| X11 | The tried build as a new person: the wizard to the first dictated text, by voice | The text is in the field, without the README | In part, 2026-12-27, in Shepit Check: the author went from the first page to the text by voice, the download in e70ba3e and the dictation in 3a7965b; the model came from this Mac |
| X13 | Allow… for the calls' sound, on a Shepit macOS never asked for | macOS's question comes up; with Allow a transcript has the others' voices | In part, 2026-12-27, 3a7965b: the question comes up from the 2 seconds of listening, and the row then says where to check the answer. No transcript was made there |
| X14 | Microphone and Accessibility on a Shepit macOS never asked for; a dictation into the wizard's field with Accessibility still refused | The rows follow by themselves; the refused one leads to System Settings; the text is in the field all the same | In part, 2026-12-27, 3a7965b: the microphone's row followed, and the author's dictation is in the field with Accessibility not allowed (5 s of speech, there in 0.8 s; the copy's own statistics have it). Not seen: Accessibility's Allow… and System Settings |

X12, X15, X20 and X21 are put off: see "First-run wizard" in "Need to test later".

## Google Meet in other browsers

Design: `docs/features/specs/2026-12-27-meet-browsers-design.md` §6, §7 and §10. The calls are the author's own, in the tried build (`scripts/try.sh --calls`), with an invented meeting name. Z1–Z5 are Claude's, in the auto list.

| # | Scenario | Expected | Result |
|---|---|---|---|
| Z6 | A Meet call from a calendar event, in each of Chrome Canary, Safari, Firefox and Opera: Start on the panel, speak, mute for 30 s and speak, unmute, leave | The offer with the meeting's name, within about 5 s; what was said while muted isn't in the note; "Call ended" within about 5 s of leaving | ✅ 2026-12-31, 6a09700, in all four, muted for 13–30 s; nobody else was in the calls |
| Z7 | The same call muted, another tab put in front of Meet, something said aloud for 20 s; back to Meet, unmute, speak | What was said while muted isn't in the note, what was said after it is | ✅ 2026-12-31, 6a09700, in Firefox; what was said on the other tab with the microphone on is in the note |
| Z8 | A quick meeting in Safari (New meeting, no calendar event) | The panel says "Google Meet call", or last time's name of a repeating meeting: never a sentence of Meet's own | ✅ 2026-12-31, 6a09700 |
| Z9 | One call each in Meet in Chrome, Teams, Zoom and Slack | As before: the offer, the name, the mute state, the end | In part, 2026-12-31, 6a09700: Teams, Zoom and Meet in Chrome (a quick meeting) as before, the author says; Slack later. In Zoom's note no pause for a mute can be seen, and the author doesn't remember speaking while muted: Zoom's mute state wasn't checked |
| Z10 | A Meet tab open in Chrome with no call in it, while another browser uses the microphone for another page | No panel | Not tried on a call; the tests have it (`aBrowserWithoutMeetAndOneWithIt`) |
| Z11 | A browser switched off in Settings, then a Meet call in it; then Start meeting transcript by hand | No panel; the transcript by hand records both sides, and its name isn't filled in | ✅ 2026-12-31, 6a09700, with Opera; nobody else was in the call, so only the author's side |
| Z12 | A Meet call in Comet; during it, add Comet in Settings → Meetings, Google Meet | No panel before; within about 5 s of adding it the panel comes, with the name; the end is noticed | ✅ 2026-12-31, 6a09700: added with Add browser… during the call; a quick meeting, so no name |
| Z13 | A Meet call in Safari with a transcript; leave it, and join it again in Chrome while the panel counts down; mute there and speak | The transcript goes on, and what was said while muted in Chrome isn't in the note | Not tried (the author, 2026-12-31: no need). The tests have a transcript that goes on with the next call, but not that its mute state is then looked for in the other browser |

## Need to test later

Checks the author put off, each with its reason. Each keeps its number from its section above.

### In everyday use

The author checks these while using Shepit, not in one sitting. L4–L10: the author looked through them briefly on 2026-11-16, without renaming or removing anything. V1 and V8: left for everyday use on 2026-11-20. H8 (Slack huddles): waits for the next Teams call, from 2026-12-18.

| # | Scenario | Expected | Result |
|---|---|---|---|
| L4 | Click a line, give it to another person; click another, New person | The header of that line only changes; New person makes the next `Person N` ||
| L5 | Rename a meeting; start a transcript at the same time of day later (or next week) | The note's file is renamed in its folder, its `title` changed; the name dialog offers the new name ||
| L6 | Edit an entry's text in Obsidian while the meeting is open; come back to Shepit; name a person | The window shows the edit; the edit is still in the note after the change ||
| L7 | Delete an entry in Obsidian; come back | Lines with that entry's time (to the second) can't be given; the rest can ||
| L8 | Move the note in Finder; come back; Locate note… | "note not found" in the list and the meeting; after Locate the transcript is back ||
| L9 | Add notes… with the old notes and a non-transcript `.md`; Add notes… again | The old meetings appear with the right dates; the message counts the skipped files; the second time all are skipped ||
| L10 | Remove note from list… on one meeting; Move file to Trash… on another | Both ask first; the first note stays in its folder; the second is in the Trash; both leave the list ||
| V1 | Remember voices off; a meeting with two remote people; name them | The meeting keeps no samples; People lists both with "No voice saved" | |
| V8 | Delete voice… on a person; then Delete all voices… | Both ask first; the person shows "No voice saved" and keeps the name in their meetings; after Delete all the `samples` table is empty and You has no voice | |
| K10 | Meetings on a Monday | Yesterday is Sunday and there is no This week; Last week holds the week before | |
| K11 | Dictations left open past midnight, then a dictation | The new day is Today, the one before Yesterday, and the dictation is on top under Today | |
| I14 | A Meet call where the author speaks, then Import names… with its Meet Caption Saver `.txt` | How the file names the author (counts only); You is left as you are | Waits for such a call (2026-12-03): in the sample the author didn't speak |
| H8 | A Teams call with Slack open (not in a huddle) | The offer and the mute state are Teams', as before | ✅ 2026-12-22 on a Teams call. Before that: A Meet call with Slack open got Meet's offer, and its note and Statistics say Meet |

### Meeting page (put off on 2026-12-10)

The author's meetings of the last 30 days have every person named, and the rest waits for the next dictation and meeting. E7 is left for the people who use the release.

| # | Scenario | Expected | Result |
|---|---|---|---|
| E7 | A meeting with a person nobody named, whose voice is named in another meeting: ⋯ → Recognise voices again | "Recognised N people" with who; the names in People and the note's headers | |
| E8 | Settings → Remember voices off; a meeting's ⋯ menu; then on again | The item is greyed and reads "Recognise voices again (Remember voices is off)" | |
| E9 | After a dictation and a meeting with the new version | `dictations.sqlite` and the new meeting's note `-rw-------` (`stat -f %Sp` on named files) | 2026-12-10: `dictations.sqlite` `-rw-------` ✓. No meeting recorded since the install; the notes changed on the page keep their own `-rw-r--r--`, as §7 says. The new note waits for the next meeting |

### Over weeks

M22 needs the same meeting to repeat: a weekly one over two weeks, or a daily one over two days.

| # | Scenario | Expected | Result |
|---|---|---|---|
| M22 | Start a meeting, name it, Stop; a week later (or on 2 days for a daily one) Start at the same time | The dialog is prefilled with that name; ▾ lists recent names ||

### Zoom (put off on 2026-11-22 and 2026-12-02)

The author, 2026-11-22: Zoom will be used to check importing names some day, but not now. The author, 2026-12-02: the author's Zoom has no cloud recording, so it gives no `.vtt`; I3 and I7 wait for one from a call someone else recorded to the cloud.

| # | Scenario | Expected | Result |
|---|---|---|---|
| I3 | Import names… with a `.vtt` that has no names (Zoom's `.cc.vtt`) | "This transcript has no speaker names." | 2026-11-21: "doesn't line up" came, most likely from Zoom's `.transcript.vtt` of the same recording (it has names); both `.cc.vtt` files give "no speaker names" in the parser. Try again with the `.cc` one |
| I7 | A Zoom `.vtt` of a Zoom call | As I1 | Waits for a Zoom call: the store has no Zoom meeting with its file |
| R7 | Zoom set to Off, a Zoom call; Start by hand, then end the call | No panel; the transcript doesn't stop when the call ends and ends with Transcript ready | 2026-12-02: a Zoom call with Zoom on Offer (the Calls part not changed yet): the offer came, and the transcript stopped by itself a minute after the last line, as Offer does. Off still to try; a Zoom meeting alone is enough |

### Transcript format: the time (put off on 2026-12-04)

Installed with Task 1 on 2026-12-04; the author put these off to go on with paragraphs. T1 and T3–T5 need one or two short transcripts recorded with the new setting; T2 needs a call.

| # | Scenario | Expected | Result |
|---|---|---|---|
| T1 | Settings → Meetings → Time on each line: a short transcript with each choice | Clock: `[Name] 2026-12-04 14:05:12`; Clock and from the start: `… 14:05:12 · 00:00:12`; From the start: `[Name] 00:00:12`. The first line's time from the start is a few seconds after Start | |
| T2 | A call with Clock and from the start, then Stop | `[Person 1] … · 00:01:05`: the time part stays after Person N | |
| T3 | In the window, give a line of a From the start meeting to someone else, and name a person | Only the label changes in the note's headers; the window shows each line's time as the note has it, without the date | |
| T4 | A From the start meeting: Import names… with its file; then Remove note from list… and Add notes… on its note | The file lines up as for a clock note; the meeting comes back with its people and lines paired | |
| T5 | Change Time on each line while a transcript runs | That note keeps the format it started with; the next one takes the new one | |
| T6 | An old meeting, written before this setting | It shows and pairs as before | |

### Known bugs (put off on 2026-12-25)

J8 needs the speaker model deleted. J11 needs macOS to ask for the microphone anew: another user account of the Mac, or Shepit's microphone permission reset by the author. J22 waits for a Teams meeting with a lobby.

| # | Scenario | Expected | Result |
|---|---|---|---|
| J8 | The red box with the speaker model deleted in Engines and models; Download…; Detect again | Download… opens Engines and models; after it Detect again tells the people apart | |
| J11 | Shepit never asked for the microphone: Home and the 🎙 menu; then Start on the call panel | Both have Finish setting up, and its Allow… asks; the panel's start waits for macOS's prompt and starts by itself once allowed | |
| J22 | J21 for a meeting with a lobby (someone else's) | The transcript goes on while you wait to be let in | |

### First-run wizard (put off on 2026-12-27)

The author, with the pull request. X12: a break and Continue were tried with the models served from this Mac (X8), not from the internet; best before Shepit is given to someone new. X15 needs the new version installed. X20 and X21 need a call and a closed lid during a download.

| # | Scenario | Expected | Result |
|---|---|---|---|
| X12 | Download for real: 1.65 GB from the internet; turn Wi-Fi off in the middle, on again, Continue | It goes on from where it was, and dictation works at once | |
| X15 | The author's own Shepit after the update | No wizard, nothing else changed | |
| X20 | A call while the model downloads: Start on the panel | It says to wait for the model; the wizard stays | |
| X21 | The lid closed for 5 minutes during a download | The row goes on, or shows Continue with what is here; Continue doesn't start from 0 | |

### On macOS 14 or 15 (put off on 2026-11-26)

This Mac has only macOS 26.

| # | Scenario | Expected | Result |
|---|---|---|---|
| G6 | On a Mac with macOS 14 or 15: install; Finder and the Dock | The icon from `AppIcon.icns`: H1's drawing, with no white square | 2026-11-26: Quick Look of the built `AppIcon.icns` shows H1 on macOS 26 |
