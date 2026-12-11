# Shepit in English or Ukrainian: implementation plan

**Goal:**
- Every word Shepit shows comes from the interface language, English or Ukrainian: the 🎙 menu, the app menu, the window and Settings, the call panel, the dictation panel, alerts, hints, VoiceOver labels, dates, plurals and the three permission prompts.
- The user chooses it in Settings → Appearance (Same as macOS, English, Українська); Restart Shepit shows it.
- A new note's own words are English whatever the interface (`[Participants]`, the ⚠ lines, "⚠ not recognised", "Me"); every note written before reads as today.
- `make test` fails while a string the code uses has no Ukrainian or the catalog isn't in step with the code.

**Architecture:**
- **Strings:** one String Catalog, `app/Resources/Localizable.xcstrings`, and `InfoPlist.xcstrings`, compiled by `scripts/build-strings.sh` (`xcrun xcstringstool compile`) into `Shepit.app/Contents/Resources/en.lproj` and `uk.lproj`. Every target looks strings up in `Bundle.main`: SwiftUI literals as they are, everything else `String(localized:)`. Shepit's own controls take a `LocalizedStringResource`.
- **Keys in step:** the debug build of the three source targets writes `.stringsdata` (`-emit-localized-strings`, set in `Package.swift`) into `app/.build/strings/<Target>/`; `make strings` syncs the catalog from them; `scripts/strings.py check`, run by `tests/strings_test.sh` in `make test`, fails when the catalog and the code differ or a string has no Ukrainian.
- **The choice:** `InterfaceLanguage` in `ShepitCore`; `main.swift` reads `interfaceLanguage` raw from `settings.json` before any lookup and sets `AppleLanguages` in the argument domain. Restart Shepit: a waiting `/bin/sh` that opens Shepit once the old process has gone, then `NSApp.terminate`.
- **Note words:** `MeetingNote` and `MeetingQueue` write the English words and read both the new and the old.

**Spec:** `docs/features/specs/2026-12-11-interface-language-design.md` ("the spec"; section numbers refer to it). Approved by the author on 2026-12-11.

**Branch:** `claude/interface-language-b11f8b`, from `main` at `18917a0` (v0.10.0).

## Execution notes

**Task 1 is risky:** it changes the build (`Package.swift`, `build-app.sh`) and adds the check every later task leans on. Its reviewer runs `scripts/build-app.sh`'s strings step on a copy (never the install), reads `strings.py` against each fault of spec §5.5, and checks that the release build is unchanged but for the `.lproj` folders.

**Task 2 is risky:** it changes words written into notes and read back. Its reviewer reads every reader of `MeetingNote.callLabel`, `MeetingQueue.failedText` and `Settings.myName` (`Names.key`, `MeetingPage`, `NameImport.align`, `Speakers.relabel` through `MeetingSession.liveLabel`, `MeetingNote.parse`, `MeetingStore`'s word count, the people keys in `meetings.sqlite`) and checks that an old note and an old `meetings.sqlite` behave as on `main`.

**Task 3 is risky:** a string looked up before `main.swift` sets the language fixes the wrong one for the whole run. Its reviewer reads what runs before the setting (`Paths`, the static lets it touches) and checks that a missing, unreadable or wrong `settings.json` never stops the launch.

**Three gates, on the installed app** (Tasks 4, 6 and 8). A debug build has no `.lproj`, so the translations are seen only in a bundle `build-app.sh` makes. Claude asks before each `scripts/install.sh` (it restarts Shepit, and a transcript may be running). Installing a half-translated Shepit is safe for everyday use: with Same as macOS this Mac stays English until the author picks Українська. The panels are seen with `~/Applications/Shepit.app/Contents/MacOS/Shepit panel-test` and `overlay-test`.

**Translations:** Claude writes the Ukrainian into the catalog by the glossary and the style of spec §8. Each task translates what it converts; the check's count of strings without Ukrainian falls task by task, and Task 8 makes it a failure. The author can change any string in Xcode's catalog editor; such a change is a commit of the catalog.

**What the prototypes showed** (2026-12-11, a test package in the scratchpad), which Task 1 builds on:
- `-emit-localized-strings` in the debug build writes one `.stringsdata` per source file, a file with no strings included, into the folder given per target; only a recompiled file rewrites its own, so a deleted file's stays behind.
- `.unsafeFlags([...], .when(configuration: .debug))` keeps the release build free of it.
- A literal passed to a parameter of type `LocalizedStringResource` is extracted, as `String(localized:)` and SwiftUI literals are.
- SwiftUI's `Text("…")` and `Text(LocalizedStringResource)` follow the language set at launch (seen by the width they render at); so does `String(localized: LocalizedStringResource)`. `Locale.current` becomes `uk_UA` with the language set.
- `xcstringstool sync` adds a new key with no state, removes an unused key that has no translation, and marks an unused translated one `"extractionState": "stale"`.
- `xcstringstool compile` of an InfoPlist catalog writes `en.lproj` and `uk.lproj/InfoPlist.strings`.
- The Command Line Tools have no `xcstringstool`.

**`slack-calls`** (planned as 0.11.0) also changes `CallOffer.swift`, `CallRules.swift`, `MeetingTitle.swift`, `Settings.swift`, `SettingsValidation.swift`, their tests and `docs/manual-test-checklist.md`. Whichever branch merges second rebases on `main`. If it merges first, this branch rebases before Task 8, and Slack's new strings get their Ukrainian there.

## Global constraints

- **The author's `settings.json`** isn't written by code or tests; test data lives in temporary folders (`docs/process.md` §4). The launch read only reads.
- **No network**, no translation service; `xcstringstool` is local. No new permission; the three prompts' keys in `Info.plist` stay, only translated.
- **Nothing written to Shepit's preferences** for the language: the argument domain only.
- **English stays as it is** but where the spec changes it (the note's words, "Dictation language", "Meeting language", the Appearance line, the Engines hint): the existing tests keep their English, as the tests run with no catalog.
- **Stored values keep English** (§5.2): no translated string is compared, stored in `settings.json` or a database, used as an id, or remembered as a page.
- **Brand and product names** are never looked up (§5.2).
- **macOS 14.2, Swift 6:** `String(localized:)`, `LocalizedStringResource` and `Text(LocalizedStringResource)` are macOS 13 API.

## Review focus

1. **Old notes keep reading** (Task 2): `[Співрозмовники]` is never a person, stands alone with Join lines and is left out of Import names; "⚠ не вдалося розпізнати" is kept as an entry's text and counts no words; the `Співрозмовники` keys in `meetings.sqlite` keep working; a new note is English in both interfaces.
2. **The language is fixed before the first lookup** (Task 3): nothing localized runs before `main.swift` sets it, for every command; a bad file is Same as macOS; nothing written to the preferences.
3. **Stored values keep English** (Tasks 4–7): every enum whose raw value was shown gets a title, and the raw value stays what is saved, compared and remembered (`SettingsModel.Section`'s remembered page, the theme, the call modes, the periods); no translated text is parsed back (key names, hotkeys).
4. **The check catches what it is for** (Task 1): a missing key, a stale key, a string without Ukrainian, a placeholder that differs, a plural without one of its four forms, and a source file without its `.stringsdata`.

## File structure

```
app/Package.swift                                  -emit-localized-strings for the three source targets, debug only (Task 1)
app/Resources/Localizable.xcstrings                new (Task 1), filled by Tasks 3–8
app/Resources/InfoPlist.xcstrings                  new (Task 1)
app/Resources/Info.plist                           CFBundleDevelopmentRegion (Task 1); version (Task 9)
scripts/build-strings.sh                           new: compiles the catalogs into a Resources folder (Task 1)
scripts/strings.py                                 new: sync and check (Task 1)
scripts/build-app.sh, Makefile                     the strings step; make strings; the test (Task 1)
tests/strings_test.sh                              new (Task 1)
app/Sources/ShepitCore/MeetingNote.swift, MeetingQueue.swift, Names.swift, MeetingPage.swift, NameImport.swift, MeetingStore.swift, Settings.swift   note words (Task 2)
app/Sources/ShepitCore/InterfaceLanguage.swift     new (Task 3; the shown locale in Task 6)
app/Sources/ShepitCore/Settings.swift, SettingsValidation.swift, AppSnapshot.swift   the key, its check, AppAction.restart (Task 3)
app/Sources/Shepit/main.swift, AppHost.swift, Settings/AppearanceSection.swift, Settings/SettingsModel.swift   the launch, Restart, the picker (Task 3)
app/Sources/Shepit/Window/Controls.swift           localizable titles (Task 4)
app/Sources/Shepit/Settings/*.swift, ShepitCore Settings choices, SettingsValidation, KeyNames, ModelCatalog   Settings (Task 4)
ShepitCore MenuModel, StatusText, CallOffer, AddWord; app AppDelegate, MenuController, AppHost*, OverlayPanel, CallPanel, HotkeyCenter, MeetingApps, Paster   (Task 5)
ShepitCore DateFormatter+English.swift, HomeModel, StatisticsPage, Period; app HomeSection, Statistics*, PeriodMenu   (Task 6)
ShepitCore DictationPage, MeetingPage, PeoplePage, DictionaryPage, NameImport; app Dictations*, Meetings*, People*, DictionarySection, ImportNamesSheet   (Task 7)
app/Tests/ShepitCoreTests/InterfaceLanguageTests.swift (new), MeetingNoteTests, MeetingQueueTests, MeetingPageTests, NameImportTests, MeetingSessionTests, SpeakersTests, MeetingStoreTests, SettingsTests, PeriodTests and the pages' tests
app/Tests/ShepitTests/SettingsModelTests.swift
docs/manual-test-checklist.md                      U1–U10 written with this plan; results at the gates
README.md, examples/settings.json, docs/architecture.md, docs/future-ideas.md, docs/releases/<version>.md   (Tasks 3 and 9)
```

---

### Task 1: Strings in the app bundle, and the check (spec §5.1, §5.5, §10.1) (risky)

- **Tests first** (`tests/strings_test.sh`, run by `make test` right after `swift test`, in a temporary folder):
  - `build-strings.sh` on a small catalog made by the test (a plain string, a plural, an InfoPlist key) into a Resources folder that holds an old `uk.lproj`: `en.lproj` and `uk.lproj` with `Localizable.strings`, `Localizable.stringsdict` and `InfoPlist.strings`, and nothing of the old folder left.
  - Without `xcstringstool` (`DEVELOPER_DIR=/Library/Developer/CommandLineTools`, skipped when that folder is missing, as `icon_test.sh` does): the script exits 0, says "built in English only", and leaves no `.lproj`.
  - `strings.py check` on made-up catalogs and `.stringsdata` (copied from the debug build's own, so their format is real): fails with its own message for a key the code uses that the catalog lacks, a stale key, a key without Ukrainian, a Ukrainian string not in the state `translated`, `%@` in English against `%lld` in Ukrainian, a plural without `few`, and a source file of a target without its `.stringsdata` ("run make strings"); passes for a good one; `--allow-untranslated` turns only the missing Ukrainian into a count.
  - The real catalog: `strings.py check --allow-untranslated` (the flag goes in Task 8).
- **The change:**
  - **`Package.swift`:** `ShepitCore`, `ShepitEngines` and `Shepit` get `.unsafeFlags(["-emit-localized-strings", "-emit-localized-strings-path", Context.packageDirectory + "/.build/strings/<Target>"], .when(configuration: .debug))`.
  - **`scripts/strings.py`** (Python 3, `python3 -I`, no packages): the `.stringsdata` of the three targets' current source files only (one left by a deleted file is skipped); `sync` runs `xcrun xcstringstool sync` on the catalog; `check [--allow-untranslated]` syncs a copy in a temporary folder, compares it with the catalog as JSON, and checks the Ukrainian (state `translated`, the same placeholders in every form, `one`, `few`, `many` and `other` in a plural).
  - **`make strings`:** touches the three targets' sources (so each writes its `.stringsdata` again), `swift build --package-path app`, `strings.py sync`.
  - **`scripts/build-strings.sh <Resources folder>`:** removes `en.lproj` and `uk.lproj` there (`build/Shepit.app` is never cleaned), then `xcrun xcstringstool compile` of both catalogs; without the tool, or when it fails, "built in English only" and exit 0, like `build-icon.sh`.
  - **`build-app.sh`:** runs it after the icon, before signing. **`Info.plist`:** `CFBundleDevelopmentRegion` `en`.
  - **`InfoPlist.xcstrings`:** the three prompts (`NSMicrophoneUsageDescription`, the System Audio Recording one, `NSSpeechRecognitionUsageDescription`), English as in `Info.plist`, with their Ukrainian (macOS's own names: «Мікрофон», «Запис системного аудіо»…, checked on this Mac).
  - **`Localizable.xcstrings`:** made by `make strings`: the SwiftUI literals there are today (about 200), no Ukrainian yet.
- `make test` green. Commit `Interface language: the string catalog in the app bundle, and a check that it matches the code`.

### Task 2: The note's own words in English (spec §6) (risky)

- **Tests first** (`ShepitCoreTests`):
  - **What a new note writes** (`MeetingSessionTests`, `MeetingNoteTests`, `MeetingQueueTests`, `SettingsTests`): `[Participants] …` headers, "⚠ Recording interrupted at 14:31:00", "⚠ The microphone stopped recording at …", "⚠ Call audio stopped recording at …", "⚠ not recognised", and `myName` "Me" when `meetingMyName` is empty and the account has no full name. The existing tests that check what is written change to these words.
  - **What an old note reads** (`MeetingNoteTests`, `MeetingPageTests`, `NameImportTests`, `MeetingNamesTests`, `MeetingStoreTests`): the existing tests with `Співрозмовники` and "⚠ не вдалося розпізнати" stay as they are, each with a twin on the new words: the label never a person in `Names.key`, a paragraph of its own with Join lines, left out by `NameImport.align`; the old unrecognised line kept as the entry's text by `MeetingNote.parse`, counted as 0 words by `MeetingStore`, left out of word shares by `MeetingPage`.
- **The change:**
  - `MeetingNote`: `callLabel = "Participants"`, `oldCallLabel = "Співрозмовники"`, `isCallLabel(_:)` true for both; the English ⚠ lines.
  - `MeetingQueue`: `failedText = "⚠ not recognised"`, `oldFailedText`, `isFailedText(_:)` true for both.
  - Each place that compares today calls the check: `Names.key`, `MeetingPage` (paragraphs, shares), `NameImport.align`, `MeetingNote.parse`, `MeetingStore`'s word count. `Speakers.relabel` keeps taking the label the session wrote.
  - `Settings.myName`: "Me".
  - Settings → Engines' speaker detection hint: "Without it every call voice stays “Participants”".
- `make test` green. Commit `Meetings: a note's own words are English; old notes read as before`.

### Task 3: The interface language: the setting, the launch, Restart Shepit (spec §4) (risky)

- **Tests first:**
  - **`InterfaceLanguageTests`** (new): `read(settingsData:)` gives `.system` for nil, for JSON that isn't an object, for no key, for `"fr"` and for a number, and `.en` and `.uk` as written; `languages` is nil for `.system`, `["en"]` and `["uk"]`; `restartBlocked(_:)` on an `AppSnapshot` is nil when idle and when a meeting is done or interrupted, and a reason while a dictation records or transcribes and while a meeting records, finishes or detects speakers.
  - **`SettingsTests`:** the default `"system"`; `"en"` and `"uk"` kept; `"fr"` gives `settings.json: "interfaceLanguage" must be one of: system, en, uk` and the default.
  - **`SettingsModelTests`:** Appearance's keys are `["interfaceLanguage", "theme", "accentColor"]` (and the existing test that each key is on exactly one page passes).
- **The change, `ShepitCore`:**
  - `InterfaceLanguage` (new): `enum InterfaceLanguage: String { case system, en, uk }`, `read(settingsData:)` with `JSONSerialization` only (no `Settings`, no localized string), `languages`, `restartBlocked(_:)`.
  - `Settings.interfaceLanguage` (default `"system"`), its validation as `theme`'s, `Settings.interfaceLanguages: [Choice]`: Same as macOS (looked up), English and Українська (never looked up).
  - `AppAction.restart`.
- **The change, the app:**
  - `main.swift`, its first statement: `InterfaceLanguage.read(settingsData: try? Data(contentsOf: Paths.settingsFile))`, kept as the launch value, and for `.en`/`.uk` `UserDefaults.standard.setVolatileDomain(["AppleLanguages": languages], forName: UserDefaults.argumentDomain)`, before the `switch` of commands.
  - `AppearanceSection`: first row Interface language, a `ChoicePicker` over `interfaceLanguages`; while its value differs from the launch value, the line "Shepit shows the new language after a restart" and **Restart Shepit**, greyed with `restartBlocked`'s reason as its hint (from the window's snapshot, which `refreshStatus` renews on every state change), checked again when pressed.
  - `AppHost.restart()`: `Process` running `/bin/sh -c 'while kill -0 "$0" 2>/dev/null; do sleep 0.2; done; exec /usr/bin/open "$1"' <pid> <bundle path>`, then `NSApp.terminate(nil)` (the quit path as now: engines unloaded first).
  - `SettingsModel.Section.appearance`: the key first; its line "How Shepit looks and which language it speaks."
  - `examples/settings.json` and the README's settings table: `interfaceLanguage`.
- `make test` green. Commit `Settings: the interface language in Appearance, set at launch, with Restart Shepit`.

### Task 4: GATE — Settings in Ukrainian (spec §5.2, §7, §8, §11)

- **The controls** (`Window/Controls.swift`): `ChoicePicker`, `NumberMenu`, `Hinted`, `HintedCheckbox`, `Caption`, `SettingField`'s prompt and `EditableTitle`'s placeholder take a `LocalizedStringResource` and keep the `String` it gives (`String(localized:)`); each also has a `verbatim:` init for a caller that builds its text (`Hinted(hint: clash(…) ?? …)`), whose literal pieces are `String(localized:)`. Where a SwiftUI control has no init that takes the resource, its label is `Text(title)`.
- **The pages:** `SettingsModel.Section.title` (looked up) beside its raw value, which stays what the window remembers; `line` looked up; the sidebar and the page header show `title`.
- **Settings' words built in `ShepitCore`:** the `Choice` titles (themes, modes, speech languages as «Українська», «Англійська», «Автовизначення», overlay styles, call modes and their `about`), `ModelCatalog`'s and the engines' shown descriptions, `SettingsValidation`'s messages (the key and the values as placeholders), `KeyNames`' word names ("Space", "Escape"; the symbols stay) for display only, not for parsing a hotkey.
- **Two kinds of language** (§7): "Dictation language" in Settings → Dictation, "Meeting language" in Settings → Meetings.
- **Ukrainian** for every string Settings shows, by §8. `make strings`; the check's count falls.
- **Tests:** the existing English tests pass unchanged; `KeyNamesTests` gains a check that parsing still takes the English names.
- **The gate:** Claude asks, then `scripts/install.sh`. The author: U1, U2 (Settings and Restart), U3, U9, U10, in both languages. Remarks fixed in this task.
- `make test` green. Commit `Settings in English or Ukrainian`, with the author's words in Progress.

### Task 5: The 🎙 menu, the app menu, the panels, alerts and notices (spec §3)

- **`ShepitCore`:** `MenuModel`, `StatusText` (its `count` becomes a string per noun: "1 word"/"\(n) words", and so on), `CallOffer` (`readyDetail`'s counts), `AddWord`, `HomeModel`'s status lines shared with the menu: `String(localized:)`.
- **The app:** `AppDelegate`'s app menu, `MenuController`, every `NSAlert` in `AppHost`, `AppHost+Meetings` and `AppHost+Calls`, `OverlayPanel`'s states and notices, `CallPanel`, `HotkeyCenter`'s problems, `MeetingApps`, `Paster`'s errors, the Add word window: `String(localized:)` or SwiftUI literals. The debug commands' printed output stays English (§3).
- **Ukrainian** for all of them, the plural forms of every count in the catalog. `make strings`.
- **Tests:** the existing English tests (`MenuModelTests`, `StatusTextTests`, `CallOfferTests`, `AddWordTests`) pass unchanged.
- `make test` green. Commit `The menus, the panels and the alerts in English or Ukrainian`.

### Task 6: GATE — Home, Statistics, dates (spec §5.3, §5.4)

- **Tests first** (`InterfaceLanguageTests`, `PeriodTests`): `DateFormatter.shown(_:_:locale:)` with `uk`: "11 грудня (пʼятниця)", "11 груд.", and a month's group title "Грудень 2026" with its first letter raised; with `en`, as `english` gives today.
- **The change:**
  - `InterfaceLanguage.shownLocale`: the language `Bundle.main` chose (`preferredLocalizations.first`, `en` when none), so the dates and the words are always one language. `DateFormatter.shown(format, calendar, locale: = .shownLocale)` beside `english`, which stays for data (`FailedAudio`'s file name, the note's headers and front matter, `MeetingFileName`).
  - Shown dates in `DictationPage`, `MeetingPage`, `PeoplePage`, `Period` and `StatisticsPage` use `shown`; a month's group title is raised.
  - `HomeModel`, `StatisticsPage` (the counts as strings per noun with plurals), `Period`, `PeriodMenu`, `HomeSection`, `StatisticsView`, `StatisticsOverview`, `StatisticsDictation`, `StatisticsMeetings`: `String(localized:)` or literals, with Ukrainian.
- **The gate:** Claude asks, then `scripts/install.sh`. The author: the 🎙 menu, the app menu and About, an alert, U4 (`panel-test`, `overlay-test`, then a real dictation), Home and Statistics with U5's dates and counts, in both languages. Remarks fixed in this task.
- `make test` green. Commit `Home, Statistics and dates in English or Ukrainian`, with the author's words in Progress.

### Task 7: Dictations, Meetings, People, Dictionary (spec §5)

- **`ShepitCore`:** `DictationPage`, `MeetingPage` (its own words; a note's labels are shown as written, §11), `PeoplePage`, `DictionaryPage`, `NameImport`'s messages, the names shown for a meeting without one ("Teams call", "Meeting"): `String(localized:)`, counts as strings per noun.
- **The app:** `DictationsModel`/`DictationsView`, `MeetingsModel`/`MeetingsView`, `PeopleModel`/`PeopleView`, `DictionarySection`, `ImportNamesSheet`, `WindowNavigation`'s section titles, `MainView`: `String(localized:)` or literals; every `.accessibilityLabel` and `.help` included.
- **Ukrainian** for all of them. `make strings`.
- **Tests:** the existing English tests of the pages pass unchanged.
- `make test` green. Commit `Dictations, Meetings, People and Dictionary in English or Ukrainian`.

### Task 8: GATE — every string, the whole app (spec §10)

- `--allow-untranslated` comes off in `make test`: a string without Ukrainian fails it.
- **A sweep for what no lookup reaches:** the inventory's literal counter (prose literals in the three targets) against the catalog's keys; each literal left is a debug command's output, a log line, a brand, an engine's internal error or an example of §5.6, or it is converted here.
- If `slack-calls` merged first: rebase on `main`, its strings looked up and translated.
- **The gate:** Claude asks, then `scripts/install.sh`. The author goes through U1–U10 in both languages, U6 with a real meeting and an old note. Remarks fixed in this task.
- `make test` green. Commit `Interface language: every string in Ukrainian`, with the author's words in Progress.

### Task 9: Docs and version (end of branch, `docs/process.md` §5)

- README: Interface language in Appearance, Restart Shepit, that a note's own words are English, the speech languages renamed; `interfaceLanguage` in the settings table (from Task 3).
- `docs/architecture.md`: a part "Interface language" (the catalog, `make strings`, the check, the launch, controls taking `LocalizedStringResource`, stored values keep English) and its row in the table.
- `docs/future-ideas.md`: Next item 2 to "Done lately"; the idea marked done; "Interface language: left open" with what the build leaves.
- The version agreed with the author (0.11.0 or 0.12.0, by merge order), in `Info.plist` and `docs/releases/<version>.md`.
- Then the end-of-branch reviews (`docs/process.md` §5), the author's `/thermo-nuclear-code-quality-review`, and the question "open the PR?".

## Open questions

- Task 1: whether `xcstringstool sync` rewrites the whole catalog's order or formatting on each run (only noise in diffs if it does).
- Task 3: whether Restart Shepit opens Shepit as a login item does (without the window) or with it; either is fine, seen at Task 4's gate.
- Task 4: whether Settings' own name in the window's sidebar is «Параметри» as the glossary says, or the author wants «Налаштування» after seeing it.
- Task 9: the version.

## Progress

- 2026-12-11: the inventory and the spec (`e25f00c`, `6e31c84`, `797ae00`); the spec approved by the author (`9ce67e1`); this plan written; U1–U10 written in `docs/manual-test-checklist.md`.
