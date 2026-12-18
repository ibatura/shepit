# Known bugs, fixed together: design

- **Date:** 2026-12-18
- **Status:** first draft. Round 1 of questions (§2) asked on 2026-12-18, not answered yet; §4–§11 are written as if every answer is the one recommended.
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
| A meeting not split into people | Not proven for that meeting. Found: speaker detection gives nobody, with an error, when no one speaks for 2 s within any 10 s (a fixed limit in FluidAudio). Any failure shows as a notice that goes in a few seconds. One sample that isn't sound, the earlier suspect, doesn't break it |
| «Увага на екран» at the end of two meetings | Not an invention: Whisper mishears «Угу, бувайте». 13 of 32 such goodbyes came out as «Увага на екран!» |
| On a new install a meeting can't start before the first dictation | Only a dictation asks macOS for the microphone |

## 2. Asked of the author, round 1

1. **What a transcript started by hand belongs to** (§4.1). Recommended: to the call running when it starts, as now, or else to the first one that starts while it records. It also belongs to the call of an app set to Off: Off then means "no offers". After Keep recording, the next end of a call asks again.
2. **Call audio when nobody was told apart** (§4.2). Recommended: still never kept. Detection gets a second try on the lines' audio alone, and a failure says so on the panel and in the note. The other answers: keep only such a meeting's audio, as failed dictations are kept (`failedAudioHours`, 24 h), with a button that detects again; or keep every call's audio for a while.
3. **macOS's microphone prompt during a start from the call panel** (§7). Recommended: the transcript waits and starts by itself once the microphone is allowed. The other answer: it starts with the call's sound alone, and the microphone joins when allowed.
4. **«Увага на екран»** (§4.3). Recommended: an entry that is only these words is left out of the note. The other answers: write «Угу, бувайте» in its place; or leave it to Next item 4.
5. **Left as they are** (§11): seven bugs not worth a fix, or not bugs.
6. **Version 0.14.0.**

Also asked: which meeting wasn't split into people, and whether its row in `stats.sqlite` may be read (counts only); and whether Start was pressed before joining, or Keep recording, in the meeting that didn't stop.

## 3. Goals, non-goals, anti-goals

- **Goals:** every bug on the list fixed, with a test where it can have one, or marked in `docs/future-ideas.md` with why not.
- **Non-goals:**
  - how phrases are cut and decoded, and the quality of recognition as a whole (Next item 4);
  - what "Left out on purpose" in `docs/future-ideas.md` names: structure leftovers, performance points, one voice split in two, entries cut mid-sentence;
  - the hints of the whole window in one style (Next item 16): a long phrase gets a plain hint here.
- **Anti-goals:** no network; no call audio kept past the transcript; no text of a call in a log; no schema change; no change to the author's `settings.json`.

## 4. Meetings

### 4.1 The end of a call (`CallOffer`)

- A transcript started by hand with no call running takes the first call confirmed while it records, and ends with it: "Call ended" with its countdown and Keep recording, as for any other.
- An app set to Off brings no offer and no automatic start, as now. Its microphone is watched all the same, so a transcript started by hand ends with its call.
- Keep recording answers that one end. Once a call is confirmed again, its end asks again. With no call after it, the transcript runs until Stop, as now.
- A browser or Slack holding the microphone with no call seen no longer starts the stop countdown over at each repeated look.

### 4.2 People who were not told apart

- **A second try.** When detection on the call's whole audio gives nobody or fails, it runs once more on the lines' audio alone, one after another (`Voices.speech` does this for the microphone already). Short replies then fill the 10-s window.
- **It says so.** With call lines and nobody told apart, the "Transcript ready" line has "people not told apart" in place of "N people", and the note ends with `⚠ Speakers not detected: <why>`, which the meeting's page shows as it does the other ⚠ lines. The same line says so when the speaker model isn't downloaded, the call's audio couldn't be written, or detection failed twice.
- The call's audio is deleted as today.

### 4.3 Words nobody said

- **«Увага на екран»** alone in an entry is left out of the note, in meetings only; in a longer sentence it stays, and dictation isn't touched.
- **The dictionary read back.** On a chime Whisper writes the prompt's terms ("pull request, code review, GitHub"). An entry that is only two or more of the dictionary's terms, in their order, is left out.
- **A lone thank-you** («Дякую», "Thank you", with the same words in other forms) is left out only when the voice detector hardly took it for a voice: the mean probability over the phrase is under 0.62. Whisper's own doubt can't tell: §12.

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

- **A minimized window** goes on being refreshed, so Home is current when it comes back.
- **The arrows** are drawn again when the meetings or the people change.

## 10. Structure, tests and manual checks

- **`ShepitCore`:** the changes to `CallOffer`, `MeetingSession`, `MeetingNote`, `MeetingStore`, `SQLiteFile`, `NameImport`, `Dictionary` and `RuleEdit`, each with its tests first. `PhraseCutter` gives a phrase its mean voice probability.
- **The app:** asking for the microphone, the warnings' buttons, the hints, the window's refresh.
- **Tests' preferences:** suites live in a temporary folder, so nothing is left in `~/Library/Preferences` (8,508 files, 28 MB there on 2026-12-18). The old files are the author's to delete.
- **Manual checks** (a letter of their own in the checklist): Start before joining, then leave; Keep recording, then leave again; an app set to Off; a meeting with only short replies; the microphone prompt on a fresh user account or after `tccutil reset`, run by the author; Start on the panel with the name dialog open; the minimized window; the narrow window in both languages.

## 11. Left as they are

| Bug | Why |
|---|---|
| "Transcript ready" and "Call ended" shown with offers off | They are about a transcript the author started, and §4.1 needs the second |
| The Teams pre-join title ignored in English only | The title in other languages isn't in the app's files, so it can't be found or checked here; the author's Teams is in English |
| Speech in the first seconds after Start on a pre-join screen | Most likely as designed: the pre-join screen has Teams' mute control, and what is said while muted is left out. A check for the author says whether it is |
| "[olena]" in a hand-made note shown as «ОЛЕНА» | One person has one name in the window; Add notes… doesn't rewrite the author's file |
| Text dragged from another app that equals a term moves that term | Harmless, and telling the two apart needs a file type of Shepit's own |
| A line break in a hand-edited replace value | Already harmless in a note: an entry's text is put on one line. In dictation it is of use |
| AppKit's reentrant table warning | Looked for with a time limit. If it comes from SwiftUI's own `List`, it stays, with what was found |

## 12. What was measured (2026-12-18, synthetic audio only)

- **Which transcripts stop** (a replay of `CallOffer`): started during the call, 13 s after its end; started 20 s before it, never; with Keep recording at a drop in the middle of the call, never.
- **Goodbyes** (a Ukrainian system voice, cut as a meeting cuts it, `large-v3`, Ukrainian): «Угу, бувайте» came out as «Увага на екран!» 13 times of 32. With «Бувайте!» in the prompt, spoken goodbyes had 27 errors of 99 instead of 40; that is for Next item 4.
- **Sounds that aren't speech** (98 system and Teams sounds, noise, clicks, hum): 38 passed the voice detector as phrases. Whisper gave nothing for 32 of them, «Дякую!» for 6 without a dictionary prompt, and the dictionary's terms for 6 with one.
- **Whisper's doubt doesn't separate them:** the no-speech probability was 0.000 everywhere; the average log probability was −0.16 to −0.32 for an invented «Дякую!» and −0.16 to −0.22 for a spoken one.
- **The voice detector's mean does, mostly:** invented 0.53–0.68, spoken 0.65–0.74. Under 0.62: 5 of 8 invented (two more stood at 0.62), none of 30 spoken.
- **Speaker detection:** half an hour of silence before or after, very quiet voices and one sample that isn't sound all still gave 2 people. 40 replies of 0.7 s, 3 s apart, gave an error (`noSpeechDetected`); the same replies put one after another gave a person.
- A system voice isn't a person on a call: the numbers of §4.3 are checked again on the author's next meetings, in counts only.

## 13. My calls (not confirmed one by one)

- One second try of speaker detection, not more. It hears only the lines, so it is at most as long as the first (an hour of talk took 108 s in a debug build).
- "people not told apart" counts a meeting with at least one call line and none placed. Lines left out while others are placed stay with Next item 14.
- The folders Shepit made are removed with `rmdir`, which refuses a folder with anything in it.
- Clear history… deletes `history.log`; the daily removal of old entries doesn't look at it.
- A capital is added only for a rule's word written in small letters from its first letter to its last.
- The tie of a hand-started transcript to a later call has no time limit: Keep recording is there for the rare in-person meeting with a call in the middle.
