# Shepit in English or Ukrainian: implementation plan

**Goal:**
- Every word Shepit shows comes from the interface language, English or Ukrainian: the 🎙 menu, the app menu, the window and Settings, the call panel, the dictation panel, alerts, hints, VoiceOver labels, dates and plurals.
- The user chooses it in Settings → Appearance (Same as macOS, English, Українська); Restart Shepit shows it.
- A new note's own words are English whatever the interface (`[Participants]`, the ⚠ lines, "⚠ not recognised", "Me"); every note written before reads as today.
- `make test` fails while a string the code uses has no Ukrainian or the catalog isn't in step with the code.

**Architecture:**
- **Strings:** one String Catalog, `app/Resources/Localizable.xcstrings`, and `InfoPlist.xcstrings`, compiled by `scripts/build-strings.sh` (`xcrun xcstringstool compile`) into `Shepit.app/Contents/Resources/en.lproj` and `uk.lproj`. Every target looks strings up in `Bundle.main`: SwiftUI literals as they are, everything else `String(localized:)`. The inits and helpers that receive shown text take a `LocalizedStringResource` (or `String.LocalizationValue`), so the literals passed to them are found and looked up where they stand.
- **Keys in step:** the debug build of the three source targets writes `.stringsdata` (`-emit-localized-strings`, set in `Package.swift`) into `app/.build/strings/<Target>/`; `make strings` syncs the catalog from them; `scripts/strings.py check`, run by `tests/strings_test.sh` in `make test`, compares the catalog's keys with the code's and checks the Ukrainian.
- **The choice:** `InterfaceLanguage` in `ShepitCore`; `main.swift` reads `interfaceLanguage` raw from `settings.json` before any lookup and sets `AppleLanguages` in the argument domain. Restart Shepit: on quit, a waiting `/bin/sh` that opens Shepit once the old process has gone.
- **Note words:** `MeetingNote` and `MeetingQueue` write the English words and read both the new and the old.

**Spec:** `docs/features/specs/2026-12-11-interface-language-design.md` ("the spec"; section numbers refer to it). Approved by the author on 2026-12-11; §3, §4.3, §5.3, §5.5, §6, §8.2 and §10.2 sharpened by the plan review on 2026-12-11.

**Branch:** `claude/interface-language-b11f8b`, from `main` at `18917a0` (v0.10.0).

## Execution notes

**Task 1 is risky:** it changes the build (`Package.swift`, `build-app.sh`) and adds the check every later task leans on. Its reviewer runs `build-app.sh` with `SHEPIT_NO_INSTALL=1` (never the install) and reads `strings.py` against each fault of spec §5.5 and its test.

**Task 2 is risky:** it changes words written into notes and read back. Its reviewer reads every reader of `MeetingNote.callLabel`, `MeetingQueue.failedText` and `Settings.myName` (`Names.key`, `MeetingPage`, `NameImport.align`, `Speakers.relabel` through `MeetingSession.liveLabel`, `MeetingNote.parse`, `MeetingStore`'s word count and `add(note:you:)`), and for each reader puts back the old one-word comparison to see a test fail.

**Task 3 is risky:** a string looked up before `main.swift` sets the language fixes the wrong one for the whole run. Its reviewer reads what runs before the setting (`Paths`, the static lets it touches) and checks that a missing, unreadable or wrong `settings.json` never stops the launch, and that Restart can't reopen Shepit after a quit that was cancelled.

**Looking before the author does.** `build-app.sh` with `SHEPIT_NO_INSTALL=1` builds and signs `build/Shepit.app` and stops there (Task 1). Before each gate Claude builds it that way, reads its `uk.lproj`, and runs `build/Shepit.app/Contents/MacOS/Shepit panel-test` and `overlay-test` with `DICTATION_HOME` set to a scratch home whose `settings.json` says `"interfaceLanguage": "uk"`, so the author's file is never read for it. Only those two test panels show; the app itself is not started from `build/`, as it would take the installed Shepit's hotkeys.

**Three gates, on the installed app** (Tasks 4, 6 and 8). A debug build has no `.lproj`, so the translations are seen only in a bundle `build-app.sh` makes. Claude asks before each `scripts/install.sh` (it restarts Shepit, and a transcript may be running). Installing a half-translated Shepit is safe for everyday use: with Same as macOS this Mac stays English until the author picks Українська. At the gates `~/Applications/Shepit.app/Contents/MacOS/Shepit panel-test` and `overlay-test` follow the author's own `settings.json` (read only).

**Translations:** Claude writes the Ukrainian by the glossary and the style of spec §8. Each task: `make strings`, `scripts/strings.py todo` (the keys without Ukrainian, by file and line), a flat map of key to Ukrainian, `strings.py fill`. The check's count of strings without Ukrainian falls task by task; Task 8 makes it a failure. The author can change any string in Xcode's catalog editor; such a change is a commit of the catalog.

**Counts** (spec §5.3, sharpened by the plan review):
- A count inside a sentence is a key of the whole sentence ("Saved from 1 meeting" / "Saved from \(n) meetings"), never a sentence built from a counted noun and other words, as Ukrainian changes the noun's case with the sentence («з 3 зустрічей», «у 3 зустрічах»). No sentence is joined from translated pieces (`"After " + …`, `saved + ", …"`); each becomes one key.
- `counted(_ n: Int, one: String.LocalizationValue, other: String.LocalizationValue) -> String` in `ShepitCore` replaces the twelve hand-made plurals: English keeps "1 meeting" and "\(n) meetings"; the Ukrainian of the second key has the plural forms, the first its own «1 зустріч».
- A count shown grouped today (`.formatted()`, "1 234 words") stays a string placeholder; its Ukrainian is the colon form «слів: 1 234», which needs no plural.
- A key with an integer placeholder that isn't a count (a percentage, a version) has `comment: "not a count"` in the code.

**A sweep in every task:** `strings.py literals <files>` lists the prose literals in the task's files that no lookup reaches (a closure returning `String`, `Text(aVariable)`, a literal joined to a variable, an English word inside a date format). The task converts each, or names it in Progress as not interface (a debug command's output, a log line, a brand, another app's words, an example of §5.6). Task 8 runs it on every file.

**What the prototypes showed** (2026-12-11, test packages in the scratchpad; the critic and the improver repeated parts of it):
- `-emit-localized-strings` in the debug build writes one `.stringsdata` per source file, a file with no strings included, with an absolute `source` path, into the folder given per target; only a recompiled file rewrites its own, so a deleted file's stays behind. Two files with one name in a target already fail SwiftPM.
- `.unsafeFlags([...], .when(configuration: .debug))` keeps the release build free of it.
- A literal passed to a parameter of type `LocalizedStringResource` or `String.LocalizationValue`, also through a wrapper function, is extracted, as `String(localized:)` and SwiftUI literals are; so are both literals of `Text(cond ? "a" : "b")`.
- SwiftUI's `Text("…")` and `Text(LocalizedStringResource)` follow the language set at launch (seen by the width they render at); so does `String(localized: LocalizedStringResource)`. `Locale.current` becomes `uk_UA` with the language set.
- `xcstringstool sync` writes the keys sorted, in Xcode's format; adds a new key with no state; removes an unused key with no translation; marks an unused translated one `"extractionState": "stale"` and keeps it.
- `xcstringstool compile` of an InfoPlist catalog writes `en.lproj` and `uk.lproj/InfoPlist.strings`.
- The Command Line Tools have no `xcstringstool`.

**`slack-calls`** (planned as 0.11.0) also changes `CallOffer.swift`, `CallRules.swift`, `MeetingTitle.swift`, `Settings.swift`, `SettingsValidation.swift`, `CallsSection.swift`, their tests and `docs/manual-test-checklist.md`, which Tasks 3–5 change too. Before each task Claude looks at `main`: once `slack-calls` is merged, this branch rebases on it before the next task, and Slack's new strings get their Ukrainian in the task that covers their file. If this branch merges first, `slack-calls` rebases.

**What the plan review found** (2026-12-11; the critic and the improver), and was taken into the tasks below:
- **Old-note tests that test the old words** (the critic): the tests use the constants, so once they say `Participants` an old-label test turns into a new-label one and a reader that lost the old branch stays green. Task 2's reading tests now run on the literal old and new words, and the old-database fixture has a literal `Співрозмовники` row.
- **A broken catalog stops the build** (the critic): `build-strings.sh` goes on in English only when there is no `xcstringstool`; a failing compile fails the build. `make test` compiles the real catalogs.
- **Restart's greyed state reaches the page** (the critic): the reason sits in the window's observed model, set from each snapshot; the restart line hides while `settings.json` has errors, when the picker shows the default and not the launch value.
- **The permission prompts** (the critic): macOS draws them from its own process, which doesn't see a language set inside Shepit's. They follow macOS's language for Shepit (its list, or Shepit's line in Language & Region), and the spec says so (§3, U9). Writing Shepit's own `AppleLanguages` would make them follow, but it would also overwrite what the user set in Language & Region; not taken.
- **The check's rules** (both): keys compared as sets, so `make test` needs no `xcstringstool` for the check; a stale key fails it; placeholders compared by argument number and type, so Ukrainian may reorder them; an integer placeholder needs plural forms unless marked "not a count"; `InfoPlist.xcstrings` checked against `Info.plist`; a string the author marks "needs review" in Xcode passes.
- **Stale keys are cleared** (the critic): `strings.py sync` prints each stale key with its Ukrainian, so a renamed string's translation can be moved, then removes it.
- **Counts inside sentences** (the improver): the rule above, and `'Week of' d MMM` split so "Week of" is looked up (the critic).
- **The sinks take the localizable type** (the improver): `MenuItem`, the pages' line and tile builders and `showAlert` take `LocalizedStringResource`; the compiler lists the callers that pass a built `String`, which are the work. A `String` init never sits beside it, as a literal would pick the `String` one.
- **Fewer dual inits** (the improver): only `Hinted` gets a `verbatim:` init; `SettingField.prompt` and `EditableTitle.placeholder` stay `String` with `String(localized:)` at their few callers.
- **More shown raw values** (the critic): `WindowSection`, `StatisticsModel.Tab`, `CallRule.Match`, `AccentColor`'s VoiceOver name and `CallApp`'s raw value in Meetings get titles; their raw values stay what is remembered.
- **Restart's helper** (the critic): started from `applicationWillTerminate`, so a cancelled quit leaves none; it waits a moment after the old process has gone before `open`; Restart shows only when Shepit runs from an app bundle.
- **Other points taken:** `make strings` in Task 3; U2 complete at Task 6, not 4; `MeetingApps`' words are other apps' and stay; `SettingsValidation` and `KeyNames` move to Task 5, so the first gate comes sooner; "Я" in an old note re-added with Add notes… is still you; Ukrainian runs longer, so every gate looks for text cut off; the open and save panels' language is looked at.
- **Not taken:** a test that no two source files of a target share a name (SwiftPM already fails on it); a check that the release build is unchanged but for `.lproj` (true by `.when(configuration: .debug)`); a test of the old "Я" in `SpeakersTests` (relabel takes the label as a parameter and its tests keep the old literal); a twin test that `KeyNames` still parses English (parsing isn't touched).

## Global constraints

- **The author's `settings.json`** isn't written by code or tests; test data lives in temporary folders (`docs/process.md` §4). The launch read only reads.
- **No network**, no translation service; `xcstringstool` is local. No new permission; the three prompts' keys in `Info.plist` stay, only translated.
- **Nothing written to Shepit's preferences** for the language: the argument domain only.
- **English stays as it is** but where the spec changes it (the note's words, "Dictation language", "Meeting language", the Appearance line, the Engines hint): the existing tests keep their English, as the tests run with no catalog.
- **Stored values keep English** (§5.2): no translated string is compared, stored in `settings.json` or a database, used as an id, or remembered as a page.
- **Brand and product names** are never looked up (§5.2); other apps' words (`MeetingApps`, `MeetingTitle`) stay as they are.
- **macOS 14.2, Swift 6:** `String(localized:)`, `LocalizedStringResource` and `Text(LocalizedStringResource)` are macOS 13 API.

## Review focus

1. **Old notes keep reading** (Task 2): `[Співрозмовники]` is never a person, stands alone with Join lines and is left out of Import names; "⚠ не вдалося розпізнати" is kept as an entry's text and counts no words; the `Співрозмовники` keys in `meetings.sqlite` keep working; "Я" re-added is still you; a new note is English in both interfaces.
2. **The language is fixed before the first lookup** (Task 3): nothing localized runs before `main.swift` sets it, for every command; a bad file is Same as macOS; nothing written to the preferences; Restart never reopens Shepit unasked.
3. **Stored values keep English** (Tasks 4–7): every enum whose raw value was shown gets a title, and the raw value stays what is saved, compared and remembered; no translated text is parsed back (key names, hotkeys); a Ukrainian sentence is never built from pieces.
4. **The check catches what it is for** (Task 1): a missing key, a stale key, a string without Ukrainian, a placeholder that differs, a count without plural forms or without one of its four, an `InfoPlist` string out of step, and a source file without its `.stringsdata`.

## File structure

```
app/Package.swift                                  -emit-localized-strings for the three source targets, debug only (Task 1)
app/Resources/Localizable.xcstrings                new (Task 1), filled by Tasks 3–8
app/Resources/InfoPlist.xcstrings                  new (Task 1)
app/Resources/Info.plist                           CFBundleDevelopmentRegion (Task 1); version (Task 9)
scripts/build-strings.sh                           new: compiles the catalogs into a Resources folder (Task 1)
scripts/strings.py                                 new: sync, check, todo, fill, literals (Task 1)
scripts/build-app.sh, Makefile                     the strings step, SHEPIT_NO_INSTALL; make strings; the test (Task 1)
tests/strings_test.sh                              new (Task 1)
app/Sources/ShepitCore/MeetingNote.swift, MeetingQueue.swift, Names.swift, MeetingPage.swift, NameImport.swift, MeetingStore.swift, Settings.swift   note words (Task 2)
app/Sources/ShepitCore/InterfaceLanguage.swift     new (Task 3; the shown locale in Task 6)
app/Sources/ShepitCore/Settings.swift, SettingsValidation.swift, AppSnapshot.swift   the key, its check, AppAction.restart (Task 3)
app/Sources/Shepit/main.swift, AppDelegate.swift, AppHost.swift, Window/MainWindow.swift, Window/MainView.swift, Settings/SettingsView.swift, Settings/AppearanceSection.swift, Settings/SettingsModel.swift   the launch, Restart, the picker (Task 3)
app/Sources/ShepitCore/Counted.swift               new: counted(_:one:other:) (Task 4)
app/Sources/Shepit/Window/Controls.swift           localizable titles (Task 4)
app/Sources/Shepit/Settings/*.swift, ShepitCore Settings choices, CallRules, ModelCatalog   Settings (Task 4)
ShepitCore MenuModel, StatusText, CallOffer, AddWord, SettingsValidation, KeyNames; app AppDelegate, MenuController, AppHost*, OverlayPanel, CallPanel, HotkeyCenter, Paster   (Task 5)
ShepitCore DateFormatter+English.swift, HomeModel, StatisticsPage, Period; app HomeSection, Statistics*, PeriodMenu   (Task 6)
ShepitCore DictationPage, MeetingPage, PeoplePage, DictionaryPage, NameImport; app Dictations*, Meetings*, People*, DictionarySection, ImportNamesSheet, WindowNavigation, MainView   (Task 7)
app/Tests/ShepitCoreTests/InterfaceLanguageTests.swift (new), MeetingNoteTests, MeetingQueueTests, MeetingPageTests, NameImportTests, MeetingNamesTests, MeetingSessionTests, MeetingStoreTests, SettingsTests, PeriodTests, StatisticsPageTests and the pages' tests
docs/manual-test-checklist.md                      U1–U10 written with this plan; results at the gates
README.md, examples/settings.json, docs/architecture.md, docs/future-ideas.md, docs/releases/<version>.md   (Tasks 3 and 9)
```

---

### Task 1: Strings in the app bundle, and the check (spec §5.1, §5.5, §10.1) (risky)

- **Tests first** (`tests/strings_test.sh`, run by `make test` right after `swift test`; the shape of `icon_test.sh`: a temporary folder, `built`/`fail`, the Command Line Tools case skipped when that folder is missing):
  - **Compile:** `build-strings.sh` on the real `Localizable.xcstrings` and `InfoPlist.xcstrings` into a Resources folder holding an old `uk.lproj`: `en.lproj` and `uk.lproj`, each with `InfoPlist.strings`, and `uk.lproj/Localizable.strings` once the catalog has Ukrainian (from Task 3); nothing of the old folder left. Skipped without `xcstringstool`.
  - **A catalog that doesn't compile** (a made-up broken one): the script fails and says why.
  - **No `xcstringstool`** (`DEVELOPER_DIR=/Library/Developer/CommandLineTools`): exit 0, "built in English only", no `.lproj`.
  - **`strings.py check`**, table-driven on a good made-up catalog and hand-written `.stringsdata` (`{"source": …, "tables": {"Localizable": [{"key": …}]}, "version": 1}`), one line per fault, each with its own message: a key the code uses missing from the catalog; a catalog key the code doesn't use; a stale key; no Ukrainian, or an empty one; `%@` against `%lld`; `%1$@ … %2$lld` reordered as `%2$lld … %1$@` passes, swapped without positions fails; an integer placeholder without plural forms fails, unless its comment says "not a count"; a plural without `few`; a source file without its `.stringsdata` ("run make strings"); an `InfoPlist.xcstrings` English value that differs from `Info.plist`, and one without Ukrainian; a string marked "needs review" passes. `--allow-untranslated` turns only the missing Ukrainian into a count.
  - **`strings.py sync`** on a made-up catalog with a stale key: prints it with its Ukrainian and removes it.
  - **The real catalog:** `strings.py check --allow-untranslated` (the flag goes in Task 8).
- **The change:**
  - **`Package.swift`:** `ShepitCore`, `ShepitEngines` and `Shepit` get `.unsafeFlags(["-emit-localized-strings", "-emit-localized-strings-path", Context.packageDirectory + "/.build/strings/<Target>"], .when(configuration: .debug))`.
  - **`scripts/strings.py`** (Python 3, run with `python3 -I`, no packages), on the `.stringsdata` of the three targets' current source files only (one left by a deleted file is skipped):
    - `sync`: `xcrun xcstringstool sync`, then prints and removes each stale key;
    - `check [--allow-untranslated]`: the rules of the test above, in Python alone;
    - `todo [files…]`: the keys without Ukrainian, by source file and line;
    - `fill <map.json>`: a flat map of key to Ukrainian (a plural as `{"one", "few", "many", "other"}`) into the catalog, state `translated`, refusing a value whose placeholders break the check's rule; written as Xcode writes it (indent 2, `" : "`, keys sorted, no escaping of Ukrainian), so a later edit in Xcode makes no whole-file diff;
    - `literals <files…>`: prose literals that no lookup reaches (the inventory's counter, kept).
  - **`make strings`:** touches the three targets' sources that have no `.stringsdata`, `swift build --package-path app`, `strings.py sync`.
  - **`scripts/build-strings.sh <Resources folder>`:** removes `en.lproj` and `uk.lproj` there (`build/Shepit.app` is never cleaned), then `xcrun xcstringstool compile` of both catalogs. Without the tool: "built in English only", exit 0. A compile that fails: its error, exit 1.
  - **`build-app.sh`:** runs it after the icon, before signing; with `SHEPIT_NO_INSTALL=1` it stops after signing `build/Shepit.app`. **`Info.plist`:** `CFBundleDevelopmentRegion` `en`.
  - **`InfoPlist.xcstrings`:** the three prompts (`NSMicrophoneUsageDescription`, `NSAudioCaptureUsageDescription`, `NSSpeechRecognitionUsageDescription`), English as in `Info.plist`, with their Ukrainian (macOS's own names, checked on this Mac).
  - **`Localizable.xcstrings`:** made by `make strings`: the SwiftUI literals there are today (about 200), no Ukrainian yet.
- `make test` green. Commit `Interface language: the string catalog in the app bundle, and a check that it matches the code`.

### Task 2: The note's own words in English (spec §6) (risky)

- **Tests first** (`ShepitCoreTests`):
  - **What a new note writes** (`MeetingSessionTests`, `MeetingNoteTests`, `MeetingQueueTests`, `SettingsTests`): `[Participants] …` headers, "⚠ Recording interrupted at 14:31:00", "⚠ The microphone stopped recording at …", "⚠ Call audio stopped recording at …", "⚠ not recognised", and `myName` "Me" when `meetingMyName` is empty and the account has no full name. The existing tests that check what is written change to these words.
  - **What a note reads, on the literal words** (`@Test(arguments: ["Participants", "Співрозмовники"])`, and `["⚠ not recognised", "⚠ не вдалося розпізнати"]`): never a person in `Names.key`; a paragraph of its own with Join lines (`MeetingPage.paragraphs`); left out by `NameImport.align`; the unrecognised line kept as the entry's text by `MeetingNote.parse`, counted as 0 words by `MeetingStore`, left out of word shares by `MeetingPage`. The tests that use the constants today get the literals as arguments.
  - **The old database** (`MeetingStoreTests`'s upgrade fixture): its raw SQL row has the literal `Співрозмовники`, and `people` and `knownNames` still treat it as no one.
  - **Add notes…** (`MeetingStoreTests`): an old note with "Я" added while `myName` is "Me" has "Я" as you.
- **The change:**
  - `MeetingNote`: `callLabel = "Participants"`, `isCallLabel(_:)` true for it and "Співрозмовники"; the English ⚠ lines.
  - `MeetingQueue`: `failedText = "⚠ not recognised"`, `isFailedText(_:)` true for it and "⚠ не вдалося розпізнати".
  - Each place that compares today calls the check: `Names.key`, `MeetingPage` (paragraphs, shares), `NameImport.align`, `MeetingNote.parse`, `MeetingStore`'s word count. `Speakers.relabel` keeps taking the label the session wrote.
  - `Settings.myName`: "Me". `MeetingStore.add(note:you:)`: when `you` is "Me" and the note has no "Me", "Я" is you.
  - Settings → Engines' speaker detection hint: "Without it every call voice stays “Participants”".
- `make test` green. Commit `Meetings: a note's own words are English; old notes read as before`.

### Task 3: The interface language: the setting, the launch, Restart Shepit (spec §4) (risky)

- **Tests first:**
  - **`InterfaceLanguageTests`** (new), with `@Test(arguments:)`: `read(settingsData:)` gives `.system` for nil, JSON that isn't an object, no key, `"fr"` and a number, and `.en` and `.uk` as written; `languages` is nil for `.system`, `["en"]` and `["uk"]`; `restartBlocked(_:)` on an `AppSnapshot` is nil when idle and when a meeting is done or interrupted, and a reason while a dictation records or transcribes and while a meeting records, finishes or detects speakers.
  - **`SettingsTests`:** the default `"system"`; `"en"` and `"uk"` kept; `"fr"` gives `settings.json: "interfaceLanguage" must be one of: system, en, uk` and the default.
- **The change, `ShepitCore`:**
  - `InterfaceLanguage` (new): `enum InterfaceLanguage: String { case system, en, uk }`, `read(settingsData:)` with `JSONSerialization` only (no `Settings`, no localized string), `languages`, `restartBlocked(_:)`.
  - `Settings.interfaceLanguage` (default `"system"`) on Appearance's page, first; its validation as `theme`'s; `Settings.interfaceLanguages: [Choice]`: Same as macOS (looked up), English and Українська (never looked up).
  - `AppAction.restart`.
- **The change, the app:**
  - `main.swift`, its first statement: `InterfaceLanguage.read(settingsData: try? Data(contentsOf: Paths.settingsFile))`, kept as the launch value, and for `.en`/`.uk` `UserDefaults.standard.setVolatileDomain(["AppleLanguages": languages], forName: UserDefaults.argumentDomain)`, before the `switch` of commands.
  - `WindowModel.restartBlocked: String?`, set in `MainWindow.show(_:)` from each snapshot (which `refreshStatus` renews on every state change), passed through `MainView` and `SettingsView` to `AppearanceSection`.
  - `AppearanceSection`: first row Interface language, a `ChoicePicker` over `interfaceLanguages`. While its value differs from the launch value and `settings.json` has no errors, the line "Shepit shows the new language after a restart" and **Restart Shepit**, greyed with the reason as its hint; shown only when Shepit runs from an app bundle.
  - **Restart:** the action sets `restartRequested` and calls `NSApp.terminate(nil)` (the quit path as now: engines unloaded first). `applicationWillTerminate`, when it is set, starts `/bin/sh -c 'while kill -0 "$0" 2>/dev/null; do sleep 0.2; done; sleep 1; exec /usr/bin/open "$1"' <pid> <bundle path>`. A quit that is cancelled starts nothing.
  - `SettingsModel.Section.appearance`: its line "How Shepit looks and which language it speaks."
  - `examples/settings.json` and the README's settings table: `interfaceLanguage`.
  - `make strings`; the Ukrainian of this task's strings (`todo`, `fill`).
- `make test` green. Commit `Settings: the interface language in Appearance, set at launch, with Restart Shepit`.

### Task 4: GATE — Settings in Ukrainian (spec §5.2, §7, §8, §11)

- **Tests first:** `counted(_:one:other:)` gives the `one` text for 1 and the `other` for 0, 2 and 21 (English, as the tests run with no catalog).
- **The controls** (`Window/Controls.swift`): `ChoicePicker`, `NumberMenu`, `Caption` and `HintedCheckbox` take a `LocalizedStringResource` title (every caller passes a literal); `HintedCheckbox` resolves it with `String(localized:)` for its `NSButton`. `Hinted` takes a `LocalizedStringResource` hint and has a `Hinted(verbatim:)` for a built one (`clash(…) ?? String(localized: "…")`, `CallsSection`'s `about`, `MeetingsSection`'s `hint`). `SettingField.prompt` and `EditableTitle.placeholder` stay `String`; their literal callers say `String(localized:)`. `NumberMenu`'s `text:` closures return `String(localized:)` ("Never", "Forever", "Delete at once"; "After …" as one key).
- **Shown raw values:** `SettingsModel.Section.title` beside its raw value, which stays what the window remembers; the sidebar and the page header show `title`; `line` looked up. `CallRule.Match` and `AccentColor` (its VoiceOver name) get titles.
- **Settings' words built in `ShepitCore`:** the `Choice` titles (themes, modes, speech languages as «Українська», «Англійська», «Автовизначення», overlay styles, call modes and their `about`), `ModelCatalog`'s and the engines' shown descriptions.
- **Two kinds of language** (§7): "Dictation language" in Settings → Dictation, "Meeting language" in Settings → Meetings.
- **Ukrainian** for every string Settings shows, by §8 (`make strings`, `todo`, `fill`); `strings.py literals` on the task's files.
- **The gate:** Claude builds with `SHEPIT_NO_INSTALL=1` and looks first (Execution notes), then asks, then `scripts/install.sh`. The author, in both languages: U1, U2 for the window and Settings, U3, U10, and nothing cut off. Remarks fixed in this task.
- `make test` green. Commit `Settings in English or Ukrainian`, with the author's words in Progress.

### Task 5: The 🎙 menu, the app menu, the panels, alerts and notices (spec §3)

- **`ShepitCore`:** `MenuModel` (`MenuItem.init` takes a `LocalizedStringResource`), `StatusText` (its counts through `counted`, its sentences as whole keys), `CallOffer` (`readyDetail`, `Panel.text`), `AddWord`, `SettingsValidation`'s messages (the key and the values as placeholders), `KeyNames`' word names for display ("Space", "Escape"; the symbols stay; the names a hotkey is parsed from don't change).
- **The app:** `AppDelegate`'s app menu, `MenuController`, `AppHost.showAlert` taking a `LocalizedStringResource` and every `NSAlert` in `AppHost`, `AppHost+Meetings` and `AppHost+Calls`, `OverlayPanel`'s states and notices, `CallPanel`, `HotkeyCenter`'s problems, `Paster`'s errors, the Add word window. `MeetingApps`' and `MeetingTitle`'s words are other apps' and stay; the debug commands' printed output stays English (§3).
- **Ukrainian** for all of them, with the plural forms of every count (`make strings`, `todo`, `fill`); `strings.py literals` on the task's files.
- **Tests:** the existing English tests (`MenuModelTests`, `StatusTextTests`, `CallOfferTests`, `AddWordTests`, `SettingsTests`' messages, `KeyNamesTests`) pass unchanged.
- `make test` green. Commit `The menus, the panels and the alerts in English or Ukrainian`.

### Task 6: GATE — Home, Statistics, dates (spec §5.3, §5.4)

- **Tests first** (`InterfaceLanguageTests`, `PeriodTests`, `StatisticsPageTests`): `DateFormatter.shown(_:_:locale:)` with `uk`: "11 грудня (пʼятниця)", "11 груд.", and a month's group title "Грудень 2026" with its first letter raised; with `en`, what `english` gives today; the weekly title "Week of 7 Dec" built from a looked-up "Week of \(date)" and a `d MMM` date.
- **The change:**
  - `InterfaceLanguage.shownLocale`: `uk` when `Bundle.main.localizations` has it and `Bundle.main.preferredLocalizations.first` is `uk`, otherwise `en`, so the dates and the words are one language and the tests (whose bundle has no localizations) stay English on any Mac. `DateFormatter.shown(format, calendar, locale: = .shownLocale)` shares `english`'s setup; `english` stays for data (`FailedAudio`'s file name, the note's headers and front matter, `MeetingFileName`).
  - Shown dates in `DictationPage`, `MeetingPage`, `PeoplePage`, `Period` and `StatisticsPage` use `shown`; a month's group title is raised; `'Week of' d MMM` becomes a looked-up sentence around a `d MMM` date.
  - `HomeModel`, `StatisticsPage` (its `tile`, `failure` and line builders take the localizable type; counts by the rules in Execution notes), `Period`, `PeriodMenu`, `StatisticsModel.Tab` (a title; its raw value stays remembered), `HomeSection`, `StatisticsView`, `StatisticsOverview`, `StatisticsDictation`, `StatisticsMeetings`, with Ukrainian; `strings.py literals` on the task's files.
- **The gate:** Claude builds with `SHEPIT_NO_INSTALL=1` and looks first, then asks, then `scripts/install.sh`. The author, in both languages: the 🎙 menu, the app menu and About (U2 complete), an alert, U4 (`panel-test`, `overlay-test`, then a real dictation), Home and Statistics with U5's dates and counts, nothing cut off (the dictation panel's width, the menu's title). Remarks fixed in this task.
- `make test` green. Commit `Home, Statistics and dates in English or Ukrainian`, with the author's words in Progress.

### Task 7: Dictations, Meetings, People, Dictionary (spec §5)

- **`ShepitCore`:** `DictationPage`, `MeetingPage` (its own words; a note's labels are shown as written, §11), `PeoplePage` (its sentences with counts as whole keys: "Saved from \(n) meetings", "May also be in …"), `DictionaryPage`, `NameImport`'s messages, the names shown for a meeting without one ("Teams call", "Meeting"): through `String(localized:)`, `counted` and builders that take the localizable type.
- **The app:** `DictationsModel`/`DictationsView`, `MeetingsModel`/`MeetingsView` (`CallApp.title` where it shows `app.rawValue`; "you · \(share)" as one key), `PeopleModel`/`PeopleView`, `DictionarySection`, `ImportNamesSheet`, `WindowSection` (a title; its raw value stays remembered), `WindowNavigation`, `MainView`; every `.accessibilityLabel` and `.help` included.
- **Ukrainian** for all of them (`make strings`, `todo`, `fill`); `strings.py literals` on the task's files.
- **Tests:** the existing English tests of the pages pass unchanged.
- `make test` green. Commit `Dictations, Meetings, People and Dictionary in English or Ukrainian`.

### Task 8: GATE — every string, the whole app (spec §10)

- `--allow-untranslated` comes off in `make test`: a string without Ukrainian fails it.
- `strings.py literals` on every file of the three targets: each literal left is named as not interface in Progress, or converted here.
- If `slack-calls` merged and isn't in this branch yet: rebase, its strings looked up and translated.
- **The gate:** Claude builds with `SHEPIT_NO_INSTALL=1` and looks first, then asks, then `scripts/install.sh`. The author goes through U1–U10 in both languages, U6 with a real meeting and an old note; nothing cut off; the open and save panels (Meetings folder, Add notes…, Import names) seen in Ukrainian or noted as macOS's own. Remarks fixed in this task.
- `make test` green. Commit `Interface language: every string in Ukrainian`, with the author's words in Progress.

### Task 9: Docs and version (end of branch, `docs/process.md` §5)

- README: Interface language in Appearance, Restart Shepit, that a note's own words are English, the speech languages renamed, that macOS's permission prompts follow macOS's language for Shepit; `interfaceLanguage` in the settings table (from Task 3).
- `docs/architecture.md`: a part "Interface language" (the catalog, sorted and stable as `sync` writes it; `make strings` and the check; `todo`/`fill`; the launch; the sinks taking `LocalizedStringResource`; the count rules; stored values keep English) and its row in the table.
- `docs/future-ideas.md`: Next item 2 to "Done lately"; the idea marked done; "Interface language: left open" with what the build leaves.
- The version agreed with the author (0.11.0 or 0.12.0, by merge order), in `Info.plist` and `docs/releases/<version>.md`.
- Then the end-of-branch reviews (`docs/process.md` §5), the author's `/thermo-nuclear-code-quality-review`, and the question "open the PR?".

## Open questions

- Task 9: the version.

Settled at the gates with no remark from the author: how Restart Shepit opens Shepit (Task 4's) and the open and save panels (Task 8's).

## Progress

- 2026-12-11: the inventory and the spec (`e25f00c`, `6e31c84`, `797ae00`); the spec approved by the author (`9ce67e1`); this plan written; U1–U10 written in `docs/manual-test-checklist.md` (`1800e20`).
- 2026-12-11: the plan reviewed by the critic and the improver ("What the plan review found"); the spec sharpened to match.
- 2026-12-11: the plan approved by the author ("Так, затверджую"), with the review's changes and the permission prompts following macOS's language for Shepit.
- 2026-12-11, Task 1 done. `Package.swift` writes each source file's strings in the debug build (`.build/strings/<Target>`); `scripts/strings.py` (`touch-unbuilt`, `sync`, `check`, `todo`, `fill`, `literals`); `make strings`; `scripts/build-strings.sh` in `build-app.sh`, which stops after signing with `SHEPIT_NO_INSTALL=1`; `CFBundleDevelopmentRegion`; `InfoPlist.xcstrings` with the three prompts in Ukrainian; `Localizable.xcstrings` with the 217 keys the code has today, no Ukrainian yet. `tests/strings_test.sh` in `make test`; three mutations of the check each failed it. `SHEPIT_NO_INSTALL=1` made `build/Shepit.app` with `en.lproj` and `uk.lproj`, the installed app untouched. Found while building: `strings.py save()` writes as `xcstringstool` does, byte for byte (an empty object on three lines, no newline at the end); the compiler rewrites a `.stringsdata` only when its strings change, so a file's time can't tell whether it is current, and `check` reads the last debug build's strings (`make test` and `make strings` build first). The task reviewer's findings fixed: the empty key (`Text("")` twice, `Toggle("")`) made verbatim, as no Ukrainian could fill it; `literals` judges the text before each literal, not its whole line, so a shown string on a `hasPrefix` line is listed; `make strings` builds whisper first; `fill` writes nothing when any value is wrong, and refuses a value that isn't text; no `shouldTranslate` exemption; tests for the InfoPlist keys, `todo`, `literals` (the UTF-8 column) and a mixed `fill`. Left: `literals` garbles a literal with quotes inside an interpolation (noise, nothing missed). `make test` green.
- 2026-12-11, Task 2 done. New notes write `[Participants]`, "⚠ Recording interrupted at …", "⚠ The microphone stopped recording at …", "⚠ Call audio stopped recording at …", "⚠ not recognised" and "Me" (`Settings.unnamed`); `MeetingNote.isCallLabel` and `MeetingQueue.isFailedText` take the old words too, in `Names.key`, `MeetingPage`'s shares and paragraphs, `NameImport.timed`, `MeetingNote.parse` and `MeetingStore.words`; `MeetingStore.add(note:you:)` takes an old note's "Я" as you when `you` is "Me" and the note has no "Me". The reading tests run on the literal old and new words; putting back the one-word comparison in each of the eight places failed a test. The task reviewer found no bug; taken: the README, `docs/architecture.md` and checks M8, M13 and L12 say the new words (with the old ones before 0.11), and U6 uses an old note that ends with "⚠ Запис перервано о …"; a test that "Me" wins over "Я" and that the old "Я" is linked to You; `add(note:you:)` written plainer. `make test` green (795 tests).
- 2026-12-11, Task 3 done. `InterfaceLanguage` (`read(settingsData:)` raw with `JSONSerialization`, `languages`, `restartBlocked`, `launched`); `main.swift` sets it first, for every command, merged into the argument domain; `Settings.interfaceLanguage` on Appearance's page, first, validated as `theme` is; `AppAction.restart`: `AppHost` quits, `AppDelegate.applicationWillTerminate` starts the waiting `/bin/sh` that opens Shepit again, a cancelled quit clears the request; `WindowModel.restartBlocked` from each snapshot to `AppearanceSection` through `MainView` and `SettingsView`; the restart line shows while the picker differs from the launch value, `settings.json` has no errors and Shepit runs from an app bundle; `examples/settings.json` and the README's row; six strings with their Ukrainian. The task reviewer found nothing that must change; checked in scratch apps: nothing looked up before the language is set, other argument-domain keys kept and nothing persisted, the helper outlives the app and reopens it once (a path with spaces too), bad files give Same as macOS. Taken: Restart checks the state itself, as a minimised window's button may be a moment old. Left: no test of the argument-domain merge (four lines, seen working in the reviewer's scratch app). `make test` green (798 tests).
- 2026-12-11, Task 4 built, before its gate. `counted(_:one:other:)`; `ChoicePicker`, `NumberMenu`, `Caption`, `HintedCheckbox` and `ShortcutField` take a `LocalizedStringResource` title, `Hinted` a hint or a `verbatim:` one; `SettingsModel.Section.title` and `WindowSection.title` (moved here from Task 7, so «Параметри» is seen at this gate), `CallRule.Match.title`, `AccentColor.title`; the `Choice` titles, `hotkeyClash`'s sentences, `CallMode`, the meeting models' jobs, `MeetingFileName.validate` and `StatusText`'s durations through `counted`; "Dictation language" and "Meeting language". Also what Settings shows from `AppHost` (the engines' language notes, Launch at login's problems, the two Clear… alerts) and `HotkeyCenter`'s problems, moved here from Task 5. Every string Settings shows has its Ukrainian (410 keys, 137 left for Tasks 5–7). The idle unload's items say «5 хвилин без дії», as «через 1 година» would be wrong. The engines' language note said "choose Ukrainian or English in General", a page that has no language: now "as the Dictation language". On this Mac macOS calls Accessibility «Доступність» and Login Items «Автозапуск», so the spec's §8.2 example is corrected. The task reviewer found no bug; taken: the strings above, sixteen Ukrainian fixes (among them «Призначення: %@», «Назавжди», «За годинником», «Максимальна тривалість запису», «у памʼять» where "load" meant memory), and tests of the two new titles. For the author at the gate: «тека» or macOS's «папка», «застосунок» or «програма», «вибрати» or «обрати». Left as not interface: `ModelDownloader`'s technical errors (a checksum, an HTTP status). `make test` green (799 tests).
- 2026-12-13, Task 4's gate. Installed (`5f8a569`); the author checked Settings in both languages. The words: «Налаштування», not «Параметри»; «папка»; «програма»; «вибрати». «Same as macOS» is «Як у системі (macOS)». Nineteen strings changed in the catalog, the spec's glossary with them; macOS's own «Системні параметри» stays. The author also saw Home, Meetings, Dictations, Dictionary, People and Statistics still in English, as Tasks 5–7 planned; their remarks name what must be Ukrainian there (Status, No call right now, Recent dictations and meetings, the hints, This week, the people list and transcript hints, Copy, Open note, Import names, Merge into, Delete all the lines, Give this line to, New person, Delete line, Last 6 months, since …, the counts, Delete voices, Statistics throughout).
- 2026-12-13, Task 5 done. The 🎙 menu (`MenuItem(title:)` takes a `LocalizedStringResource`, `MenuItem(verbatim:)` a text already shown as is: a dictation, a problem, a language's name), the status line, the app menu (macOS's own words: «Про Shepit», «Завершити Shepit», «Відмінити», «Вибрати все»), the call panel (`CallApp.callName` for "Teams call", `readyDetail`'s counts), the dictation panel's states and every notice it shows (`Controller`, `MeetingSession`, `AudioRecorder`, `Spectrum`), the alerts (Add word, Meeting name, quitting while recording), `settings.json`'s and `dictionary.json`'s messages (the key a placeholder, the predicate «має бути …» its own key, as the key is a code name nothing agrees with; a range's numbers are text, so they need no plural), the space key's name («Пробіл»). `showAlert` and `panel.message` keep taking a `String`: their callers mostly pass an error's own description; each literal passed is looked up. The test panels (`panel-test`, `overlay-test`) show the real notices' words, so their width is seen in Ukrainian. Fixed in passing: the settings error named an "Edit settings…" that no longer exists; it now names Open settings file. macOS calls the pane «Записування системного звуку й екрана» (read from this Mac). Left as not interface: the engines' own errors (a library's failure, shown after «Помилка:»), the debug commands' output, sample speech, sound and key names, brands. `make test` green (799 tests); 134 strings left for Tasks 6–7.
- 2026-12-13, Task 5's review (sonnet, high): no bug in the code; taken: six Ukrainian wordings («Час розпізнавання вичерпано», «Не вдалося записати: %@», «Використовується в назві файлу нотатки», …). Left: the other key names stay as written on the keys (Escape, Return); only the space bar is named.
- 2026-12-13, Task 6 built. `DateFormatter.shown` (the window's and the menu's dates) and `InterfaceLanguage.shownLocale` (Ukrainian only when the bundle has it and Shepit runs in it, so the tests stay English); `english` stays for data. A month's group title and a month bucket are raised («Грудень 2026»); "Week of" is a sentence around a `d MMM` date. Home (its hints as whole sentences, rules included), Statistics (tiles, lines, the heatmap's days and tooltip, the call offers' outcomes, "vs previous"), the period menu and its Custom… popover, `Period`'s titles. A sentence with two numbers has the first as text, so its plural follows the second; compiled and checked: «2 з 3 зустрічей», «2 у 5 зустрічах», «Пн 9:00 — 5 диктувань». Decimals follow the shown locale («0,6 год»). The bucket word ("per day", "in a day") is the one piece put into sentences: each takes it after «за», where it has one form («за день»). Tests: Ukrainian dates (four formats, the raised month) and English without translations in the bundle. The gate moves to Task 8: the author asked for every page at once, so one install shows them all. `make test` green (802 tests); 96 strings left for Task 7.
- 2026-12-13, Task 6's review (sonnet, high): no bug in the dates or counts; taken: Speed over time's axis ("%g s") looked up with the shown decimals, `shownLocale` read once, shorter or plainer Ukrainian («%@ до попереднього», «Очікування після зупинки», «за %lld слів/хв», «за правилом для назви дзвінка»). Left: counts grouped by `.formatted()` follow the Mac's region (spec §5.4), so a Ukrainian region with the English interface shows «1 234» beside "0.6 h".
- 2026-12-13, Task 7 done, with Task 8's first step. Dictations (day titles, counts, Kept for …, search), Meetings (the list's groups, the page, its questions and notices as whole sentences: "Can't rename %@" and the like, not a verb joined to a file name), People (details, voices, the talk tiles, May also be in …), the Dictionary page (its parts, groups and hints, the Replace hint one sentence with or without meetings), Import names (the merges and the file's start as whole sentences), the navigation hints ("Back to %@: %@" one key each way), the sidebar. A Settings page in a hint shows its title, not its raw value. Joins of two shown values ("name · time") are verbatim, not keys. The words written into notes stay English ("Person N", spec §6). Every string now has its Ukrainian (645 keys): `tests/strings_test.sh` runs `check` without `--allow-untranslated`, so a new string without Ukrainian fails `make test`. The sweep of every file leaves only what is not interface: brands, keys, note words, sample speech, the debug commands' output, the engines' technical errors. `make test` green (802 tests).
- 2026-12-13, Task 7's review (sonnet, high): no bug; taken: three wordings («до якої його віднесло визначення мовців», «Без звуку», «Кому віддати цей рядок»). Left: a person's name after a preposition or verb doesn't decline («Обʼєднати Олена К. з …»), as names are the user's own text; «Прибрати» names both Drop and Remove, as the glossary has it.
- 2026-12-14, Task 8's gate. `slack-calls` hasn't merged (`main` still `18917a0`), so nothing to rebase. Built, looked at, then installed with the author's yes (`c42ec9b`, 726 Ukrainian strings, the three permission prompts in `uk.lproj/InfoPlist.strings`). The author went through the whole app in both languages, U1–U10: «Все гаразд». No remarks, so nothing changed after the gate.
- 2026-12-14, Task 9: docs, and the version 0.11.0 the author chose (`726ea01`).
- 2026-12-14, the end-of-branch reviews (code and security, sonnet, high): no bug, no data or privacy problem. The author picked one point: People said "1 words" for one word (older than this branch); now "1 word". On another, a list such as Russian, Ukrainian, English, where macOS gives Shepit Ukrainian, the author's words: «якщо мови, яка в macOS, немає у нас в списку, то використовується англійська як дефолтно». So Same as macOS now looks only at macOS's first language for Shepit: Ukrainian if it is, English otherwise (`InterfaceLanguage.languages(macOS:)`, always set in the argument domain); seen in a scratch app with that list, with `uk-UA, en` and with a per-app list. Left: "10.0 h" for 9.96 hours (rounding, older than this branch); the restart flag is cleared on the one path that cancels a quit, the only one today; Restart's action has no app-bundle check, as only the button that has one sends it.
- 2026-12-14, the author's thermo-nuclear review; the author took all four points. The dictation panel's notices (`OverlayPanel.message`), `MeetingsModel.failed` and `askToClear` take a `LocalizedStringResource`, with `message(verbatim:)` for text already shown as is: a new notice written as a literal is now in the catalog and needs its Ukrainian, where before it compiled, stayed English and passed `make test` (30 `String(localized:)` wrappers gone). `settings.json`'s messages are all one shape, `fault(key, problem)`: the key's path and a predicate, 10 keys with the file's name in them gone and 5 predicates added. `--allow-untranslated` removed, as nothing runs it since Task 8. `shownLocale` moved to `InterfaceLanguage.swift`, the date file renamed `DateFormatter+Shown.swift`. Looked at and left: Restart's blocked state carried through four views (the greyed button with its reason is what U3 checked), `interfaceLanguage` a string as `theme` and the other pickers' settings are, an enum's title switch beside its English raw value (a literal per case is what the catalog sees), the pages' models taking looked-up `String`s (they hold data too).
