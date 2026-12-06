# The Dictionary section's new look, and the dictionary in meetings: design

- **Date:** 2026-12-04
- **Status:** approved by the author on 2026-12-04. The plan review corrected one of Claude's own calls (§4, §9), noted in §9. Changed at the build's first gate on 2026-12-06 by the author's remarks (§4, §6, §9): headings say where the groups apply, and each group which engines use it.
- **Place in the build order:** "Next" item 1 in `docs/future-ideas.md`, "The Dictionary section's look, and whether the dictionary serves meetings" (the author, 2026-12-03). The write-up is "The dictionary: a new look, and meetings too?" under "New ideas".
- **Builds on:**
  - the visual style, `docs/features/specs/2026-11-11-visual-style/`: §5.4 Dictionary and mockup 5; native first, system materials and fonts, SF Symbols, one accent colour, one main button per view;
  - the Dictations and Dictionary design, `2026-11-16-dictations-dictionary-design.md` §6: what the section does today;
  - the Dictations look design, `2026-12-03-dictations-look-design.md`: the rounded groups and the group titles this section takes;
  - the meeting transcription design, `2026-10-17-meeting-transcription-design.md`, which gave meetings "the same prompt as dictation";
  - the settings review design, `2026-11-23-settings-review-design.md`: Settings → Meetings, every key of `settings.json` on one Settings page, and the link icon to another page;
  - the engines design, `2026-10-18-native-app/02-engines.md` §7: what the prompt does for dictation.
- **Drawings:** `2026-12-04-dictionary-look-drawings.html` in this folder, rounds 1 and 2.

## 1. Intent

The Dictionary section is the last part of the window that still looks like its first draft. It is a grouped form: terms and drop phrases as chips, and each replace rule as two text fields that are always open. A rule is saved on Enter or when its field loses focus, so an edit can be lost when the author switches sections. Next to the new Dictations section, it looks old.

It also doesn't say where the dictionary applies. The author thought it served only dictation. In fact it reaches every meeting in full, with no switch:
- every meeting phrase is recognised with dictation's prompt, the style prompt and the terms;
- replace and drop then run on every segment, including other people's words.

Nothing in the section, Settings or the README says so.

This part redraws the section in the style of Dictations: three rounded groups, each with a line that says when and where it works. A rule is edited in its row, with Save. A switch in Settings → Meetings decides whether meetings get the dictionary and the style prompt. It is on by default, so meetings are recognised as today. The author's own drop phrases no longer apply to meetings.

## 2. Decided by the author

Round 1 (2026-12-04), in the order asked.

- **One part** (recommended): the look, and where the dictionary applies. With the switch on, meetings are recognised as today. The check on call recordings (`tools/accuracy/evaluate.py` on meeting clips) is left for later, as an item of its own in `docs/future-ideas.md`.
- **In meetings: terms and replace rules, but not the author's own drop phrases** (the author's choice; Claude had recommended keeping all three, as today). The built-in drop phrases stay in meetings. A drop phrase such as «Дякую» would remove another person's real «Дякую за допомогу» at the end of a segment. The author's file has no drop phrases today.
- **A switch, in Settings → Meetings** (recommended). It is on by default and applies from the next meeting. The Dictionary section says where the dictionary applies and links to the switch.
- **Direction A, three groups, tidied** (recommended). The other directions were B, one list of words (a term and its replace rules in one row), and C, one part at a time with a search.

Round 2 (2026-12-04).

- **The switch covers the style prompt too** (recommended). Off means that a meeting gets nothing of dictation's: no prompt and no replace rules. Its label is "Use the dictionary and style prompt". The style prompt's hint in Settings → Dictation says that it goes to meetings too.
- **A rule is edited in its row, with Cancel and Save** (recommended). Enter saves and Esc cancels. Add rule opens an empty row the same way. The other choices were a small sheet, and the fields always open, as today.
- **What the window and the README say** (recommended, as proposed):
  - a line at the top of the section, "Used in dictation and meetings" or "Used in dictation. Off for meetings", with an arrow to the switch;
  - a grey line under each group that says when and where it works;
  - the switch in Settings → Meetings, and the style prompt's hint in Settings → Dictation;
  - in the README, a table of where each part applies, and the new key.

## 3. Goals, non-goals, anti-goals

- **Goals:**
  - the look of direction A, in the window's style;
  - a replace rule edited in its row, with Save, and nothing lost by accident;
  - a switch for the dictionary and style prompt in meetings, on by default;
  - the author's own drop phrases kept out of meetings;
  - the section, Settings and the README say where each part applies.
- **Non-goals:**
  - measuring the dictionary on call recordings (later, `docs/future-ideas.md`);
  - changing the meeting prompt while the switch is on. WhisperKit still gives English parts the style sentence, and Apple Speech still glues the style sentence to the first term (left open, §10);
  - counting a meeting's replacements in Statistics (only dictation's are counted, as today);
  - a search in the dictionary, a dictionary per meeting or per language, editing a term in place;
  - the Add word dialog itself (⌃⌥D), which stays as it is.
- **Anti-goals:**
  - no change to the format of `dictionary.json`;
  - no change to dictation;
  - no dictionary words or meeting text in a log, a file or `stats.sqlite`;
  - the author's `settings.json` isn't written by code or tests: a file without the new key reads as on.

## 4. The Dictionary section

Drawn as A in round 1 and detailed in round 2.

- **Top bar:** on the right, Add word, the section's main button in the accent colour. It opens the same dialog as ⌃⌥D with nothing selected, as now.
- **Headings that say where the groups under them apply** (§6), larger than the groups' titles:
  - switch on: "Dictation and meetings" over Terms and Replace, then "Dictation only" over Drop;
  - switch off: "Dictation only" over all three, with "Off for meetings" after it as an orange tag, so it is seen at once (the author at the first gate);
  - an arrow after the first heading opens Settings → Meetings, like the arrow from Settings → Meetings to Engines and models.
- **Three groups**, each a rounded group under its title, as Dictations' days are:
  - the title in the headline style, then its count in grey: "Terms · 15", "Replace · 21 rules" ("1 rule"), "Drop · 2" (the author's own phrases);
  - after the count, a small grey tag with the engines that use it: "Whisper only" or "Any engine";
  - under it, one grey line that says what it does and when (§6). A hint on hover says more.
- **Terms:**
  - chips in rows that wrap, in the file's order, as now;
  - "+ add" turns into a field, and Enter adds the term at the end;
  - a chip's × shows on hover and removes the term; dragging a chip onto another changes the order;
  - terms past the prompt limit are dimmed, as now.
- **Replace:**
  - one row per rule, sorted by what is heard: the heard phrase in grey, an arrow, the written one;
  - hover shows a pencil and a trash icon. The trash removes the rule at once, as − does now;
  - a click on the row, or the pencil, opens it in place: two fields, Cancel and Save. Enter saves and Esc cancels. One row is open at a time;
  - a refused rule (an empty side, or a heard phrase another rule has) says why under the row, and the row stays open;
  - Add rule, the last row, opens an empty row the same way;
  - a row left open is dropped, as Cancel would, when another row is opened or the section is left. Closing the window keeps it open as it was, as Dictations keeps its search.
- **Drop:**
  - the author's own phrases as chips, with "+ add" and ×, in no order, as now;
  - the built-in phrases aren't shown. They still work, in dictation and meetings (the author at the first gate: they only confused).
- **As now:**
  - a change is written to `dictionary.json` at once;
  - a hand edit of the file shows within the 2-s check;
  - a broken file makes the section read-only, and the error shows in the bar above every section.

## 5. The dictionary in meetings

- **The setting:** `meetingDictionary` in `settings.json`, `true` or `false`, `true` by default. In the window, it is "Use the dictionary and style prompt" in Settings → Meetings → Transcript, after Language. Its hint: "The style prompt and terms as hints, and replace rules, from the next meeting. Your drop phrases are for dictation only."
- **On (the default):**
  - the prompt is the same as today: the style prompt and the terms. With whisper.cpp on Auto, English parts get only the terms;
  - replace rules run on every segment;
  - only the built-in drop phrases are removed. The author's own drop phrases no longer apply to meetings.
- **Off:**
  - no prompt for any part;
  - no replace rules;
  - the built-in drop phrases only.
- **When it applies:** taken at Start, with the engine and the dictionary, as today. A change applies from the next meeting, and a running transcript keeps what it started with.
- **Not the dictionary:** the meeting's own filters (filler phrases, the microphone's echo of the call) stay as they are, whatever the switch says.

## 6. What the window and the README say

- **The headings:** "Dictation and meetings" and "Dictation only", or "Dictation only" with an orange "Off for meetings" tag (§4).
- **The groups' tags and lines:**
  - Terms, "Whisper only": "Before recognition: the engine is told to expect these words, so it spells them right". The hint on hover says more:
    - the engine reads the style prompt and the first terms, about 200 tokens, so the important ones go first;
    - Whisper is whisper.cpp and WhisperKit; Apple Speech is given the terms too, but they changed nothing in its tests;
    - Parakeet takes none.
  - Replace, "Any engine": "After recognition: what was heard is changed to what you want written". The hint: whole words, any case, the longest phrase first; while the switch is on, "In meetings, other people's words are changed too".
  - Drop, "Any engine": "After recognition: cut when they end a dictation, as the engine invents them on silence".
- **Settings → Meetings:** the switch and its hint (§5).
- **Settings → Dictation, Style prompt:** the hint gains "Also used in meetings while Use the dictionary and style prompt is on (Settings → Meetings)".
- **README:**
  - The Dictionary section gets "Where it applies":

    | | Dictation | Meetings |
    |---|---|---|
    | Style prompt and terms (before recognition) | yes | while `meetingDictionary` is on |
    | Replace rules (after recognition) | yes | while `meetingDictionary` is on, also on other people's words |
    | Your drop phrases | yes | no |
    | Built-in drop phrases | yes | yes |

  - Its description of the window follows the new look: a rule is edited in its row, with Save.
  - The `terms` row names all four engines.
  - The settings table gets `meetingDictionary`.
  - `examples/settings.json` gets the key.

## 7. Structure

- **`ShepitCore`:**
  - `Settings.meetingDictionary`, read and validated like the other switches. Settings → Meetings lists the key, so the test that puts every key on exactly one page still passes.
  - What a meeting uses, as one pure function: from the dictionary, the style prompt and the switch, it gives the prompt, the English prompt and the dictionary to process segments with (the replace rules, and no user drop phrases). `AppHost.meetingServices` calls it at Start.
  - `DictionaryPage`, the section as data, as `DictationPage` and `MeetingPage` are:
    - the headings and the groups under each, by the switch;
    - each group's title, count, engines, line and hint;
    - the rules sorted by what is heard;
    - how many terms fit the prompt.
- **The app:**
  - `DictionarySection` redrawn: the top bar, the headings, the three groups, and the rule rows that open in place;
  - the arrow calls `navigation.openSettings(.meetings)`, as Dictations' "Kept for 30 days" opens History and privacy;
  - `MeetingsSection` gets the switch, and the Dictation page the style prompt's hint;
  - the rounded group is drawn as in Dictations.

## 8. Tests and manual checks

- **Tests first, in `ShepitCore`:**
  - `meetingDictionary`:
    - a file without it reads as on, and `false` is read;
    - any other value is an error that names the key;
    - `examples/settings.json` still passes its test.
  - What a meeting uses:
    - on, the prompt is dictation's, and the English prompt is the terms alone. Replace rules are kept, and the user's drop phrases are not;
    - off, both prompts are empty, with no replace rules and no user drop phrases;
    - with the meeting's dictionary, a built-in phrase is still removed. A user drop phrase is kept in a meeting and removed in dictation.
  - `DictionaryPage`:
    - the headings and the groups' texts in both states of the switch;
    - the counts, one and many;
    - the rules sorted by what is heard, in any case;
    - the count of terms that fit.
- **Manual checks** (numbered in `docs/manual-test-checklist.md` when the plan is written):
  1. The look in light and dark, next to drawing A.
  2. A rule:
     - edited with Save and with Enter, and left with Cancel and with Esc;
     - refused, with its reason;
     - opened, then dropped by leaving the section;
     - added with Add rule, and deleted.
  3. Terms: added, removed and dragged. Terms past the limit are dimmed, checked in a test home with a long style prompt.
  4. Drop: a phrase added and removed; the built-in ones aren't shown.
  5. The arrow opens Settings → Meetings. The switch changes the headings and Replace's hint.
  6. A meeting with the switch on and one with it off. A replace rule fires on another person's words only when it is on, and a drop phrase of the author's is kept in both. Counts and short fragments only (call content is confidential).
  7. An old `settings.json` without `meetingDictionary`: Shepit starts, and the switch is on.
  8. A broken `dictionary.json`: the section is read-only, and the error shows.

## 9. My calls (not confirmed one by one)

- **The key's name** is `meetingDictionary`, next to `meetingLanguage` and `meetingLineTime`. It also covers the style prompt, which has no key for meetings of its own.
- **The switch sits after Language** in Settings → Meetings → Transcript, since both decide how a meeting is recognised.
- **Built-in drop phrases were folded by default** (drawn in round 2, not asked). At the first gate the author had them taken out of the section.
- **The trash removes a rule at once**, with no question, as − does now. A rule is quick to add again.
- **One rule row open at a time.** Opening another drops the first, as Cancel would. Saving it instead could save a half-typed rule.
- **A row left open is dropped** when the section is left, and kept as it was when the window is closed. That replaces today's "may drop it" with one rule.
- **A chip's × also shows on keyboard focus,** so Full Keyboard Access doesn't press a hidden button ("Dictations and Dictionary: left open").
- **Left as they are** ("Dictations and Dictionary: left open"): a term twice in a hand-edited file; text dragged in from another app that equals a term.
- **The group lines are short**, and the hint on hover carries the details and the prompt limit. The author took the texts as proposed.
- **Changed at the first gate** (2026-12-06, the author's remarks on the debug build): the top line ("Used in dictation and meetings") didn't separate clearly what serves meetings and what serves dictation only, and the lines didn't make clear what Terms do and what Replace does; "whisper.cpp and WhisperKit" read as two engines. Now headings group them by where they apply, a tag says "Whisper only" or "Any engine", and each line starts with "Before recognition" or "After recognition". The built-in drop phrases aren't shown: they still work, but only confused. "Off for meetings" is an orange tag: in grey it didn't catch the eye.
- **The arrow's symbol** is `arrow.forward.circle`, as in Settings → Meetings.
- **No search:** the author's dictionary has 15 terms and 21 rules.
- **Version 0.9.0:** a new setting and a new look, as with 0.5.0 and 0.6.0. It is confirmed in the plan.
- **Corrected by the plan review** (2026-12-04): §4 and this section said that closing the window drops an open rule row. The window keeps its views when closed, so the row stays open as it was; leaving the section still drops it.

## 10. Left open, for `docs/future-ideas.md`

- **The check on call recordings**, from the write-up's proposals: variants per part of the dictionary, meeting-shaped clips with hand-corrected references, near-silence, Ukrainian and English on Auto, three engines. Report counts only.
- **The prompt while the switch is on:** WhisperKit gives English parts the Ukrainian style sentence too, and Apple Speech splits the prompt on ", ", so the style sentence is glued to the first term. Fix after the check, if it shows a difference.

## 11. The state today

From `DictionarySection`, `DictionaryRules`, `AppHost.request` and `AppHost.meetingServices` (2026-12-04):

- **The section:**
  - the top bar has only Add word, on the right;
  - a grouped `Form` with three parts:
    - "Terms: words the engine should know": chips, "+ add", × on hover, drag to reorder, terms past the limit dimmed;
    - "Replace: heard → written": two text fields per rule, always open, with − and a last empty row with +, saved on Enter or when the field loses focus;
    - "Drop: phrases removed from every result": chips.
  - The hints name whisper.cpp and WhisperKit, and not Apple Speech or the meetings.
- **Meetings:**
  - each phrase is recognised with `AppHost.request`, whose prompt is the style prompt and the terms; with whisper.cpp on Auto, English parts get the terms only;
  - `DictionaryRules.process` then runs on every segment with the whole dictionary: the built-in and the author's drop phrases, then the replace rules. Nothing of it is counted in `stats.sqlite`;
  - the dictionary is taken at Start; no setting, Settings page or README line mentions any of it, and no test covers it.
- **The engines:**
  - whisper.cpp takes the prompt as `initial_prompt` (English parts: the terms only);
  - WhisperKit takes it as prompt tokens, always with the style sentence;
  - Apple Speech splits it on ", " into contextual strings;
  - Parakeet takes none.
- **The author's dictionary** (counts only): 15 terms, all in Latin script, and all of them fit the prompt (about 63 of 200 tokens with the style prompt). It has 21 replace rules, 19 of them from Cyrillic to Latin, and no drop phrases.
