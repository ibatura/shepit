# A language for each meeting: implementation plan

**Goal:**
- `meetingLanguage` stays the main meeting language. With the switch **Language for each meeting** (`languageForEachMeeting`, off by default) on:
  - each call app and each rule by meeting name can have a language;
  - each meeting's language is chosen on the call panel, in the name dialog at Start, or in the 🎙 menu while it records, and applies to that meeting only;
  - the panel, the start message, the menu's recording line and Home name the language.
- With the switch off, Shepit is as today.

**Architecture:**
- **`ShepitCore`:**
  - **`Settings`:** `languageForEachMeeting`, `callLanguages` (`[CallApp: String]`) and `CallRule.language` (`String?`).
    - `firstRule(app:name:)` is shared by `callChoice` and the new `callLanguage(app:name:)`.
    - `callLanguage` gives the first matching rule's language, then the app's, then the main. With the switch off it gives `meetingLanguage`.
    - `languageTitle(_:)` gives a language's title.
  - **`MeetingSession.language`:** a var whose first value comes from `MeetingConfig.language`. `pump()` reads it for each phrase, and `MeetingServices.transcribe` takes it as a third argument.
  - **`CallOffer`:**
    - the call keeps the language picked on its panel, `picked`, set by `.languageChosen`;
    - `language(_ settings:)` gives the call's language, worked out when asked: nil with the switch off or no call, else `picked ?? callLanguage(app:name:)`;
    - `Effect.start` carries `picked`, nil when none.
  - **The 🎙 menu and Home:** `LiveMeeting.language` (nil with the switch off), `Current.language`, `MenuModel` (the recording line, This meeting's language, `AppAction.setThisMeetingLanguage`) and `HomeModel` (the call row and the card).
- **The app:**
  - `startMeeting(title:app:…, language: String? = nil)` starts with `language ?? settings.callLanguage(app:name:)`, and `meetingServices` sets the session's language on each phrase's request.
  - `askMeetingName` gets a Language row, and `CallPanel` gets the language button (`show(_:language:onLanguage:…)`).
  - `perform(.setThisMeetingLanguage)` sets `meeting.language`, and the call's pick too.
  - Settings: `MeetingsSection` (the switch, Main language) and `CallsSection` (the app and rule menus, `setCallLanguage`).

**Spec:** `docs/features/specs/2026-12-14-meeting-languages-design.md` ("the spec"; section numbers refer to it). Approved by the author on 2026-12-14. The plan review changed it in three places (see "What the plan review found").

**Branch:** `claude/next-meeting-language-e74e64`, from `main` at 18917a0 (v0.10.0). It holds the spec (f3a6246, e4ecc30) and its drawings.

## Execution notes

**Two other branches touch the same app** (spec §13). `slack-calls` owns the main checkout and its build is the Shepit installed now. The author still has to run its manual checks H1–H10 with that build. `claude/interface-language-b11f8b` also waits to install its build. Nothing here is done in the main checkout. Every install or quit of Shepit is asked first, saying whose build it replaces.

**Looking without installing.**
- `app/.build/debug/Shepit panel-test` shows the call panel's states beside the installed Shepit, without quitting it (Tasks 0 and 5).
- The Task 5 gate is on the debug build (`swift build --package-path app`, then `app/.build/debug/Shepit`), with `DICTATION_HOME` on a test home. The installed Shepit must be quit first, since both would take the hotkeys. Claude asks the author to quit it, because a transcript may be running.
- The test home has no models. They live in the author's `~/.local/share/dictation/models` and are not linked. A bare debug binary also has no System Audio Recording. So that gate looks only at what needs no transcript (F1, F2, F9, F10's settings). Transcripts are checked in Task 6.

**The test home** is made in the scratchpad: `.config/dictation/settings.json` from `examples/settings.json`, with `launchAtLogin` false (the debug binary would register itself), `languageForEachMeeting` on, Google Meet in Ukrainian and a Teams rule «contains Sync» in English. A copy with neither new key serves F1 and F10. Never the author's own `~/.config/dictation` or `~/.local/share/dictation`.

**Two gates:**
- Task 5: the looks on the debug build and `panel-test` (F1, F2, F9, F10). Claude asks before quitting the installed Shepit.
- Task 6: the installed app on real calls (F3–F8, and F1 and F10's transcripts). Claude asks before installing, since it replaces the `slack-calls` build. The author picks the moment, after H1–H10 or between them.

**Tasks 1 and 2 are risky.** Task 1 changes how `callRules` is read: an old file's rules must read as before. Task 2 changes what every meeting is recognised with. The reviewers read every caller of `callChoice`, `CallRule.init`, `MeetingServices.transcribe` and `startMeeting`. They check that with the switch off every meeting gets `meetingLanguage`, as it does today. They also check that dictation's `settings.language` never reaches a meeting's request.

**Strings for the interface-language branch** (spec §13). Whichever of the two branches merges second puts these into `Localizable.xcstrings`, with their Ukrainian:
- "Language for each meeting", with its hint;
- "Main language", with its hint;
- "Main language" and "App's language" (the two menus' first items);
- the rules' footer sentence;
- "This meeting's language" and "This meeting's language: %@";
- "Language: %@" (the start message);
- the `callLanguages` validation message and the longer `callRules` one (spec §8).

**What the plan review found** (2026-12-14), and was taken into the tasks below:
- **A menu in the call panel is the riskiest point**, and it was checked only at Task 5, after Tasks 3 and 4 had built on it (the improver). Task 0 now tries it first in `panel-test`.
- **The panel is hidden before the transcript starts.** `callEvent` hides it once the start sets the call quiet, and only then runs `.start`. A menu can't stay open across the start, and the 1-s tick redraws the card while it is open (the critic). The spec's "a pick after the start changes the running transcript" is dropped. If the countdown ends while the menu is open, the transcript starts in the language shown. The menu closes with the panel, and the 🎙 menu changes the language from then on (spec §6, changed).
- **The call's language is worked out when asked, not stored** (`language(_ settings:)`). A stored copy would go stale when the switch or a rule changes during a quiet call, since a change of settings sends no event. It would also be lost once the panel hides, which is exactly when Home's Start is left (the critic). The language isn't put in `Panel`, `Panel.Text` or their pattern matches, so every panel test stays as it is (the improver).
- **`Effect.start` carries only the pick** (`language: String? = nil`). `startMeeting` works out the rest itself, so the existing `.start(title:app:)` tests stay and the hand start needs no code of its own (the improver).
- **The name dialog takes only a picked language, not the call's worked-out one** (the critic). The call's name and the scan's can differ. It follows the later scan's app and name, not only the name, until the author touches the popup. The popup's own action marks it touched, and a change made in code doesn't. The language comes from the popup (the critic).
- **A change in the 🎙 menu also becomes the call's pick,** so Home's Start for the same call after a Stop starts in the last language chosen, not the panel's first pick (the critic; spec §6, changed).
- **The spec's lock-protected language and its app test are replaced** by `MeetingSession.language`. The session is on the main actor and recognises one phrase at a time, so `pump()` reads it for each phrase, queued ones too. A phrase being recognised at the moment of the change keeps the old language. F7 says so (the critic; spec §9 and §10, changed).
- **Smaller:**
  - one `firstRule` for `callChoice` and `callLanguage`;
  - `Settings.languageTitle` for the five places that name a language;
  - the menu reuses `MenuModel.languages`;
  - the Settings menus use `ChoicePicker` with `""` for Main language and App's language;
  - the session test changes the language from inside the fake instead of holding a call;
  - the rejections are one parameterised test, and the existing Settings page and rule tests are extended (the improver);
  - the Settings UI moves into Task 1 (the improver; the gates stay two, so the author is stopped less while three branches wait);
  - the compile ripples are listed per task;
  - new tests: a pick returns no effect and the countdown goes on, and the switch turned off while recording;
  - the unnamed call's hint on Home;
  - the rule row's width named as a risk;
  - the `slack-calls` build dropping a rule's `language` if its rules are edited (the critic).

## Global constraints

- **With the switch off, nothing changes:** not the menu, the panel, Home, Settings, nor the language a meeting gets (spec §3).
- **An old `settings.json`** reads as before. The new keys are written only when the author changes them, and only the key that changed.
- **The author's `settings.json`** isn't written by code or tests.
- **No meeting name or language in a log.** No new permission, no network.
- **Dictation doesn't change:** `language`, the 🎙 menu's Dictation language, and `AppHost.request`'s default for dictation stay as they are.

## Review focus

1. **The language a meeting gets** (Tasks 1–3): the switch off gives `meetingLanguage` everywhere. With it on, the order is:
   1. a pick on the panel, in the dialog or in the 🎙 menu;
   2. the first matching rule's language;
   3. the app's language;
   4. the main language.

   An app set to Off ignores its rules but keeps its own language. Dictation's `language` never reaches a meeting.
2. **A language changed while recording** (Tasks 2 and 4): every phrase whose recognition starts after the change uses it, the queued ones too. The leaning and the Russian-to-Ukrainian retry still work on Auto-detect.
3. **`callRules` read and written** (Task 1): rules without `language` read as before. A wrong `language` is refused with the message. Settings writes `language` only when set, and `callLanguages` without an app set to Main language.
4. **The panel and the start** (Tasks 3 and 5): a pick reaches the start by every way: Start transcript, Start now, the countdown's end, and Home's Start for the same call. A pick returns no effect and the countdown goes on. A new call doesn't keep the last call's pick.

## File structure

```
app/Sources/Shepit/CallPanel.swift                   the language menu, tried first (Task 0), wired (Task 5)
app/Sources/ShepitCore/Settings.swift, SettingsValidation.swift, CallRules.swift   the keys, firstRule, callLanguage, languageTitle (Task 1)
app/Sources/Shepit/Settings/MeetingsSection.swift, CallsSection.swift   the switch, Main language, the menus, setCallLanguage (Task 1)
app/Sources/Shepit/Settings/SettingsModel.swift      the keys on the Meetings page (Task 1)
examples/settings.json                               the two keys (Task 1)
app/Sources/ShepitCore/MeetingSession.swift          language, transcribe's third argument (Task 2)
app/Sources/Shepit/AppHost+Meetings.swift            startMeeting(language:), meetingServices (Task 2), the dialog's row and the start message (Task 5)
app/Sources/ShepitCore/CallOffer.swift               picked, .languageChosen, language(_:), Effect.start's pick (Task 3)
app/Sources/Shepit/AppHost+Calls.swift               .start's pick (Task 3), the panel's menu (Task 5)
app/Sources/ShepitCore/AppSnapshot.swift             LiveMeeting.language, Current.language, AppAction.setThisMeetingLanguage (Task 4)
app/Sources/ShepitCore/MenuModel.swift, HomeModel.swift   (Task 4)
app/Sources/Shepit/AppHost.swift                     perform(.setThisMeetingLanguage), the snapshot's languages (Task 4)
app/Tests/ShepitCoreTests/SettingsTests.swift, CallRulesTests.swift, MeetingSessionTests.swift, CallOfferTests.swift,
  MenuModelTests.swift, HomeModelTests.swift
app/Tests/ShepitTests/SettingsModelTests.swift
docs/manual-test-checklist.md   F1–F10 written with this plan; results in Tasks 5 and 6
README.md, docs/architecture.md, docs/future-ideas.md, app/Resources/Info.plist, docs/releases/<version>.md   (Task 7)
```

---

### Task 0: Try a menu in the call panel (no commit unless it stays)

- In `CallPanelView`, add a menu-style `Picker` with a fixed value left of the two buttons, and an Offer and an Auto state with it in `panel-test`.
- Run `app/.build/debug/Shepit panel-test` beside the installed Shepit, with another app in front. Check that:
  - the menu opens on the first click;
  - it takes a pick;
  - it stays open across the 1-s redraws;
  - VoiceOver names it.

  Claude looks with screenshots. If its clicks can't reach the panel, it asks the author for one click.
- **If it works,** keep the code for Task 5 (uncommitted, or committed with Task 1 if it is clean).
- **If it doesn't,** stop and show the author a way out before Task 1, since it may change Task 3:
  - three small buttons, Ukrainian · English · Auto;
  - the panel made key while its menu is open.

### Task 1: The settings, the language of a call, and their Settings page (spec §4, §5, §8) (risky)

- **Tests first:**
  - **`SettingsTests`:**
    - defaults: `languageForEachMeeting == false` and `callLanguages == [:]` for a file without them;
    - accepted: `"languageForEachMeeting": true`, `"callLanguages": {"Meet": "uk", "Teams": "en"}`, and a rule with `"language": "en"` beside one without;
    - rejected, one `@Test(arguments:)`:
      - `"languageForEachMeeting": "yes"`;
      - `"callLanguages": {"Meet": "de"}` and `{"Skype": "uk"}`;
      - a rule with `"language": "de"`.

      Each has its message. The `callRules` message now names `language (uk, en, auto)`, and the literal at `SettingsTests.swift:329` follows;
    - `examples/settings.json` has both new keys and reads as off and `{}`.
  - **`CallRulesTests`,** one test with a shared fixture, as `theFirstMatchingRuleOfTheAppDecides` is:
    - the switch off gives `meetingLanguage`, despite an app's and a rule's language;
    - on, with nothing set, it gives the main language;
    - the app's language;
    - a matching rule's language over the app's;
    - a matching rule without a language gives the app's, even when a later rule matches with one;
    - a rule of another app, and a rule that doesn't match, are passed over;
    - an app set to Off ignores its rules but keeps its own language;
    - `app: nil` gives the main language, and so does `name: nil` with only rules set.

    `languageTitle` gives "English" for `"en"`. The existing `callChoice` tests stay green on `firstRule`.
  - **`SettingsModelTests`:**
    - `callAndMeetingKeysAreInTheMeetingsSection` gains `languageForEachMeeting` (after `meetingLanguage`) and `callLanguages` (after `callModes`);
    - in the existing call tests, `setCallLanguage(.meet, "uk")` then `setCallLanguage(.meet, nil)` leaves `callLanguages` without Meet;
    - `setCallRules` writes `language` only for a rule that has one.
- **Change:**
  - the three keys in `Settings` and `SettingsValidation`;
  - `CallRule.language`, with `init(…, language: String? = nil)` so the four-argument calls stay;
  - `CallRule.init?(file:)` reading an optional `language`. A value not in `Settings.languages` refuses the rule;
  - `Settings.callLanguages(file:)`, `firstRule`, `callLanguage`, `languageTitle`. `StatisticsPage.language` uses `languageTitle`;
  - **`CallsSection`:**
    - `setCallLanguage`, and `language` in `setCallRules`;
    - each app's `ChoicePicker` (Main language as `""`, then the three languages) after its Auto · Offer · Off;
    - each rule's (App's language as `""`, …) after its choice;
    - the footer's sentence;
    - all of these only while the switch is on;
  - **`MeetingsSection`:** the switch under the language, and the picker titled Main language with its hint while on;
  - **`SettingsModel`:** the keys on the Meetings page;
  - **`examples/settings.json`:** the two keys.
- **Risk:** the rule row may be too wide with one more menu. It is looked at at the Task 5 gate. If so, the language goes to a second line under the rule.
- **Commit:** "Settings: a language per call app and per rule, behind Language for each meeting".

### Task 2: A meeting's language, set at Start and changed while it runs (spec §6, §9) (risky)

- **Tests first** (`MeetingSessionTests`): `rig(…)` takes a `transcribe:` that defaults to today's fake, now with three arguments. A recording fake keeps each call's language in a small `@unchecked Sendable` box. It tests:
  - a session with `config.language = "en"` passes `"en"`;
  - its first call sets `session.language = "uk"` (`await MainActor.run`). The phrase recognised first keeps `"en"`, and the second phrase, queued before the change (mic and call from `talk(_:)`), gets `"uk"`;
  - the leaning still arrives as the second argument.
- **Change:**
  - `MeetingConfig.language` (default `"auto"`);
  - `MeetingSession.language` (`public var`);
  - `pump()` passes it as `transcribe`'s third argument;
  - in `AppHost`:
    - `meetingServices()` takes no language. Its template is built with `language: settings.meetingLanguage`, never dictation's `language`, and each phrase sets `request.language = Language(rawValue: language) ?? .auto`;
    - `startMeeting(title:app:mute:fromCall:language: String? = nil)` puts `language ?? settings.callLanguage(app: app, name: title)` in the config.

  The three callers stay as they are (`AppHost+Meetings.swift:99`, `:146`, `AppHost+Calls.swift:90`). With the switch off, every meeting still gets `meetingLanguage`.
- **Commit:** "Meetings: the language is set per meeting at Start and can change while it runs".

### Task 3: The call's language in the offer (spec §5, §6)

- **Tests first** (`CallOfferTests`). Unless a test says otherwise, the settings have the switch on, Teams in English, and a Teams rule «Retro» in Ukrainian:
  - the switch off: `language(settings)` is nil, `.start` carries no pick, and so does `.start` after a `.languageChosen` sent with the switch off;
  - on: an unnamed Teams call is `"en"`, and after `.named("Sprint retro")` it is `"uk"`;
  - `.languageChosen("auto")` returns no effect. The panel's countdown is unchanged and the call still starts when it would have. After it, each of these gives `.start(…, language: "auto")`:
    - Start transcript (`.pressedMain`);
    - the auto-start's end;
    - `.startCurrent` after the panel was dismissed;
  - a pick that comes before the name keeps the pick;
  - `.languageChosen` with no call does nothing;
  - a new call (the first released, another taking the microphone) has no pick;
  - `language(settings)` follows the settings given, without an event.
- **Change:**
  - `Call.picked`, the event `.languageChosen(String)`, `public var picked: String?` (the current call's) and `language(_ settings:)`;
  - `Effect.start(title:app:language: String? = nil)`, with `start(_:_:)` and `.startCurrent` passing `call.picked` while the switch is on;
  - `AppHost+Calls` binds the third value and passes it to `startMeeting`.
- **Commit:** "Call offer: each call's language, picked on its panel or worked out from its app and rules".

### Task 4: The menu and Home (spec §6, §7)

- **Tests first:**
  - **`MenuModelTests`:**
    - the switch off and recording: the greyed Meeting language as today, and the line without a language;
    - on, recording in English: the line ends "· English". In place of Meeting language there is "This meeting's language: English", built by `languages(…)`, English ticked, each item `.setThisMeetingLanguage`;
    - on and finishing: the item is greyed;
    - on and no meeting: Meeting language as today;
    - `LiveMeeting.language` nil while recording (the switch turned off mid-recording): as with the switch off.
  - **`HomeModelTests`:**
    - with `call.language = "en"`, a named call's hint is "Teams · English" and an unnamed one's is "English" (its title says Teams);
    - the recording card's detail ends "· English";
    - with nil, neither changes.
- **Change:**
  - `LiveMeeting.language` and `Current.language`, with `= nil` defaults so the existing initialisers stay;
  - `AppAction.setThisMeetingLanguage(String)`;
  - `MenuModel.meetingLine(_:title:language:)` and `build`;
  - `HomeModel` `meeting(_:)` and `card(_:)`;
  - in the app:
    - `liveMeeting()` gives `session.language` while the switch is on;
    - the snapshot's call gets `callOffer.language(settings)`;
    - `perform(.setThisMeetingLanguage)` sets `meeting?.language`, sends `.languageChosen`, and refreshes the status.
- **Commit:** "Menu and Home: the meeting's language, and This meeting's language while it records".

### Task 5: The panel's button, the name dialog and the start message; GATE on the debug build (spec §4–§7)

- **Change:**
  - **`CallPanel`** (from Task 0):
    - `show(_:language:onMain:onOther:onLanguage:)`. The model shows the menu only for Offer and Auto, and only with a language;
    - `callEvent` passes `callOffer.language(settings)`;
    - `onLanguage` sends `.languageChosen`;
    - `panel-test` keeps its Offer and Auto with a language.
  - **`askMeetingName`,** with the switch on:
    - the accessory is the combo box and a Language popup, which starts with the call's pick (same app) or `callLanguage(app:name:)` for the scan's app and name;
    - when the later scan fills the field, it also moves the popup with that scan's app and name, until the popup's own action has marked it touched;
    - it returns the name and the popup's language, which goes to `startMeeting(…, language:)`.
  - **The start message:** "Language: English" in its detail, before the start notices, while the switch is on.
- **Checks:**
  - `panel-test` in light and dark;
  - the Settings page (Task 1) on the test home, including the rule row's width;
  - the dialog with no call (the popup filled with the main language).
- **GATE:** the author looks at the debug build with the test home (F1, F2, F10's settings) and at `panel-test` (F9). Their remarks are fixed in this task.
- **Commit:** "Call panel and name dialog: the language of each meeting".

### Task 6: GATE on the installed app, with real calls (spec §10)

- Ask the author before `scripts/install.sh`. It replaces the `slack-calls` build that H1–H10 need, so the author picks the moment.
- **F3–F8, and F1 and F10's transcripts, on real calls,** with the author's own settings, which the author changes themselves in Settings. Report counts and the language only, never what was said.
- **Afterwards:** the author decides which build stays installed.
  - If it is the `slack-calls` build, editing the rules there drops every rule's `language`. That build writes four keys per rule. Nothing else breaks, since it ignores the keys it doesn't know.
- **The author's remarks of 2026-12-15 (spec §2, round 5), fixed in this task, then installed again (asked first):**
  - **Tests first:**
    - `CallOfferTests`: a pick, then Not this call (Offer) or Don't record (Auto), then Home's Start: the start carries no pick;
    - `MeetingNoteTests`: `frontMatter` with `language: en` after `app` and without one; `parse` reads it; `settingLanguage` replaces the line, adds it when missing, and leaves a note without front matter alone;
    - `MeetingSessionTests`: a change while it records writes `language: auto, en` at stop, after the speakers' labels; without a change the note isn't rewritten; a pick no phrase used isn't written, and a change before the first phrase gives only the new one;
    - `MeetingStoreTests`: `add(note:)` keeps the note's language, `meetings()` gives it back; a version 3 file is upgraded with the column empty;
    - `MeetingPageTests`: `facts` ends with "English", "Auto-detect → English", or no chip; the running row ends with the language, and without one as before.
  - **The change:**
    - `CallOffer`: `.pressedOther` on `.offer` or `.autoStart` sets `call?.picked = nil`;
    - `MeetingNote`: `frontMatter(…, language: String? = nil)`, `Parsed.language`, `settingLanguage(_:_:)` sharing `settingTitle`'s line rewrite;
    - `MeetingSession`: `languages` (each phrase's language, when it differs from the last one's); at stop, after the speakers, a note whose languages changed gets its `language` line set, as `relabel` writes it;
    - `MeetingStore`: upgrade `ALTER TABLE meetings ADD COLUMN language TEXT`, `Meeting.language`, `add(path:…, language:)`, `add(note:)` passes the note's;
    - `MeetingPage`: `facts` and the running row's detail;
    - `startMeeting`: the front matter gets `config.language` while the switch is on;
    - `MeetingsView`: the Language tile, while `live.language` is set.
  - **Checks:** F4 again (Not this call, then Start by hand: the app's language); new F11 (the tile and the running row) and F12 (the note's line and the meeting's chip, with and without a change).
  - **Commit:** "Meetings: each meeting keeps its language; Not this call drops the panel's pick".
- **The author's remarks after the tests (spec §2, round 6), fixed in this task, then installed again (asked first):**
  - **Tests first:** `MeetingNoteTests`: `frontMatter` writes the name; `settingLanguage` (one language, changes with times). `MeetingSessionTests`: the line after a change is `English → Ukrainian (18:23)`, with the phrase's clock time, not the pick's (18:22:59). `MeetingPageTests`: `languageStrip` as spec §10 lists; `facts` without a language.
  - **The change:** `MeetingNote.frontMatter` writes `Settings.languageTitle`; `MeetingNote.settingLanguage` builds the line; `MeetingSession.languages` keeps each language with the clock time of its first phrase (`wall(chunk.start)`, never before the last change's); `MeetingPage.languageStrip` replaces the chip; `MeetingsView` draws the strip (`ViewThatFits` for a name and a time that may not fit, `.help` for the hover, one VoiceOver label).
  - **Checks:** F12 again with the strip.
  - **F12 on the installed app (fd7cea7):** the note and `meetings.sqlite` had `English → Ukrainian (22:37) → English (22:39)`, but the strip began with Ukrainian: the first change was in the start's minute, so English's share was 0 and its stretch 1 point wide. Fixed: `LanguageStrip.widths` gives each stretch 8 points and the rest by its share (`MeetingPageTests.aLanguageUsedForLessThanTheNotesMinuteStillShows`).
  - **Commit:** "Meeting page: a timeline of the meeting's languages; the note names them with the times they changed".
- **Commit:** the checklist's results, and any fixes from the author's remarks.

### Task 7: Docs and version (process §5)

- **README:**
  - the meeting language and Language for each meeting;
  - the Calls menus, the panel and the dialog;
  - the three keys in the settings table.
- **`docs/architecture.md`:** a "Meeting languages" part.
- **`docs/future-ideas.md`:**
  - Next item 8 done;
  - "A main language, and another for one meeting" crossed out, with what was built;
  - "Meeting languages: left open", with the hand start with the dialog off, which finds no name and so no rule's language.
- **`docs/manual-test-checklist.md`:** the results.
- **The version:** asked of the author (merge order with `slack-calls` and `interface-language`), then `Info.plist` and `docs/releases/<version>.md`.
- Then the end-of-branch reviews (process §5.3).
- **Commit:** "Docs and version <x>: a language for each meeting".

## Open questions (asked when the task starts, not blockers)

- Task 0: if the menu doesn't work in the panel, which way out (three buttons, or the panel made key while its menu is open).
- Task 6: which calls the author has that week to check F3–F8 (an English one is needed).

## Progress

- 2026-12-14: plan written; F1–F10 in the checklist (5e70b2a, 1f4bb72).
- 2026-12-14: plan review by the critic and the improver; their findings taken as above.
- 2026-12-14: plan approved by the author.
- 2026-12-14: Task 0 done. The author ran `panel-test` with another app in front: the menu opened and took three picks in a row while the countdown went on. Staying open for seconds and closing at the auto-start's end are left to F9 and F5. Claude's screenshot tools can't reach the debug binary (no bundle), so these checks are the author's. The menu closes with the panel and on Call ended (`closeMenus`); `panel-test` ticks on the app's common-mode timer, with longer countdowns.
- 2026-12-14: Task 1 done: the keys, `callLanguage` with `firstRule`, `languageTitle`, the Settings menus and the switch; `make test` green (796). The task reviewer found no bugs; taken: with the switch off the rules' footer is the old `Text` exactly, and the Main language picker is one block. Not taken: tests for a `null` or number language, which share the tested refusal path. The rule row's width is looked at at the Task 5 gate.
- 2026-12-14: Task 2 done: `MeetingConfig.language`, `MeetingSession.language` read by `pump()` for each phrase, `transcribe`'s third argument, `startMeeting(…, language:)` with `callLanguage` when none is picked; `make test` green (797). The session test fails, as it should, with the language taken at Start. The task reviewer found nothing to fix. Not tested: the leaning as the second argument (it needs 20 s of speech per stream; a swap with the language doesn't compile).
- 2026-12-14: Task 3 done: `Call.picked`, `.languageChosen`, `picked`, `language(_:)`, `Effect.start`'s pick, bound in `AppHost+Calls`; `make test` green (799). From the task reviewer, taken: `language(_:)` follows the call, not `current`, so the panel's menu stays while the app lets go of the microphone for a moment; the switch turned off is tested on Home's Start and the auto-start too, and a pick after Not this call. Not taken: a test that a pick leaves `needsTick` as it was (the code can't change it).
- 2026-12-14: Task 4 done: `LiveMeeting.language`, `Current.language`, `.setThisMeetingLanguage`, the recording line, This meeting's language, Home's call row and card; `make test` green (800). From the task reviewer, taken: a pick that lands after Stop does nothing; it becomes the call's pick only when the call is of the transcript's app; a Home test with the language and the missing model. Not taken: the card keeps the language while finishing, as it keeps the name and app.
- 2026-12-14: Task 5 built, before its gate: the panel's menu wired (`callOffer.language`, `.languageChosen`), the name dialog's Language row, "Language: …" in the start message; `make test` green (800). From the task reviewer, taken: `LaterScan` keeps its `@MainActor` (the new class had landed between them); a hand start without the dialog takes the call's pick too (spec §5); the dialog's popup has a VoiceOver label and its target lives through the dialog. Not taken: moving the dialog's "pick of the same app" choice into ShepitCore for a test (glue; F6 checks it). The dialog can't be opened on the test home (no models, Start is off), so F6 is only in Task 6.
- 2026-12-15: Task 5 GATE passed. The author looked at the debug build on a test home in the scratchpad (its own ⌃⌥⌘ hotkeys, so the installed Shepit kept running): F1, F2 and F10's Settings, and the file gained only the three keys. `panel-test` light and dark (F9): it now takes `light` or `dark`, as macOS was dark and the Appearance setting is what the app follows. No remarks.
- 2026-12-15: Task 6, first round on the installed app (ada1d2f, Google Meet test calls). Passed: F3 by an app's language, F5, and F8 from a call. The author's remarks (spec §2, round 5): after Not this call, a hand start took the panel's pick ("По-моєму, ні"); the language was nowhere in the live transcript; each meeting should keep its language, shown in words. Fixed in this task: Not this call and Don't record drop the pick; a Language tile and the running row's language; the note's `language` line, `meetings.sqlite` version 4 and the meeting's chip. `make test` green (804). From the task reviewer, taken: only the languages phrases used are written, so a mis-click put right isn't; no chip for a line emptied by hand; a CRLF test; the change test runs with speakers. Not taken: a test for a note missing at stop (`try?`, nothing written); a line written when the switch was turned on mid-meeting (it names what was used). The person's-meetings query sorts with a temporary B-tree, which is older than this task.
- 2026-12-15: Task 6, second round on the installed app (43c87ae). The author ran the tests and reported that all of them passed: F1, F4 after its fix, F6, F7, F8, F10 and F11. F3's rule on a real Teams call and F9's VoiceOver are not confirmed. The author's remarks (spec §2, round 6): the note's `uk, en` was hard to read, and the times of the changes are a must; the page's arrow chip "looks awful" with three changes. Fixed in this task: the note's line holds names, arrows and the clock time of each change, and the meeting's page has the timeline strip the author picked (C). `make test` green (805). From the task reviewer, taken: the session test now pins the phrase's time (the rig starts at :59, and a test that took `now()` fails); a line without times shows no made-up times; the end time keeps its place at the right when the last stretch is narrow; change times never go back when the two streams' phrases are recognised out of order; comments and plan names match the code; more strip tests (out of order, past the end, an hour it can't read, a name with parentheses). Not taken: the strip's `DateFormatter` built on each render (cheap). The strip isn't seen rendered yet: F12 after the next install, which the author put off.
- 2026-12-15: Task 6, third round on the installed app (fd7cea7, then e25137b). F12: the note's line and `meetings.sqlite` had `English → Ukrainian (22:37) → English (22:39)`; the strip hid the first English, which lasted less than the note's minute. Fixed (e25137b: each stretch at least 8 points), `make test` green (806); installed (asked first), and the author saw English, Ukrainian, English. Open: F9's VoiceOver and a real offer, F3's rule on a real Teams call.
- 2026-12-15: Task 7: the README (A language for each meeting, the menu's two items, the three keys), `docs/architecture.md` (Meeting languages, `meetings.sqlite` version 4), `docs/future-ideas.md` (item 8 done, the idea crossed out, "Meeting languages: left open"), the checklist (F9's VoiceOver skipped by the author), version 0.12.0 (PR #15 takes 0.11.0) and `docs/releases/0.12.0.md`. F3's rule on a real Teams call and F9's real offer are left for the author's next calls, before the pull request.
- 2026-12-15: End-of-branch reviews (process §5.3). The code reviewer and the security reviewer found nothing blocking: no network, no new logs, SQL bound, old settings and `meetings.sqlite` version 3 fine. The author picked 3 of 8 to fix: a quit mid-meeting writes the `language` line as Stop does (`interrupt()` calls `writeLanguages()`); a phrase that gave only noise or filler names no language (the language is kept in `recognized`, with the note's own test of words, `hasWords`); and a test that the line's rewrite keeps the note 0600. The other five are in "Meeting languages: left open". Next: the author's `/thermo-nuclear-code-quality-review`, F3 and F9's real offer on tomorrow's calls, then the pull request.
- 2026-12-16: The author's `/thermo-nuclear-code-quality-review`: no file past 1000 lines, nothing blocking; six points, the author picked 3. A meeting's language is worked out in one place, `CallOffer.language(app:name:_:)`, for the panel, Home, the panel's starts and a start by hand (`picked` and the host's own closure are gone; `CallOfferTests.aStartByHandGetsTheCallsPickForItsApp` covers the dialog's pick of the same app, Task 5's "not taken"). The name dialog knows a Language picked by hand as its name field does, by what it started with (the `Touched` class is gone). The call panel decides once which states have the language menu. Not taken: the switch's remaining checks (each where something is shown), exact times in `meetings.sqlite` beside the note's line, and a strip drawn as one column per stretch (the author has just approved its look).
- 2026-12-16: Task 6, fourth round on the installed app (d7ad3c7 installed after it). The author's Meet calls: the second was recorded in English, which came from Meet's own language, since the Meet rule had been saved with no text (a rule's text is saved with Enter or Save), so F3's rule is still open. On the first, Start was pressed and the panel went at once, with nothing recorded and no crash: the system log and `stats.sqlite` (`hidden` at 10.5 s, the panel off the screen 4 ms later) showed the press came in the offer's last second, and the tick hid the panel between the mouse going down and up. Two Sonnet agents searched too, one told everything and one only the bug: the first agreed; the second's cause (a start `startMeeting` refuses without a word) cannot give `hidden`, and is left open. Fixed with the author's yes: the panel's countdowns run on `CallOffer.panelTime`, which stands while the pointer is on the panel (`CallPanel.hasPointer`, 20 points around it), 10 s at most each time; the panel's presses are logged. Three tests (`anOfferWaitsWhileThePointerIsOnIt`, `thePointerHoldsAnOfferUpForTenSecondsAtMost`, `theStartAndStopCountdownsWaitForThePointerToo`) failed to build first. Checklist C12.
- 2026-12-17: Task 6, last round on the installed app (c687a92 installed, asked first). The author on real Google Meet calls: F3's rule ✅ (Meet back to Main language, the rule's word saved with Enter: the call it names said English, the others the main language), F9's click while Chrome was in front ✅, C12 ✅ (the countdown stands with the pointer on the panel, Start starts). Every check of the branch is marked or skipped by the author (F9's VoiceOver); the pull request is next.
- 2026-12-17: At the author's ask, `CHANGELOG.md`: every version in a few words, newest first (0.11.0 from PR #15, which the author merges first); `docs/process.md` asks for each version's line, and the README points to it. Merge order agreed: PR #15 (0.11.0), then this branch (0.12.0, after it takes `main` and adds its strings to `Localizable.xcstrings`), then `slack-calls` (0.13.0).
- 2026-12-18: PR #15 (0.11.0, the interface language) merged; this branch took `main` (a merge: Info.plist kept 0.12.0, both sides kept in Home, the meeting page, the store, the menu, Settings, Calls and the docs). This part's 13 strings got their Ukrainian (`make strings`, `strings.py fill`); the note's `language` line stays English whatever the interface (`MeetingNote.languageNames`, since `Settings.languages` is now looked up), and the strip reads its names back to codes. New check F13: this part in Ukrainian.
- 2026-12-18: Code and security review of the branch after the merge (the author asked for them). Security: nothing. Code: the merge's resolutions right, localized titles never stored; four minor points, the author picked 1: a test that every language in `Settings.languages` has its name in notes (`MeetingNoteTests.everyLanguageHasItsNameInNotes`). The other three are in "Meeting languages: left open".
