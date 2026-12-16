# A language for each meeting: design

- **Date:** 2026-12-14
- **Status:** approved by the author on 2026-12-14, with the switch's name changed (§2, round 4). Changed by the plan review on 2026-12-14 (§6, §9, §10, §11): no pick after the panel has gone, a pick in the 🎙 menu becomes the call's, and the running meeting's language lives in the session. Changed at the Task 6 gate on 2026-12-15 (§2, round 5): Not this call drops the pick, and the live transcript and each meeting's page name the language.
- **Place in the build order:** "Next" item 8 in `docs/future-ideas.md`, "A language for the next meeting only". The write-up is "A main language, and another for one meeting" under "New ideas". The questions changed the idea: there is no "next meeting" language. Instead, each meeting gets a language when it starts (§2, round 2).
- **Builds on:**
  - the settings review design, `2026-11-23-settings-review-design.md`: Settings → Meetings with the Calls part, Auto · Offer · Off per app, rules by meeting name (§7), and the 🎙 menu in groups (§6);
  - the call offer design, `2026-11-12-call-offer-design.md`: the panel, its states and its countdowns;
  - the visual style, `docs/features/specs/2026-11-11-visual-style/`: native controls, one main button per view;
  - the meeting transcription design, `2026-10-17-meeting-transcription-design.md`: a meeting is recognised phrase by phrase, each up to 25 s.
- **Drawings:** `2026-12-14-meeting-languages-drawings.html` in this folder, round 3. Rounds 1 and 2 were drawn as text in the question cards. Their options are written down in §2.

## 1. Intent

The author speaks Ukrainian on most calls. For an English call they switch the meeting language to English. Then they forget to switch it back, and the next calls are recognised as English. The same happens after switching away from Auto-detect. Today Shepit has one meeting language, `meetingLanguage`. It can be changed in the 🎙 menu and in Settings → Meetings, and a transcript reads it once, at Start.

This part keeps that language as the **main language** and lets a meeting have another one without changing it:
- **Settings:** a call app, or a rule by meeting name, can have a language of its own. For example, Google Meet is always in Ukrainian, and Teams' «Sync with US» is in English.
- **Each meeting:** the call panel, the name dialog at Start and the 🎙 menu while recording choose the language of that meeting only. When it stops, nothing is left to switch back.
- **The switch:** all of this sits behind one switch in Settings → Meetings, **Language for each meeting**, off by default. With it off, Shepit is as today.

## 2. Decided by the author

**Round 1 (2026-12-13).** The questions were about a language "for the next meeting only", as the idea had it.
- **Where:** first asked as options for the 🎙 menu. The author found the first drawings unclear and asked for options built on today's Meeting language submenu. In the second form there were three options:
  - (a) Meeting language works for one meeting, and the main language lives in Settings. Claude recommended this one.
  - (b) A separate item, Next meeting only.
  - (c) Both in one submenu, under a separator.

  The author chose (b). Then the author added: the item is turned on in Settings, because someone whose meetings are all in one language has no use for it. *Replaced in round 2.*
- **How it shows** (multiple choice): the author took all four options. They were the 🎙 menu and Home, the call panel, the start message and the recording line, and a mark on the menu bar icon. Claude had recommended the first three. *What still applies after round 2 is in §7.*
- **What counts as the next meeting:** any transcript that starts (recommended). *Moot after round 2.*
- **Dictation:** no one-time language for dictation (recommended). Dictation is short and its text is seen at once. The 🎙 menu's Dictation language stays as it is.

**Round 2 (2026-12-14).** The author asked for a language in the rules too, "Chrome only Ukrainian, Slack only Ukrainian". They also asked to think again about "next meeting", which they didn't much like.
- **This meeting, not the next** (recommended). No language is set ahead of time. The language is chosen when a meeting starts: on the call panel and in the name dialog. While the meeting records, it can be changed in the 🎙 menu, from that moment on. When the meeting stops, the main language is back, because it was never changed. The other options were the round-1 "Next meeting only" item, or rules alone with no per-meeting choice.
- **A language per app and per rule** (recommended). Each app in Settings → Calls has a language, Main language by default. Each rule by meeting name has one too, the app's language by default. A rule wins over its app. The other options were a language only in the rules, with a new match "any name" for a whole app, or only per app.
- **One switch for all of it** (recommended). It is called "Language for each meeting" and is off by default. With it off, Shepit has one meeting language, as today. With it on, Shepit shows the language per app and rule, and the choice for each meeting. The other option was a switch for the per-meeting choice only, with app and rule languages always shown.

**Round 3 (2026-12-14), drawn.**
- **The language on the call panel: A, a menu button left of the two buttons** (recommended). The other option, B, was a small menu in the grey status line.

**Round 4 (2026-12-14), at the spec's approval.**
- **The switch is called "Language for each meeting"** (recommended). The author found the draft's "Meetings in several languages" didn't say what it does. The other options were "Choose the language per call", "Languages by app, rule and meeting" and "Meetings in other languages too". Its key is `languageForEachMeeting`.

**Round 5 (2026-12-15), at the Task 6 gate on the installed app.**
- **Not this call drops the panel's pick.** The author picked Ukrainian on the panel, pressed Not this call, then started by hand, and got Ukrainian: "По-моєму, ні." A later start for that call gets §5's language (§6).
- **The live transcript names the language**, and so does the running row of the Meetings list (§7). The author changed the language in the 🎙 menu and found it nowhere in the live transcript.
- **Each meeting keeps its language**: in the note, and as a chip on the meeting's page next to the app, the date and the minutes (§7). The author asked for it. Claude recommended words ("English"); the author's other idea was codes ("EN"); the author chose words, as the menu and Home name it.

**Round 6 (2026-12-15), after the installed app's tests (all passed).**
- **The note's line in words, with an arrow and the time of each change:** `language: Ukrainian → English (10:12) → Ukrainian (10:31)`. The author found `uk, en` hard to read and asked for the times: "Це обов'язково."
- **The meeting's page: a timeline strip (C)**, drawn with two other options: (A) a line under the chips, which Claude recommended, and (B) a chip with a divider in the transcript at each change. The author: "Беремо останній пункт С". Where a stretch is too narrow for its name, only its colour shows, and hovering names it.

## 3. Goals, non-goals, anti-goals

- **Goals:**
  - a main meeting language that a one-off call doesn't change;
  - a language per call app and per rule by meeting name;
  - the language of a meeting chosen on the call panel, in the name dialog, or in the 🎙 menu while it records;
  - every place that shows a running or offered meeting names its language, while the switch is on, and so does a finished meeting's page (round 5);
  - all of it behind one switch, off by default.
- **Non-goals:**
  - a one-time language for dictation (round 1);
  - a language set ahead of time for "the next meeting" (round 2);
  - a mark on the menu bar icon: nothing waits any more (§11);
  - the language in `stats.sqlite` (the note and `meetings.sqlite` keep it since round 5);
  - recognising a finished meeting again in another language (it needs the audio, which is deleted: "A past meeting redone from its audio" under "New ideas");
  - a rule's choice "the app's choice" for Auto · Offer · Off, so that a rule can set only a language (§11);
  - Auto-detect's mix-ups between Ukrainian and English ("Investigate: the meeting language Auto mixes Ukrainian and English" under "New ideas").
- **Anti-goals:**
  - with the switch off, nothing changes: not the menu, not the panel, not Home, not Settings, not the language a meeting gets;
  - an old `settings.json` reads as before, and the switch reads as off;
  - the author's `settings.json` isn't written by code or tests;
  - no meeting name or language in a log.

## 4. The switch and the main language

In Settings → Meetings → Transcript, right under the language:

- **Language for each meeting**: a switch, `languageForEachMeeting`, off by default. Hint: "Each call app and rule can have its own language, and you can pick one for a meeting on the call panel, at Start and in the 🎙 menu".
- With the switch on, the language picker above it is titled **Main language**. Its hint becomes "For meetings that no call app or rule gives a language. Auto-detect handles calls that switch between Ukrainian and English". With the switch off, it is "Language" with today's hint.
- The 🎙 menu's **Meeting language ▸** stays as it is, outside a recording: it changes the main language (`meetingLanguage`).
- **Turning the switch off** keeps the apps' and rules' languages in the file, but Shepit doesn't use or show them. Turning it on again brings them back. A transcript already running keeps its language.
- **Auto-detect** is one of the three languages, everywhere: as the main language, for an app or rule, and for one meeting.

## 5. A language per app and per rule

Settings → Meetings → Calls, only with the switch on (drawing, round 3):

- **Each app's row** gets a language menu after Auto · Offer · Off. The menu offers Main language, Ukrainian, English and Auto-detect, and Main language is the default. The row's hint stays as it is.
- **Each rule's row** gets a language menu after its choice. The menu offers App's language, Ukrainian, English and Auto-detect, and App's language is the default. An Add rule row starts with App's language.
- The rules' footer adds: "A rule's language, if it has one, wins over its app's."
- **Which language a meeting gets**, before anyone chooses one for it:
  1. the first rule of the call's app that matches its name, if that rule has a language. The first rule that matches decides both things: what Shepit does, and the language;
  2. else the app's language, if it has one;
  3. else the main language.

  As today, an app set to Off ignores its rules. Its own language still applies to a transcript started by hand in that app. A transcript with no app found gets the main language.
- **The 🎙 menu's language** (§6) and the panel's (§6) win over all three.
- Slack: the list follows `CallApp.allCases`, so once the `slack-calls` branch is merged Slack gets a row with a language too (§13).

## 6. This meeting's language

Only with the switch on. Each place offers Ukrainian, English and Auto-detect, with a tick on the current one.

- **The call panel** (Offer and Auto, drawing round 3, A). A menu button left of the two buttons shows the call's language, for example "English ⌄", worked out as in §5.
  - Picking another language changes only this call's language. It doesn't start, stop or hold anything, and the countdown goes on.
  - Start transcript, Start now, the auto-start's end of the countdown, and Home's Start transcript for the same call all start the transcript in that language.
  - **Not this call** and **Don't record** drop the pick: a later start for that call, by hand or from Home, gets §5's language (round 5).
  - If the auto-start's countdown ends while the menu is open, the transcript starts in the language shown. The menu closes with the panel, and the 🎙 menu changes the language from then on. (The panel is hidden before the transcript starts, so a pick can't reach it any more: plan review, 2026-12-14.)
  - The Call ended and Transcript ready panels have no language.
- **The name dialog at Start** (Start meeting transcript in the 🎙 menu, Home, the meeting hotkey) gets a second row under the name: **Language ⌄**.
  - It is filled as in §5, from the app and name found.
  - While the dialog is open and a later look fills in the name (and the app, if Start found none), the language follows them, until the author picks one by hand.
  - If the call of the same app has a language picked on its panel (or in the 🎙 menu), the dialog starts with that one.
  - Cancel starts nothing and changes nothing.
  - Without the dialog (Ask for the meeting name off, or a file name without `{title}`), the transcript gets the language of §5.
- **The 🎙 menu while a transcript records.** In place of the greyed Meeting language, there is **This meeting's language: English ▸**.
  - Picking a language changes the running transcript from that moment on. Every phrase recognised after the pick uses it, including phrases already recorded and still waiting in the queue. Phrases already recognised stay as they are.
  - The main language doesn't change.
  - The pick also becomes the call's, so Home's Start for the same call after a Stop starts in it.
  - A phrase being recognised at the moment of the pick keeps the old language.
  - While the transcript is finishing or detecting speakers, the item is greyed, as Meeting language is today.
- **After the meeting:** nothing to undo. The next meeting gets its language from §5 again.

## 7. What shows the language

Only with the switch on. Each place names the language every time, whether or not it is the main one, so the author sees it before the transcript starts and while it runs:

- **The call panel:** its language button (§6).
- **"Meeting transcript started":** the panel's message has "Language: English" in its detail line, before any start notices.
- **The 🎙 menu's recording line:** "⏺ Recording · Sync with US · 12:34 · English".
- **Home:**
  - the row of a call found: the hint "Teams · English", the language after the app;
  - the recording card's detail: "Sync with US · Teams · English".
- **Meetings** (round 5):
  - the running transcript's page: a **Language** tile after Your microphone, "English";
  - the list's running row: "Recording · 12:34 · Teams · English".
- **After the meeting** (round 5). This part doesn't need the switch: what a note has is shown.
  - The note's front matter gets `language: English` after `app`, written at Start while the switch is on (round 6: the language's name, not its code). When its phrases were recognised in another language than it started in, the line is set when the transcript stops, or Shepit quits during it (code review), to every language they used, in order, each after the first with the clock time of its first phrase: `language: Auto-detect → English (10:12)`. A pick no phrase used, such as a mis-click put right, isn't written (task review), nor one whose phrases gave only noise or filler (code review). A transcript cut short by a crash keeps the line it started with.
  - `meetings.sqlite` keeps it, read from the note as the app and the name are: a `language` column in the meetings table (store version 4). Meetings listed before have none.
  - The meeting's page shows a **timeline strip** under its chips (round 6), as wide as the page: one stretch per language, as long as the time it lasted, in the language's colour (Ukrainian, English and Auto-detect each one of their own; a name it doesn't know, grey). A stretch wide enough shows the language's name. Each stretch is at least 8 points wide, so a language used for less than the note's minute (English in the first seconds, then Ukrainian in the same minute) still shows and can be hovered; the rest of the width goes by time. The clock time of each stretch's start is under it where it fits, and the meeting's end at the right. Hovering a stretch shows "English · 10:12–10:31"; VoiceOver reads the strip as one line, "Languages: Ukrainian from 10:00, English from 10:12". A meeting with one language gets one stretch. No strip for a meeting without a line. The list's rows stay as they are.
  - A line from before round 6 (`auto, en`, codes without times), or one with a time Shepit can't read, shows its languages in equal stretches without times. Times out of order or past the end are held between the one before and the end (task review).

## 8. The settings file

- `languageForEachMeeting`: `true` or `false`. Missing means `false`.
- `callLanguages`: an object from an app (`Teams`, `Zoom`, `Meet`, and `Slack` once merged) to `uk`, `en` or `auto`. An app missing from it uses the main language, and missing as a whole means `{}`. Settings writes only the apps that have a language: choosing Main language removes the app.
- `callRules[].language`: `uk`, `en` or `auto`, optional. Missing means the app's language. Settings writes it only when it is set.
- `meetingLanguage` is unchanged: it is the main language.
- **Validation:** errors read as today's do. Examples: `"callLanguages" must be an object from an app (Teams, Zoom, Meet) to uk, en or auto`. The `callRules` message also names `language (uk, en, auto)`.
- `examples/settings.json` and the README's settings table get the three keys.

## 9. Structure

- **`ShepitCore`:**
  - `Settings`: `languageForEachMeeting`, `callLanguages`, and `CallRule.language` with its file reading.
  - `Settings.callLanguage(app:name:)`: the language of §5. With the switch off, it is always `meetingLanguage`.
  - `CallOffer`:
    - the call keeps the language picked on its panel, through a new event `.languageChosen(String)`;
    - `language(app:name:_:)` works out a meeting's language when asked: nil with the switch off, else the call's pick when the call is of that app, else §5's. The panel, Home, the panel's starts and a start by hand all use it (thermo-nuclear review). `language(_ settings:)` is the call's own. It isn't kept in `Panel`, so a change of settings during a call shows at once (plan review);
    - `Effect.start` carries the call's language, nil with the switch off;
    - `Current` (Home's call row) carries the language.
  - `LiveMeeting.language`: nil with the switch off.
  - `MenuModel`: the recording line, and This meeting's language with a new `AppAction.setThisMeetingLanguage(String)`.
  - `HomeModel`: the call row's hint and the card's detail.
  - `MeetingNote`: `frontMatter(…, language:)`, `Parsed.language`, and the front matter's `language` line set at the end (round 5).
  - `MeetingSession`: the languages used, in order; at stop, a change is written to the note's `language` line (round 5).
  - `MeetingStore`: version 4, `meetings.language`; `Meeting.language` (round 5).
  - `MeetingPage`: `languageStrip` (round 6, in place of round 5's chip), and the running row's language (round 5).
  - `MeetingNote.settingLanguage`: the line from the languages and the times they started (round 6).
- **The app:**
  - `CallPanel`: the language menu button. It sends `.languageChosen`. The panel is hidden before the transcript starts, so after that only the 🎙 menu changes the language.
  - `askMeetingName`: the Language row; it returns the name and the language.
  - `startMeeting(…, language:)`: the language comes in from the caller, `CallOffer.language`. Without one (the switch off), it is `callLanguage`'s, the main one.
  - The running meeting's language is `MeetingSession.language`, on the main actor. The session reads it for each phrase it sends to recognition (plan review: this replaces a lock-protected value).
  - `perform(.setThisMeetingLanguage)`: changes it, makes it the call's pick, and refreshes the menu and Home.
  - `MeetingsSection`: the switch and the picker's title.
  - `CallsSection`: the two language menus. `SettingsModel` gets the new keys on the Meetings page.
  - `MeetingsView`: the running transcript's Language tile (round 5).

## 10. Tests and manual checks

- **Tests first, in `ShepitCore`:**
  - `callLanguage(app:name:)` in every case: the switch off; a rule with and without a language; two rules that match; the app's language; an app set to Off; no app;
  - reading and validating the new keys, an old file without them, and `CallRule` with and without `language`;
  - `CallOffer`: the call's language with the switch on and off; `.languageChosen`; `.start` with the chosen or the worked-out language; a name that arrives later and changes the language; `Current.language`;
  - `MenuModel` (the recording line, This meeting's language, greyed while finishing, as today with the switch off), `HomeModel`;
  - `SettingsModel`: every key on exactly one page, the new ones too.
  - `MeetingSession`: the language a phrase is sent with, before and after a change (this replaces the app test of a lock-protected value); the note's `language` line after a change, and none written without one (round 5).
  - `MeetingNote`: the front matter with and without a language, reading it, and setting the line (round 5).
  - `MeetingStore`: the language read from a note, kept and given back; an older file upgraded (round 5).
  - `MeetingPage`: the strip for one language, for changes (shares, times, the end), for a line from before round 6, for an unknown name, for a meeting past midnight, and none without a line; each stretch's width, a stretch shorter than the note's minute included; the running row (round 5, 6).
  - `CallOffer`: Not this call and Don't record drop the pick (round 5).
- **Manual checks**, numbered in `docs/manual-test-checklist.md` by the plan, letter F:
  - with the switch off, Settings, the menu, the panel and Home are as today;
  - the switch on: the Calls menus and Main language. An app's or a rule's language is written to the file and read back;
  - an offered call with a rule's language: the panel shows it, the note is in that language, and the next call gets the main language;
  - an offered call with a language picked on the panel, and an auto-started one picked during its countdown;
  - Start by hand with the name dialog: the language filled from the call, changed, and Cancel;
  - the 🎙 menu while recording: the language changed, the recording line and Home show it, and later phrases are in the new language;
  - the switch turned off and on again with languages set.

## 11. My calls (not confirmed one by one)

- **No mark on the menu bar icon.** The author chose one in round 1, for a language that waited for the next meeting. With the language chosen at the meeting's start, nothing waits, so there is nothing to mark. A running transcript already has its dot.
- **The language is named every time**, whether or not it is the main one (§7). Round 1 had it only when it wasn't the main one, but then the author can't tell "main" from "not looked at".
- **The first rule that matches decides the language too** (§5), as it decides Auto · Offer · Off. A rule meant only for a language keeps its own Auto · Offer · Off.
- **An app set to Off** ignores its rules for the language too, as it does for the choice. Its own language still serves a transcript started by hand.
- **A language picked while the menu is recording applies to the phrases still waiting**, not only to the speech that follows. The author usually notices the wrong language in the first minute, and those phrases are in the new language too.
- **The panel's countdown goes on** while its language menu is open. If it ends, the transcript starts in the language shown (§6).
- **The main language stays in the 🎙 menu** as Meeting language, as today.
- **The note's `language` line holds the languages' names** (round 6; round 5 wrote codes). It is written only while the switch is on (§4's anti-goal), and changes are written once, at stop. A change's time is the clock time of the first phrase recognised in it, not of the pick: phrases already waiting take the new language too (§6), so that is where the note's text changes language. Times are to the minute.
- **Key names:** `languageForEachMeeting` (after the switch's label), `callLanguages`, and `language` in a rule.

## 12. The state today

- `meetingLanguage` (`uk`, `en`, `auto`; default `auto`) is in Settings → Meetings → Transcript as Language, and in the 🎙 menu as Meeting language. That item is greyed while a transcript is active (`MenuModel.build`). `AppAction.setMeetingLanguage` writes it to `settings.json`.
- `AppHost.startMeeting(title:app:mute:fromCall:)` reads `settings.meetingLanguage` once and builds `meetingServices(language:)`. Every phrase of the meeting uses that `TranscriptionRequest.language`. With Auto-detect, a phrase heard as Russian is recognised again as Ukrainian (`MeetingLanguage`).
- The call panel (`CallPanel`, `CallOffer.Panel.text`) has a title, a status line, a countdown bar and two buttons. It is 320 pt wide, and a click works while another app is active.
- The name dialog (`askMeetingName`) is an `NSAlert` with a combo box. It is shown only with `meetingAskTitle` on and `{title}` in the file name.
- Rules by meeting name (`CallRule`: app, contains or is, text, then) decide only Auto · Offer · Off. `callChoice(app:name:)` takes the first that matches, and ignores them for an app set to Off.

## 13. With the other branches

- **`claude/interface-language-b11f8b`** moves every UI string into `app/Resources/Localizable.xcstrings`, and its `make test` fails on a string without Ukrainian. Whichever of the two branches merges second adds this part's new strings to the catalog, with their Ukrainian. The plan lists the strings.
- **`slack-calls`** adds `CallApp.slack` and changes `CallsSection`, `CallOffer`, `Settings` and their tests. Whichever merges second rebases. Slack's row gets its language menu from `CallApp.allCases`, and `callLanguages` accepts `Slack` with nothing more.
- Conflicts are likely in `CallsSection.swift`, `MeetingsSection.swift`, `CallOffer.swift`, `MenuModel.swift`, `SettingsValidation.swift`, `docs/future-ideas.md` and `docs/manual-test-checklist.md`.
- The version is set by merge order, near the end.
