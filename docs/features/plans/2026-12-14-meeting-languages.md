# A language for each meeting: implementation plan

**Goal:**
- `meetingLanguage` stays the main meeting language. With the switch **Language for each meeting** (`languageForEachMeeting`, off by default) on:
  - each call app and each rule by meeting name can have a language;
  - each meeting's language is chosen on the call panel, in the name dialog at Start, or in the 🎙 menu while it records, and applies to that meeting only;
  - the panel, the start message, the menu's recording line and Home name the language.
- With the switch off, Shepit is as today.

**Architecture:**
- **`ShepitCore`:**
  - `Settings`: `languageForEachMeeting`, `callLanguages` (`[CallApp: String]`), `CallRule.language` (`String?`), and `callLanguage(app:name:)`, which picks the first matching rule's language, then the app's, then the main. With the switch off it returns `meetingLanguage`.
  - `MeetingSession.language`, a var. Its first value comes from `MeetingConfig.language`, and `pump()` reads it for each phrase. `MeetingServices.transcribe` takes the language as a third argument.
  - `CallOffer`:
    - the call keeps a language picked on its panel (`.languageChosen`);
    - `Panel.offer` and `.autoStart` carry the language to show (nil with the switch off);
    - `Effect.start` carries the language to start with;
    - `Current.language` serves Home;
    - `Panel.Text.language` is the button's value.
  - `LiveMeeting.language` (nil with the switch off), `MenuModel` (the recording line, This meeting's language, `AppAction.setThisMeetingLanguage`), `HomeModel` (the call row and the card).
- **The app:**
  - `startMeeting(title:app:language:…)` takes the language from its caller, and `meetingServices` sets it on each phrase's request.
  - The hand start works it out from the app and name found, or from the call's panel.
  - `askMeetingName` gets a Language row.
  - `CallPanel` gets the language button.
  - `perform(.setThisMeetingLanguage)` sets `meeting.language`.
  - Settings: `MeetingsSection` (the switch, Main language) and `CallsSection` (the app and rule menus).

**Spec:** `docs/features/specs/2026-12-14-meeting-languages-design.md` ("the spec"; section numbers refer to it). Approved by the author on 2026-12-14.

**Branch:** `claude/next-meeting-language-e74e64`, from `main` at 18917a0 (v0.10.0). It holds the spec (f3a6246, e4ecc30) and its drawings.

## Execution notes

**Two other branches touch the same app** (spec §13). `slack-calls` owns the main checkout and its build is the Shepit installed now. The author still has to run its manual checks H1–H10 with that build. `claude/interface-language-b11f8b` also waits to install its build. Nothing here is done in the main checkout. Every install or quit of Shepit is asked first, saying whose build it replaces.

**Looking without installing.** The Task 5 gate is on the debug build (`swift build --package-path app`, then `app/.build/debug/Shepit`) with `DICTATION_HOME` on a test home, as the earlier looks' gates were. The installed Shepit must be quit first, since both would take the hotkeys. Claude asks the author to quit it, because a transcript may be running. `app/.build/debug/Shepit panel-test` shows the call panel's states, the language button among them (Task 5), beside the installed Shepit and without quitting it.

**The test home** is made in the scratchpad: `.config/dictation/settings.json` from `examples/settings.json` with `languageForEachMeeting` on, Google Meet in Ukrainian and a Teams rule «contains Sync» in English. A copy with neither new key serves F1 and F10. Never the author's own `~/.config/dictation` or `~/.local/share/dictation`.

**Two gates:**
- Task 5: the looks on the debug build (F1, F2, F9, F10, and F7 and F8 with a transcript started by hand and no call). Claude asks before quitting the installed Shepit.
- Task 6: the installed app on real calls (F3–F8). Claude asks before installing, as it replaces the `slack-calls` build. The author picks the moment, after H1–H10 or between them.

**Tasks 1 and 2 are risky.** Task 1 changes how `callRules` is read: an old file's rules must read as before. Task 2 changes what every meeting is recognised with. The reviewers read every caller of `callChoice`, `CallRule.init(file:)`, `MeetingServices.transcribe` and `startMeeting`. They check that with the switch off every meeting gets `meetingLanguage`, as it does today.

**Strings for the interface-language branch** (spec §13). Whichever of the two branches merges second puts these into `Localizable.xcstrings` with their Ukrainian:
- "Language for each meeting", with its hint;
- "Main language", with its hint;
- "Main language" and "App's language" (the two menus' first items);
- the rules' footer sentence;
- "This meeting's language" and "This meeting's language: %@";
- "Language: %@" (the start message);
- the two validation messages (§8).

## Global constraints

- **With the switch off, nothing changes:** not the menu, the panel, Home, Settings, nor the language a meeting gets (spec §3).
- **An old `settings.json`** reads as before. The new keys are written only when the author changes them, and only the key that changed.
- **The author's `settings.json`** isn't written by code or tests.
- **No meeting name or language in a log.** No new permission, no network.
- **Dictation doesn't change:** `language`, the 🎙 menu's Dictation language and `AppHost.request`'s default stay as they are.

## Review focus

1. **The language a meeting gets** (Tasks 1–3): the switch off gives `meetingLanguage` everywhere. With it on, the order is:
   1. a language picked on the panel or in the dialog;
   2. the first matching rule's language;
   3. the app's language;
   4. the main language.

   An app set to Off ignores its rules but keeps its own language.
2. **A language changed while recording** (Task 2): every phrase recognised after the change uses it, the queued ones too, and none recognised before. The leaning and the Russian-to-Ukrainian retry still work on Auto-detect.
3. **`callRules` read and written** (Task 1): rules without `language` read as before. A wrong `language` is refused with the message. Settings writes `language` only when set, and `callLanguages` without an app set to Main language.
4. **The panel and the start** (Tasks 3 and 5): the button's pick reaches the start by every way: Start transcript, Start now, the countdown's end, and Home's Start for the same call. A pick after the start changes the running transcript, and the countdown goes on.

## File structure

```
app/Sources/ShepitCore/Settings.swift, SettingsValidation.swift, CallRules.swift   the keys, callLanguage (Task 1)
app/Sources/Shepit/Settings/SettingsModel.swift      the keys on the Meetings page, setCallLanguage, rules with language (Task 1)
examples/settings.json                               the two keys (Task 1)
app/Sources/ShepitCore/MeetingSession.swift          language, transcribe's third argument (Task 2)
app/Sources/Shepit/AppHost+Meetings.swift            startMeeting(language:), meetingServices, the hand start (Task 2), the dialog's row (Task 5)
app/Sources/Shepit/AppHost+Calls.swift               .start's language (Task 3), the panel's pick (Task 5)
app/Sources/ShepitCore/CallOffer.swift               the call's language, Panel, Effect.start, Current, Panel.Text (Task 3)
app/Sources/ShepitCore/AppSnapshot.swift             LiveMeeting.language, AppAction.setThisMeetingLanguage (Task 4)
app/Sources/ShepitCore/MenuModel.swift, HomeModel.swift   (Task 4)
app/Sources/Shepit/AppHost.swift                     perform(.setThisMeetingLanguage), liveMeeting's language (Task 4)
app/Sources/Shepit/CallPanel.swift                   the language button, panel-test (Task 5)
app/Sources/Shepit/Settings/MeetingsSection.swift, CallsSection.swift   (Task 5)
app/Tests/ShepitCoreTests/SettingsTests.swift, CallRulesTests.swift (or where callChoice is tested), MeetingSessionTests.swift,
  CallOfferTests.swift, MenuModelTests.swift, HomeModelTests.swift
app/Tests/ShepitTests/SettingsModelTests.swift
docs/manual-test-checklist.md   F1–F10 written with this plan; results in Tasks 5 and 6
README.md, docs/architecture.md, docs/future-ideas.md, app/Resources/Info.plist, docs/releases/<version>.md   (Task 7)
```

---

### Task 1: The settings, and the language of a call (spec §4, §5, §8) (risky)

- **Tests first:**
  - **`SettingsTests`:**
    - defaults: `languageForEachMeeting == false` and `callLanguages == [:]` for a file without them;
    - accepted: `"languageForEachMeeting": true`, `"callLanguages": {"Meet": "uk", "Teams": "en"}`, and a rule with `"language": "en"` beside one without;
    - rejected, with their messages in the sorted list:
      - `"languageForEachMeeting": "yes"`;
      - `"callLanguages": {"Meet": "de"}` and `{"Skype": "uk"}`;
      - a rule with `"language": "de"`. The `callRules` message now names `language (uk, en, auto)`;
    - `examples/settings.json` has both keys and reads as off and `{}`.
  - **`callLanguage(app:name:)`** (beside `callChoice`'s tests):
    - the switch off gives `meetingLanguage` despite an app's and a rule's language;
    - on, with nothing set, it gives the main language;
    - the app's language;
    - a matching rule's language over the app's;
    - a matching rule with no language gives the app's, even when a later rule matches with a language: the first rule decides;
    - a rule of another app, and a rule that doesn't match, are passed over;
    - an app set to Off ignores its rules but keeps its own language;
    - `app: nil` gives the main language, as does `name: nil` with only rules set.
  - **`SettingsModelTests`:**
    - the Meetings page's keys gain `languageForEachMeeting` (after `meetingLanguage`) and `callLanguages` (after `callModes`);
    - `setCallLanguage(.meet, "uk")` then `setCallLanguage(.meet, nil)` leaves `callLanguages` without Meet;
    - `setCallRules` writes `language` only for a rule that has one.
- **Change:**
  - the three keys in `Settings`, `SettingsValidation` and `CallRules.swift`;
  - `Settings.callLanguages(file:)` and `CallRule.init?(file:)` reading an optional `language` (a value not in `Settings.languages` refuses the rule);
  - `callLanguage(app:name:)` beside `callChoice`;
  - in `SettingsModel`, the keys on the Meetings page, `setCallLanguage` and `language` in `setCallRules`;
  - `examples/settings.json`.
- **Commit:** "Settings: a language per call app and per rule, behind languageForEachMeeting".

### Task 2: A meeting's language, set at Start and changed while it runs (spec §6, §9) (risky)

- **Tests first** (`MeetingSessionTests`, with a fake `transcribe` that records the language of each call):
  - a session started with `config.language = "en"` passes `"en"` for every phrase;
  - setting `session.language = "uk"` after the first phrase is recognised passes `"uk"` for the next. It also does so for a phrase queued before the change and not yet recognised, made to wait by a fake that holds the first call until the test lets it go;
  - the leaning still reaches `transcribe` as its second argument.
- **Change:**
  - `MeetingConfig.language` (default `"auto"`);
  - `MeetingSession.language` (`public var`, main actor), and `pump()` passing it to `services.transcribe(samples, leaning, language)`;
  - the fake `transcribe` in the tests takes three arguments;
  - `AppHost`:
    - `startMeeting(title:app:mute:fromCall:language:)` puts the language in the config;
    - `meetingServices()` builds its template without a language and sets `request.language = Language(rawValue:) ?? .uk` for each phrase;
    - the hand start gives `settings.callLanguage(app: detected.app, name: title)`;
    - the call's `.start` gives `settings.meetingLanguage` until Task 3.

  With the switch off, every meeting still gets `meetingLanguage`.
- **Commit:** "Meetings: the language is set per meeting at Start and can change while it runs".

### Task 3: The call's language in the offer (spec §5, §6)

- **Tests first** (`CallOfferTests`, with settings that have the switch on, Teams in English and a Teams rule «Retro» in Ukrainian, unless a test says otherwise):
  - the switch off: `.offer` and `.autoStart` carry `language: nil`, and `.start` carries `meetingLanguage`;
  - on: the offer of an unnamed Teams call shows `"en"`. Once `.named("Sprint retro")` arrives, the panel shows `"uk"`;
  - `.languageChosen("auto")` changes the panel's language. Then each of Start transcript (`.pressedMain`), the auto-start's end and `.startCurrent` gives `.start(…, language: "auto")`;
  - a pick that arrives later than a name keeps the pick;
  - `.languageChosen` with no call does nothing;
  - `current?.language` follows the panel's language, and is nil with the switch off;
  - a new call doesn't keep the last call's pick;
  - `Panel.Text.language` is the panel's value for Offer and Auto, and nil for Call ended and Transcript ready.

  The existing tests' `.start(title:app:)` gain the language their settings give.
- **Change:**
  - `Call.language`;
  - the event `.languageChosen(String)`;
  - `language: String? = nil` as the last associated value of `Panel.offer` and `.autoStart`, so the panels' equality in the tests holds. The pattern matches in `pressedMain` and `pressedOther` take one more `_`;
  - `Effect.start(title:app:language:)`;
  - `Current.language`, kept from the last `handle`, since `current` has no settings;
  - `Panel.Text.language`;
  - `AppHost+Calls` passes `.start`'s language to `startMeeting`;
  - the hand start, when `callOffer.current` is the same app and has a language, starts with that one (spec §6).
- **Commit:** "Call offer: each call's language, picked on its panel or worked out from its app and rules".

### Task 4: The menu and Home (spec §6, §7)

- **Tests first:**
  - **`MenuModelTests`:**
    - the switch off, a recording: the greyed Meeting language as today, and the recording line without a language;
    - on, recording in English: the line ends "· English", and in place of Meeting language there is "This meeting's language: English" with three items, English ticked, each `.setThisMeetingLanguage`;
    - on, finishing: the item is greyed;
    - on, no meeting: Meeting language as today.
  - **`HomeModelTests`:** the call row's hint "Teams · English" with `call.language = "en"`. The recording card's detail ends "· English". With the switch off, neither changes.
- **Change:**
  - `LiveMeeting.language`;
  - `AppAction.setThisMeetingLanguage(String)`;
  - `MenuModel.meetingLine(_:title:language:)` and `build`;
  - `HomeModel` `meeting(_:)` and `card(_:)`;
  - in the app, `liveMeeting()` gives `session.language` while the switch is on, and `perform(.setThisMeetingLanguage)` sets `meeting?.language` and refreshes the status.
- **Commit:** "Menu and Home: the meeting's language, and This meeting's language while it records".

### Task 5: Settings, the panel's button and the name dialog; GATE on the debug build (spec §4–§7)

- **Change:**
  - **`MeetingsSection`:** the switch under the language, and the picker titled Main language with its hint while on.
  - **`CallsSection`:**
    - each app's language menu (Main language, Ukrainian, English, Auto-detect) after its Auto · Offer · Off;
    - each rule's language menu (App's language, …) after its choice;
    - the footer's new sentence;
    - all of these only while the switch is on.
  - **`CallPanel`:**
    - a `Picker` in menu style, left of the two buttons, when `text.language` is set;
    - its pick goes to `AppHost`, which sends `.languageChosen` or, while a transcript runs, does `.setThisMeetingLanguage`;
    - `panel-test` adds an Offer and an Auto with a language.
  - **`askMeetingName`:**
    - with the switch on, an accessory of the combo box and a Language popup, filled from the language worked out (Task 3);
    - the later scan's name moves the popup, until the author touches it;
    - it returns the name and the language.
  - **The start message:** "Language: English" in its detail, before the start notices, while the switch is on.
- **Checks:** the debug build, the panel in light and dark, and the controls with VoiceOver's labels. Does a menu in the non-activating panel open and take a click while another app is in front? This is the riskiest point. If it doesn't, Claude says so at the gate with a way out.
- **GATE:** the author looks at the debug build with the test home: F1, F2, F7 and F8 (a hand start with no call), F9 and F10. They also look at `panel-test` beside the installed Shepit. Their remarks are fixed in this task.
- **Commit:** "Settings, call panel and name dialog: the language of each meeting".

### Task 6: GATE on the installed app, with real calls (spec §10)

- Ask the author before `scripts/install.sh`. It replaces the `slack-calls` build that H1–H10 need, so the author picks the moment.
- **F3–F8 on real calls** with the author's own settings, which the author changes themselves in Settings. Report counts and the language only, never what was said.
- **Afterwards:** the author decides which build stays installed.
- **Commit:** the checklist's results, and any fixes from the author's remarks.

### Task 7: Docs and version (process §5)

- README: the meeting language, Language for each meeting, the Calls menus, the panel, and the three keys in the settings table.
- `docs/architecture.md`: a "Meeting languages" part.
- `docs/future-ideas.md`:
  - Next item 8 done;
  - "A main language, and another for one meeting" crossed out, with what was built;
  - "Meeting languages: left open".
- `docs/manual-test-checklist.md`: the results.
- The version, asked of the author (merge order with `slack-calls` and `interface-language`): `Info.plist` and `docs/releases/<version>.md`.
- Then the end-of-branch reviews (process §5.3).
- **Commit:** "Docs and version <x>: a language for each meeting".

## Open questions (asked when the task starts, not blockers)

- Task 5: if a menu doesn't open in the non-activating panel, a row of three small buttons (Ukrainian · English · Auto) in the same place, or the panel made key while its menu is open.
- Task 6: which calls the author has that week to check F3–F8 (an English one is needed).

## Progress

- 2026-12-14: plan written; F1–F10 in the checklist.
