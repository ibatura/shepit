# Known bugs, fixed together: design

- **Date:** 2026-12-18
- **Status:** approved by the author on 2026-12-18. Round 1 (§2) asked and answered the same day.
- **Place in the build order:** "Next" item 3 in `docs/future-ideas.md` ("Known bugs, fixed together" under "New ideas"; the author, 2026-12-16).
- **Builds on:**
  - the call offer design, `2026-11-12-call-offer-design.md` §5.3: when a transcript belongs to a call, "Keep recording";
  - the meeting transcription design, `2026-10-17-meeting-transcription-design.md` §5.1–§5.5: the call's audio, speaker detection;
  - the meetings design, `2026-11-14-meetings-design.md` §4, §8: notes, the store and changes to both;
  - the dictionary look design, `2026-12-04-dictionary-look-design.md`: the rules and their row.

## 1. Intent

Every known bug, in one branch. Each was looked for in the code of 0.13.0 before this was written; where a cause is proven, §12 says how. Four matter most to the author:

| Bug | Cause |
|---|---|
| A transcript started by hand didn't stop when the meeting ended | Two cases in `CallOffer`, both still in 0.13.0, both by the call offer design: Start pressed before the call app took the microphone, and **Keep recording** pressed once, which silences every later end |
| A meeting not split into people | Not proven for that meeting. Found: speaker detection gives nobody, with an error, when no one speaks for 2 s within any 10 s (a fixed limit in FluidAudio). Any failure shows as a notice that goes in a few seconds. With no speaker model on the Mac detection never runs, which only the start's notice and Home say. One sample that isn't sound, the earlier suspect, doesn't break it |
| «Увага на екран» at the end of two meetings | Not an invention: Whisper mishears «Угу, бувайте». 13 of 32 such goodbyes came out as «Увага на екран!» |
| On a new install a meeting can't start before the first dictation | Only a dictation asks macOS for the microphone |

## 2. Decided by the author

Round 1 (2026-12-18):

1. **A transcript started by hand belongs to the call running when it starts, or else to the first one that starts while it records** (recommended), §4.1. It belongs to the call of an app set to Off too: Off means "no offers". After Keep recording, the next end of a call asks again.
2. **When nobody was told apart, all three** (the author; only the first was recommended), §4.2:
   - detection gets a second try on the lines' audio alone;
   - a failure is marked in red, with why;
   - the call's audio is kept for 24 hours, with a button that detects again.
3. **A start from the call panel waits for macOS's microphone prompt**, and starts by itself once the microphone is allowed (recommended), §7.
4. **An entry that is only «Увага на екран» isn't written** (recommended), §4.3.
5. **Seven bugs stay as they are** (§11): the author asked for each in detail, or to drop them.
6. **Version 0.14.0** (recommended).

Added after round 1, approved with the spec: **a Teams call joined during an open Slack huddle gets its panel** (§4.1). The bug joined the list on 2026-12-18.

The meeting that wasn't split into people isn't the author's: someone else reported it, so there is no row in `stats.sqlite` to read, and its cause can't be proven. What happened before the transcript that didn't stop isn't remembered.

## 3. Goals, non-goals, anti-goals

- **Goals:** every bug on the list fixed, with a test where it can have one, or marked in `docs/future-ideas.md` with why not.
- **Non-goals:**
  - how phrases are cut and decoded, and the quality of recognition as a whole (Next item 4);
  - what "Left out on purpose" in `docs/future-ideas.md` names: structure leftovers, performance points, one voice split in two, entries cut mid-sentence;
  - the hints of the whole window in one style (Next item 16): a long phrase gets a plain hint here.
- **Anti-goals:** no network; no call audio kept past the transcript, except a meeting whose people weren't told apart (§4.2); no text of a call in a log; no schema change; no change to the author's `settings.json`.

## 4. Meetings

### 4.1 The end of a call (`CallOffer`)

- A transcript started by hand with no call running takes the first call confirmed while it records, and ends with it: "Call ended" with its countdown and Keep recording, as for any other.
- An app set to Off brings no offer and no automatic start, as now. Its microphone is watched all the same, so a transcript started by hand ends with its call.
- Keep recording answers that one end. Once a call is confirmed again, its end asks again. With no call after it, the transcript runs until Stop, as now.
- **A call joined while another one is open** (a Teams call during a Slack huddle) takes its place, when no transcript is running: it gets its own offer, automatic start or rule, and Home's Start is for it. Today it is ignored until the first call ends, as decided on 2026-11-12, before an open huddle counted as a call.
  - The new call counts only once it is one: 3 s of the microphone, and a Meet tab or a huddle seen for a browser or Slack. Until then the first call keeps its panel and Home's Start.
  - When the new call ends and the first is still open, the first comes back as answered: Home offers Start for it, with its name and its picked language, and no second panel.
  - While a transcript runs, a second call changes nothing, as now: the transcript's own call decides its end. When that ends and the second is still on, the transcript goes on with it at once, with no "Call ended" (2026-12-20).
  - Start by hand with two calls open takes the name, the app and the mute button of the newer one. Today it takes whichever app's mute button is found first.
- A browser or Slack holding the microphone with no call seen no longer starts the stop countdown over at each repeated look.
- **Teams' screen before joining, closed** (added 2026-12-24, after J12): Teams can hold the microphone long after Cancel (41 s that time), and the transcript went on with it. Now the countdown begins as that screen closes, so the transcript stops about 15 s after Cancel.
  - Only a window called "Meeting join" that had the mute control and is closed counts, and only when Teams' other windows are seen and none can be a call's: no mute control, and no title but a view's ("Calendar", "Chat | …"). So a lobby, a call still opening, or Teams on another Space ends nothing, nor does a mute control lost in the middle of a call. The price: with a chat open in a window of its own, the end stays the microphone's release.
  - Until a call is seen, Teams' microphone alone is no call: joined after all, the transcript goes on, also after Keep recording; the next meeting opened gets its offer. The countdown doesn't run out while a look is under way.
  - With Teams set to Off, or in another language, the end stays the microphone's release.

### 4.2 People who were not told apart

This is for a meeting with call lines where detection gave nobody. Some lines left out while others are placed stay with Next item 14.

**A second try.** When detection on the call's whole audio gives nobody or fails, it runs once more on the lines' audio alone, one after another (`Voices.speech` does this for the microphone already). Short replies then fill the 10-s window.

**It says so, in red:**

- **The "Transcript ready" panel** has "People not told apart" in red under its title, and stays until a button is pressed; today such a panel goes after 8 s with the count left out. Name people opens the meeting.
- **The meeting's page** has a red box above People: "People not told apart", why, and what can be done. Why is one of:
  - nobody spoke long enough at a time;
  - the speaker detection model isn't downloaded, with Download… in place of Detect again until it is;
  - the call's audio couldn't be written (nothing is kept then);
  - speaker detection failed.
- **The meetings list** has a red mark on the meeting while its audio is kept.
- **The note** ends with `⚠ Speakers not detected: <why>`, in English as its other words. The box is drawn from this line, so it stays after the audio is gone, with no change to the database. The line isn't shown a second time among the transcript's.

**The audio is kept, for this meeting only:**

- Where and how long: with failed dictations' audio, in `~/.local/share/dictation/failed/`, for `failedAudioHours` (24 hours by default; 0 keeps nothing, and the box then has no button). A call is kept for 24 hours at most, whatever the setting (the author, 2026-12-20). The setting's hint names meetings too. No setting of its own: it is the same folder and the same promise.
- What: the call's side only, which is all the Mac played during the call, never the microphone, with the lines' places and times and no text. Readable by its owner only, as the rest of the folder.
- The box says until when it is kept, on this Mac only, and has **Delete audio**.
- It goes when its time is up (checked at launch and every hour, for failed dictations too, which are only checked at launch today), when detection succeeds, with Delete audio, with Clear history…, and when the meeting leaves the list.
- A transcript cut short by a quit or a crash keeps nothing, as today.

**Detect again** runs both tries in the background; the box shows that it is working.

- With people found, their lines get `Person N` in the note and the list, voices are kept and recognised as after a transcript, the ⚠ line leaves the note, and the audio is deleted. Lines given to someone by hand meanwhile stay theirs.
- With nobody found, the box says so, and the audio stays until its time is up.
- It is greyed while a transcript is being recorded or finished.

### 4.3 Words nobody said

- **«Увага на екран»** alone in an entry is left out of the note, in meetings only, where fillers such as "Mm-hmm" are dropped already; in a longer sentence it stays, and dictation isn't touched.
- **The dictionary read back.** On a chime Whisper writes the prompt's terms ("pull request, code review, GitHub"). An entry that is only two or more of the dictionary's terms, in their order, is left out.
- **A lone thank-you** («Дякую», "Thank you") stays, though Whisper writes it on chimes too: nothing measured tells an invented one from a spoken one (§12, 2026-12-19). It goes on to Next item 4.
- A lone "Okay" or "Super", which the bug's first note names too, stays: Whisper never wrote them on the test sounds, and people say them all the time. How many lines a meeting left out goes to Shepit's log, never their text.

### 4.4 A start that can't happen

- Start on the call panel while the name dialog is open brings the dialog to the front. While the last transcript is finishing it says "Transcript is finishing".
- The offer comes back in both cases, and when the model is missing, the microphone is refused or the start fails. An automatic start comes back as an offer, not as another countdown.

### 4.5 Notes and files

- **An empty transcript's folders:** removing the empty note also removes the folders Shepit made for it, when nothing else is in them. A start that failed does the same.
- **Notes edited by other tools:** a byte order mark before the front matter, a `title` on several lines (a YAML block, or a long value folded), and the escapes `\n`, `\t`, `\xNN`, `\uNNNN` in quotes are read. A rename replaces all the title's lines.
- **Locate note…** compares files, not the text of their paths, so the same note through a link or in another letter case says which meeting has it.
- **`MeetingStore.add`** takes only a path already listed for "already listed"; any other refusal is an error.
- **A failed `COMMIT`** puts the notes back: names, deleted lines, a rename, and a note moved to the Trash.
- **Opening a database** takes the write lock only when it has something to write.

## 5. Voices and People

- `MeetingStore.merge` and `rename` refuse You as the person to merge or rename.
- A failed change in Meetings names the note once: the title has its name, the text the reason.
- **Clearing the name** of a person whose label in the note is a name ("[Olena]" from Add notes…) makes them the next free `Person N`, in the note too. Today the row goes on showing the label, so the field seems to do nothing.
- **Narrow window:** a name that is cut shows whole on hover; the sidebar's names stay on one line.

## 6. Import names

- **A meeting recorded in another time zone:** when the lines' clock falls outside the meeting, they are moved by the whole quarters of an hour that bring them back, so "the file starts …" is right.
- **Too short to line up:** when no shift lies a minute from the best one, nothing was checked: the file is refused with a message of its own.

## 7. Microphone

- **A meeting asks.** Start asks macOS while Shepit has never asked. The transcript starts once the microphone is allowed. From the panel, a notice says what it waits for; if the call ends first, nothing starts. Refused: the alert says where to allow it, and the offer comes back.
- **Before the first call:** until Shepit has asked, Home's "Needs attention" and the 🎙 menu say so, with a button that asks.
- This covers "Ask for the microphone again" too: macOS lists an app only once it has asked. After a refusal the button opens System Settings, as today.
- README's one-time setup and its "no microphone access" row change with it.

## 8. Dictations and Dictionary

- **Clear history at the moment a search starts:** a read never creates the file.
- **An app's missing icon** is looked for again when the section is read again.
- **A closed window** clears the search, as leaving the section does.
- **`history.log`:** Clear history… deletes it too.
- **A capital letter:** a rule's word in small letters gets a capital when it starts a sentence and the word heard had one. A word with a capital of its own (iPhone, GitHub) stays as written.
- **A refused rule's error** goes with the next edit of its row.
- **A long phrase** shows whole on hover, in a chip and in a rule.
- **«Foo» and «foo»:** editing one of them replaces both. A rule under another phrase is never lost.
- **A hand edit of the last 2 s:** Save reads the file first, so the reason shows under the row.
- **A term or a drop phrase twice in the file** counts once.

## 9. Window

- **A window that comes back**, from the Dock or after ⌘H, is refreshed at once, so Home is current.
- **The arrows** are drawn again when the meetings or the people change.

## 10. Structure, tests and manual checks

- **No schema change:** why nobody was told apart is in the note, and the kept audio in files named by the meeting's number, with the note's path and the start to check.
- **`ShepitCore`:** the changes to `CallOffer`, `MeetingSession`, `MeetingNote`, `MeetingStore`, `SQLiteFile`, `NameImport`, `Dictionary` and `RuleEdit`, each with its tests first. `PhraseCutter` gives a phrase its mean voice probability.
- **The app:** asking for the microphone, the warnings' buttons, the hints, the window's refresh.
- **Tests' preferences:** suites live in a temporary folder, so nothing is left in `~/Library/Preferences` (8,508 files, 28 MB there on 2026-12-18). The old files are the author's to delete.
- **Manual checks** (a letter of their own in the checklist): Start before joining, then leave; Keep recording, then leave again; an app set to Off; a Teams call during an open Slack huddle, from the panel and by hand, then the huddle alone again (with H8, a Teams call with Slack open); a meeting with only short replies; the red box with Detect again, Delete audio and no model; Start on a Teams pre-join screen with the microphone on; the microphone prompt on a fresh user account or after `tccutil reset`, run by the author; Start on the panel with the name dialog open; the minimized window; the narrow window in both languages.

## 11. Left as they are

| Bug | Why |
|---|---|
| "Transcript ready" and "Call ended" shown with offers off | Off means Shepit doesn't offer. These two are about a transcript already started, by the author's own hand: the first says it is done, the second stops it with its call (§4.1). Hiding them would bring back the transcript that doesn't stop |
| The Teams pre-join title ignored in English only | Before joining, Teams' window is called "Meeting join", which Shepit knows isn't a meeting's name. In Teams in another language that title would become the meeting's name. The other titles aren't in the app's files, so they can't be found or checked here; the author's Teams is in English |
| Speech in the first seconds after Start on a pre-join screen | Most likely as designed: the pre-join screen has Teams' mute control, and what is said while muted is left out. Checked on 2026-12-25: with Teams' microphone on, the phrase is in the note; Teams opens that screen with it off |
| "[olena]" in a hand-made note shown as «ОЛЕНА» | A note added by hand can spell a person's name its own way. The window shows one person under one name; rewriting the author's file on Add notes… would be worse |
| Text dragged from another app that equals a term moves that term | Drag the word "GitHub" from a browser onto the terms, and the chip GitHub changes its place. Nothing is lost or added, and telling the two apart needs a file type of Shepit's own |
| A line break in a hand-edited replace value | Already harmless in a note: an entry's text is put on one line (a test is added). In dictation it is of use: a rule can write a new line |
| AppKit's reentrant table warning | A line in macOS's log while Dictations scrolls; nothing was seen to go wrong. It is looked for with a time limit: if it comes from Shepit's code it is fixed, if from SwiftUI's own `List` it stays, with what was found |

## 12. What was measured (2026-12-18, synthetic audio only)

- **A second call** (from the code, not seen in use): while a call is confirmed, `CallOffer` only stores another app's hold of the microphone, also after Not this call.
- **Which transcripts stop** (a replay of `CallOffer`): started during the call, 13 s after its end; started 20 s before it, never; with Keep recording at a drop in the middle of the call, never.
- **Goodbyes** (a Ukrainian system voice, cut as a meeting cuts it, `large-v3`, Ukrainian): «Угу, бувайте» came out as «Увага на екран!» 13 times of 32. With «Бувайте!» in the prompt, spoken goodbyes had 27 errors of 99 instead of 40; that is for Next item 4.
- **Sounds that aren't speech** (98 system and Teams sounds, noise, clicks, hum): 38 passed the voice detector as phrases. Whisper gave nothing for 32 of them, «Дякую!» for 6 without a dictionary prompt, and the dictionary's terms for 6 with one.
- **Whisper's doubt doesn't separate them:** the no-speech probability was 0.000 everywhere; the average log probability was −0.16 to −0.32 for an invented «Дякую!» and −0.16 to −0.22 for a spoken one.
- **Nor does the voice detector.** In the first run its mean over the phrase looked promising: invented 0.53–0.68, spoken 0.65–0.74. A wider one on the meeting's own phrase cutting (2026-12-19: 98 sounds at four loudnesses, 13 spoken short words by ten system voices, plain and through two narrow codecs) took it back: invented thank-yous 0.46–0.82, spoken words 0.51 and up. Under 0.6 it leaves out 4 of 38 invented and 10 of 1,051 spoken.
- **Nor a second hearing in English:** the sounds came out as "you", "Thank you." and "Bye.", a spoken "Thank you" as "Thank you." too.
- **Speaker detection:** half an hour of silence before or after, very quiet voices and one sample that isn't sound all still gave 2 people. 40 replies of 0.7 s, 3 s apart, gave an error (`noSpeechDetected`); the same replies put one after another gave a person.
- A system voice isn't a person on a call: Shepit's log has how many lines each meeting left out, a count only.

## 13. My calls (not confirmed one by one)

- The newer call wins, whatever the apps; a huddle joined during a Teams call takes its place the same way, while no transcript runs.
- One second try of speaker detection, not more. It hears only the lines, so it is at most as long as the first (an hour of talk took 108 s in a debug build).
- The audio is kept too when the speaker model isn't downloaded: it can then be downloaded and the meeting saved. Someone who never downloads it has the call's side of each meeting on the Mac for 24 hours; the box says so, and Keep failed audio turns it off.
- The panel with the red line stays until a button is pressed, or until the next call's panel takes its place.
- Detect again waits for a running transcript: both use the same part of the Mac.
- The folders Shepit made are removed with `rmdir`, which refuses a folder with anything in it.
- Clear history… deletes `history.log`; the daily removal of old entries doesn't look at it.
- A capital is added only for a rule's word written in small letters from its first letter to its last.
- The tie of a hand-started transcript to a later call has no time limit: Keep recording is there for the rare in-person meeting with a call in the middle.
