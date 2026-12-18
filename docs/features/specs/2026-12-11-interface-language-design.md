# Shepit in English or Ukrainian: design

- **Date:** 2026-12-11
- **Status:** approved by the author on 2026-12-11; §3, §4.3, §5.1, §5.3, §5.5, §5.6, §6, §8.2 and §10.2 sharpened by the plan review on 2026-12-11.
- **Place in the build order:** "Next" item 2 in `docs/future-ideas.md`, "Shepit in English or Ukrainian" under "New ideas".
- **Version:** agreed at the end of the branch: 0.11.0 or 0.12.0, by whether this branch or `slack-calls` (which plans 0.11.0) merges first.
- **Builds on:**
  - the window shell design, `2026-11-13-window-shell-design.md` §6: Settings, Appearance among them;
  - the meetings design, `2026-11-14-meetings-design.md` §4 and §8: the store's person keys, and the note's headers changed with it;
  - the voices design, `2026-11-17-voices-design.md`: `Person N` and names given by voice;
  - the transcript format design, `2026-12-03-transcript-format-design.md` §4: the three shapes of a header.

## 1. Intent

Shepit's interface is English with a few Ukrainian words in it: the call side is `[Співрозмовники]` in a meeting, a ⚠ line says "Запис перервано о 14:31:00", and a line that couldn't be recognised says "⚠ не вдалося розпізнати". Nothing says why those are Ukrainian and the rest isn't. The author (2026-12-11, dictated): the interface is a jumble; make it consistent, and let the user switch the interface language.

This part gives Shepit two interface languages, English and Ukrainian, chosen in Settings → Appearance. Every word Shepit shows comes from the one chosen. The note's own words are a file's, not the interface's: they become English in every new note, whatever the interface, and every note written before keeps reading.

## 2. Decided by the author

Before the spec (2026-12-11): two interface languages, English and Ukrainian, and the user switches between them.

Round 1 (2026-12-11, dictated):

- **The interface language and a note's language are separate.** This part changes only the interface. A note's text is in the meeting's speech language (Ukrainian, English or Auto-detect), and the interface language doesn't touch it: a Ukrainian interface can write an English note and the other way round. (Q1; none of the options offered: the interface language at Start, recommended; always English; as today; the meeting's speech language.)
- **Shepit's own words in a note are always English.** A note is a file, and the interface doesn't reach what is in a file. The call label, the ⚠ lines, the unrecognised line and `Person N` are written in English whatever the interface; only `Співрозмовники` needs a new name. A note written before keeps its Ukrainian words and reads as it does today.
- **The call label is `Participants`** in new notes (Q5; the author's choice: `Others` was recommended, `Call` and `Remote` offered).
- **Shepit's own setting, Same as macOS by default** (Q2, recommended): `interfaceLanguage` in `settings.json`, chosen in Settings → Appearance from Same as macOS, English and Українська. Same as macOS also lets macOS's per-app language decide; it is Ukrainian only when macOS's first language for Shepit is (§4.2). This Mac's language list starts with English, so nothing changes for the author until they choose.
- **The language changes after a restart, with Restart Shepit next to the choice** (Q3, recommended), greyed while a dictation or a transcript runs.
- **Claude translates, after the author approves a glossary** (Q4, recommended): the glossary is §8; the author checks each part in the installed app at the gates and can change any string in Xcode's catalog editor; `make test` fails while a string has no Ukrainian.

## 3. Goals, non-goals, anti-goals

- **Goals:**
  - every word Shepit shows is in the interface language: the 🎙 menu, the app menu, the window and Settings, the call panel, the dictation panel and its notices, alerts, hints and VoiceOver labels, dates and plurals; the three permission prompts macOS shows for Shepit are translated too, and macOS shows them in its own language for Shepit (§5.6);
  - the user chooses the language in Settings → Appearance, and Restart Shepit shows it (§4);
  - a new note's own words are English in both interface languages: `[Participants]`, the three ⚠ lines, the unrecognised line, and "Me" for "Я" (§6);
  - a note written before keeps reading as it does today: `[Співрозмовники]` stays the call side (never a person, left alone by Join lines and Import names), "⚠ не вдалося розпізнати" stays an unrecognised line, and the `Співрозмовники` keys in `meetings.sqlite` keep working;
  - a new string without Ukrainian, or a string the code no longer uses, fails `make test`.
- **Non-goals:**
  - the speech languages (Dictation language and Meeting language: Ukrainian, English, Auto-detect), which are recognition settings and stay as they are; a note's text follows them, never the interface;
  - the default style prompt (a Ukrainian sentence the engine imitates), the built-in drop phrases, the fillers and the Ukrainian mute-button labels Shepit reads in Teams and Meet: they are speech or other apps' words, not Shepit's interface;
  - the debug commands' own output (`call-watch`, `bench`, `voices-check`…), the logs, `settings.json`'s keys and placeholders, and the README and docs, which stay English;
  - more languages: the way strings are kept allows a third, but none is planned.
- **Anti-goals:**
  - no note, database or file depends on the interface language, and none written before is changed;
  - no interface language in a speech setting, and no speech language in the interface choice (§7);
  - nothing sent over the network, no translation service.

## 4. The choice

### 4.1 The setting

- `interfaceLanguage` in `settings.json`: `"system"` (Same as macOS, the default), `"en"` or `"uk"`. A file without the key reads as `"system"`; a value that isn't one of the three is reported as the other settings errors are, and Shepit starts as with `"system"`.
- Settings → Appearance, first row: **Interface language**, a picker with Same as macOS, English and Українська. English and Українська are always written in their own language, in both interfaces, so a user who picked the wrong one finds the way back. Same as macOS is translated («Як у системі (macOS)»), as the theme's is.
- `SettingsModel.Section.appearance` gets the key; its line becomes "How Shepit looks and which language it speaks." (or as close as the page's style allows).

### 4.2 At launch

- The first thing `main.swift` does, before any string is looked up, is read `interfaceLanguage` from `settings.json` and set the process's language list to one language (`AppleLanguages` in the argument domain): `"en"` or `"uk"` as chosen; for `"system"`, Ukrainian when the first language of macOS's list for Shepit (its own list, or Shepit's line in System Settings → General → Language & Region → Applications) is Ukrainian, English otherwise, also when Ukrainian comes later in the list (the author, 2026-12-14; macOS by itself would take the first language Shepit has). It reads the file raw, only this key, without the settings' validation, whose messages are themselves translated strings: the first string looked up fixes the language for the whole run.
- Nothing is written to Shepit's preferences.
- It runs for every command, so `Shepit panel-test` and `Shepit overlay-test` show the panels in the chosen language.
- A file that can't be read or parsed is `"system"`.

### 4.3 Restart Shepit

- When the picker's value differs from the one Shepit started with and `settings.json` has no errors (with errors the picker shows the default, not what Shepit started with), a line under it says "Shepit shows the new language after a restart", with **Restart Shepit**.
- Restart Shepit is greyed, with the reason in its hint, while a dictation runs (recording or transcribing) and while a meeting transcript runs, its finish (speaker detection) included.
- It quits Shepit and opens it again once the old process has exited, so the new one's hotkeys and microphone aren't held by the old. The reopening is set up as Shepit quits, so a quit that is cancelled leaves nothing waiting. It shows only when Shepit runs from an app bundle.
- Not pressing it is fine: the language changes at the next start (login, or quit and open).

## 5. The strings

### 5.1 One catalog in the app bundle

- `app/Resources/Localizable.xcstrings`, a String Catalog with English as the source language and Ukrainian. `app/Resources/InfoPlist.xcstrings` holds the three permission prompts.
- `scripts/build-app.sh` compiles both with `xcrun xcstringstool compile` into `Shepit.app/Contents/Resources/en.lproj` and `uk.lproj`, before signing. Without `xcstringstool` (no Xcode), the build goes on in English and says why, as it does without `actool` for the icon. A catalog that `xcstringstool` can't compile stops the build.
- `Info.plist` gets `CFBundleDevelopmentRegion` `en`.
- Not SwiftPM resources: `swift build` doesn't compile a catalog, and `Bundle.module` can't be found in a signed app built our way (§13).

### 5.2 In the code

- Every target looks strings up in `Bundle.main`, which in the app is `Shepit.app`: SwiftUI's literals (`Text("…")`, `Button("…")`, `Toggle`, `.help`, `Section`, `.accessibilityLabel`) already do; every other shown string is `String(localized:)`, in ShepitCore's pages as in the app's AppKit code.
- Shepit's own controls that take a title or a hint as a `String` (`ChoicePicker`, `NumberMenu`, `Hinted`, `HintedCheckbox`, `SettingField` and others) take a localizable one instead (`LocalizedStringResource`), so a literal passed to them is looked up too.
- A value that is stored keeps its English raw value, and its shown name is a translated title of its own: as `CallApp.rawValue` and `CallApp.title` today. This applies to every enum whose raw value is shown today (the Settings pages, the theme, the call modes, the periods, the speech languages' titles).
- Brand and product names are never looked up: Shepit, Teams, Zoom, Google Meet, whisper.cpp, WhisperKit, Parakeet, Apple Speech, Core ML, Obsidian.
- A comment for the translator (`comment:`) only where a word alone is ambiguous.

### 5.3 Plurals

- English keeps the shape the code has today: a string for one and a string for the rest ("1 word", "\(count) words"). The tests, which see the English keys, keep passing.
- The Ukrainian of a counted string has the plural forms in the catalog: one, few, many and other ("21 слово", "3 слова", "5 слів"). Counts built from a noun and an "s" (`StatusText.count`, `PeoplePage`, `StatisticsPage`) go through one helper, a string for one and a string for the rest.
- A count inside a sentence is a string of the whole sentence ("Saved from \(n) meetings"), as Ukrainian changes the noun's case with the sentence («з 3 зустрічей», «у 3 зустрічах»); no sentence is joined from translated pieces.
- A count shown with its thousands grouped ("1 234 words") keeps the grouping; its Ukrainian is the colon form, «слів: 1 234», which needs no plural.

### 5.4 Dates and numbers

- Month and weekday names follow the interface language: `DateFormatter.english` becomes a formatter in the interface's locale for what is shown ("11 грудня (пʼятниця)", "11 груд.", a month's group title "Грудень 2026" with its first letter raised). In tests it is English, as today.
- What is data keeps `en_US_POSIX`: file names (the failed audio's, `{weekday}` in a meeting's file name), the note's headers and front matter.
- Numbers already follow the Mac's region.

### 5.5 Keys in step with the code

- `make strings` builds with `-emit-localized-strings` and runs `xcrun xcstringstool sync`, which adds the code's new strings to the catalog and marks the ones it no longer uses stale.
- `make strings` lists a string the code no longer uses with its Ukrainian, so a renamed string's translation can be moved, and removes it.
- `make test` fails when the catalog isn't in step with the code (a string the code uses is missing, or one it doesn't is still there, stale or not), when a string has no Ukrainian, when a Ukrainian string's placeholders differ from the English one's by number and type (their order may differ), when a counted string has no Ukrainian plural or lacks one of its forms (a number that isn't a count is marked so in the code), and when `InfoPlist.xcstrings` differs from `Info.plist` or lacks Ukrainian. A string the author marks "needs review" in Xcode passes.

### 5.6 What stays as it is in the Ukrainian interface

- The note's words as a meeting shows them: `[Participants]`, `Person 1` (§6, and §11's call on the window).
- `settings.json`'s keys and values, and the placeholders of the meeting file name (`{title}`).
- The example words in two hints («пул реквест», "джира") and Preview's sample dictation: they are examples of Ukrainian speech.
- Errors written by macOS come in the interface language when macOS has it; an engine's own errors in English.
- What macOS draws from its own processes follows macOS's language for Shepit (its language list, or Shepit's line in Language & Region), not the choice made inside Shepit: the three permission prompts certainly, and the open and save panels if they turn out so. Writing the choice into Shepit's preferences would reach them, but would also overwrite what the user set for Shepit in Language & Region.

## 6. The note's words

- **New notes, in both interface languages:**
  - the call label is `Participants`: `[Participants] 2026-12-11 10:00:03`;
  - "⚠ Recording interrupted at 14:31:00", "⚠ The microphone stopped recording at 14:31:00", "⚠ Call audio stopped recording at 14:31:00";
  - a line that couldn't be recognised: "⚠ not recognised";
  - the microphone's label when `meetingMyName` is empty and the macOS account has no full name: "Me";
  - `Person N` as today.
- **Old notes read as today:**
  - `MeetingNote` knows both call labels, `Participants` and `Співрозмовники`. Each place that compares the label today takes either: `Names.key` (never a person), `MeetingPage.paragraphs` (stands alone), `NameImport.align` (left out). `Speakers.relabel` takes the label the session wrote, as today.
  - `MeetingQueue` knows both unrecognised lines. `MeetingNote.parse`, `MeetingPage` and `MeetingStore`'s word count take either.
  - The ⚠ lines are read only by their "⚠" start; their words change with nothing to read differently.
  - "Я" in an old note is read through `meetings.you`, as today; an old note added again with Add notes… while the microphone's label is "Me" has "Я" as you.
- Nothing in an old note or in `meetings.sqlite` is rewritten.
- The hint that names the call label (Settings → Engines, speaker detection) says `Participants`.

## 7. The two kinds of language

- **Interface language** (Settings → Appearance): which language Shepit speaks.
- **Dictation language** (Settings → Dictation, today "Language") and **Meeting language** (Settings → Meetings, today "Language"): what speech recognition hears. The 🎙 menu already calls them so; Settings now does too.
- The speech pickers keep their choices (Ukrainian, English, Auto-detect), translated as words: «Українська», «Англійська», «Автовизначення». The interface picker writes its two languages each in its own language. So the two pickers never look alike.
- Changing one never changes the other.

## 8. Ukrainian: the glossary and the style

### 8.1 Glossary (for the author's approval)

| English | Ukrainian | Note |
|---|---|---|
| dictation, dictate | диктування, диктувати | "5 dictations": «5 диктувань» |
| meeting | зустріч | Meetings section: «Зустрічі» |
| call | дзвінок | "Teams call": «Дзвінок Teams» |
| transcript | транскрипт | "Start meeting transcript": «Почати транскрипт зустрічі». Another word: «розшифровка» |
| note (a meeting's) | нотатка | |
| recording, record | запис, записувати | |
| recognise (speech) | розпізнати | speech recognition: «розпізнавання мовлення» |
| recognise (a person by voice) | впізнати | "recognised by voice": «впізнано за голосом» |
| speaker detection | визначення мовців | |
| person, people | людина, люди | People section: «Люди» |
| voice, voice sample, print | голос, зразок голосу, відбиток голосу | Remember voices: «Запамʼятовувати голоси» |
| name | імʼя; назвати | Import names: «Імпортувати імена» |
| line (of a transcript) | рядок | Join lines: «Обʼєднати рядки» |
| engine | рушій | Engines: «Рушії» |
| model | модель | |
| hotkey | гаряча клавіша | |
| Settings | Налаштування | the author's choice at the first gate; macOS's own «Системні параметри» stays |
| folder | папка | as macOS; the author's choice at the first gate |
| app | програма | the author's choice at the first gate |
| choose | вибрати | the author's choice at the first gate |
| Home | Головна | |
| Statistics | Статистика | |
| Dictionary | Словник | |
| Appearance | Вигляд | as macOS |
| panel | панель | dictation panel: «панель диктування»; call panel: «панель дзвінка» |
| live draft | чернетка наживо | |
| style prompt | зразок стилю | |
| term, replace rule, drop phrase | термін, правило заміни, фраза, яку прибрати | Drop: «Прибрати» |
| microphone, call audio | мікрофон, звук дзвінка | |
| Auto-detect | Автовизначення | |
| Offer, Auto, Off (call modes) | Пропонувати, Автоматично, Вимкнено | |
| Same as macOS | Як у системі (macOS) | the author's words at the first gate |
| Interface language, Dictation language, Meeting language | Мова інтерфейсу, Мова диктування, Мова зустрічей | §7 |
| Restart Shepit | Перезапустити Shepit | |

### 8.2 Style

- A button or a menu item is a verb in the infinitive, as macOS writes them: «Зберегти», «Скасувати», «Почати транскрипт».
- The user is «ви», in lower case.
- macOS's own places are named as macOS names them in Ukrainian (Доступність, Приватність і безпека, Системні параметри, Автозапуск), checked on this Mac.
- Quotes «», the apostrophe ʼ (as macOS's own dates: «пʼятниця»), the ellipsis …; arrows (→) stay.
- Short units as Ukrainian writes them: «хв», «с», «год».
- Counts as §5.3 says: the noun's form by the number («1 зустріч», «3 зустрічі», «5 зустрічей»), a sentence translated whole, a grouped number in the colon form («слів: 1 234»).
- Brand and product names stay as they are (§5.2).

### 8.3 How the author checks

- At each gate, the parts built so far in the installed Shepit, in Ukrainian and in English.
- Any string can be changed in Xcode: open `app/Resources/Localizable.xcstrings`, which Xcode shows as a table of English and Ukrainian, plurals included. A change there is a change of the file in the branch.

## 9. Structure

- **ShepitCore:**
  - `InterfaceLanguage` (new): the setting's three values, the raw read of the key from a settings file's data, the language list to set, and the locale for shown dates;
  - `Settings.interfaceLanguage` and its validation;
  - `MeetingNote`: `Participants`, the old label, one check for both, the English ⚠ lines; `MeetingQueue`: the English unrecognised line, the old one, one check for both; `Settings.myName`'s "Me";
  - the shown date formatter beside `DateFormatter.english`, which stays for data;
  - `String(localized:)` in the pages it builds (`MenuModel`, `HomeModel`, `StatusText`, `CallOffer`, `MeetingPage`, `PeoplePage`, `DictationPage`, `DictionaryPage`, `StatisticsPage`, `Period`, `SettingsValidation`…).
- **The app:** `main.swift` sets the language first; Settings → Appearance's picker and Restart Shepit (`AppearanceSection`, the restart in `AppHost`); Settings' "Dictation language" and "Meeting language"; the controls' localizable titles; `String(localized:)` in the AppKit code (`AppDelegate`'s menu, `AppHost`'s alerts and notices, `MenuController`, the panels).
- **Resources and scripts:** `app/Resources/Localizable.xcstrings` and `InfoPlist.xcstrings`; `Info.plist`'s `CFBundleDevelopmentRegion`; `build-app.sh` compiles them; `make strings`; a strings test in `make test`.
- **Docs:** the README (the choice, and that notes stay English), `examples/settings.json`, the manual checks U1–U10, `docs/architecture.md` (a part "Interface language"), `docs/future-ideas.md`.

## 10. Tests and manual checks

### 10.1 Tests

- `InterfaceLanguage`: the raw read gives `system` for a missing file, missing key, unknown value or a file that isn't JSON, and `en` and `uk` as written; the language list for each.
- Settings: the key's default, its validation, and the Appearance page owning it (the existing test that every key is on exactly one page).
- The note's words: a new note writes `[Participants]`, the English ⚠ lines, "⚠ not recognised" and "Me"; an old note's `[Співрозмовники]` is never a person, stands alone with Join lines and is left out of Import names; an old "⚠ не вдалося розпізнати" is kept as the entry's text and counts no words; the existing tests with the old words keep passing, beside new ones with the new words.
- Dates: the shown formatter in Ukrainian gives the Ukrainian names, and a month's group title starts with a capital.
- The strings test in `make test` (§5.5): the catalog in step with the code; every string with Ukrainian; the same placeholders in both; every Ukrainian plural with its four forms.
- The build: the bundle `build-app.sh` makes has `en.lproj` and `uk.lproj` with `Localizable.strings` and `InfoPlist.strings`.

### 10.2 Manual checks (U1–U10)

- U1. Settings → Appearance shows Interface language at Same as macOS with an existing `settings.json`; English and Українська are each in their own language.
- U2. Українська shows the restart line; Restart Shepit opens Shepit again in Ukrainian: the window and every Settings page, the 🎙 menu, the app menu, About (Settings first, the menus once they are translated).
- U3. Restart Shepit is greyed during a dictation, during a meeting transcript and while its speakers are detected, with the reason.
- U4. The call panel (`Shepit panel-test`, then a real call) and the dictation panel's states and notices (`Shepit overlay-test`) in Ukrainian; both commands follow `settings.json`'s choice.
- U5. Dates and counts in Ukrainian in Dictations, Meetings, People and Statistics: "11 грудня (пʼятниця)", "Грудень 2026"; 1, 3, 5 and 21 of a counted thing.
- U6. A new transcript's note has `[Participants]` and English ⚠ lines in the Ukrainian interface; a meeting with an old `[Співрозмовники]` note reads as before (not a person, alone with Join lines, left out of Import names).
- U7. Back to English: everything English after the restart, nothing left Ukrainian but the examples of §5.6.
- U8. With Same as macOS, Shepit's line in System Settings → General → Language & Region → Applications set to Ukrainian gives Ukrainian after Shepit restarts; with English chosen in Shepit, Shepit stays English.
- U9. The permission prompts: `uk.lproj/InfoPlist.strings` in the installed bundle has the three; each prompt seen in Ukrainian when macOS next shows it while macOS's language for Shepit is Ukrainian (U8's way), and in English while it is English, whatever Shepit's own choice (Shepit's permissions are changed only by the author).
- U10. Settings → Dictation says Dictation language and Settings → Meetings Meeting language; changing the interface language changes neither, and changing either leaves the interface as it was.

## 11. My calls (not confirmed one by one)

- The window shows a note's labels as the note writes them, in both interface languages: `[Participants]` and `Person 1` in a new note, `[Співрозмовники]` in an old one. They are the file's words, like a person's name. (The other way: the window shows them in the interface language while the note stays English.)
- The new ⚠ lines' and the unrecognised line's English (§6), and "Me".
- The settings errors (`settings.json: "x" must be a boolean`) are translated, with the key and the values left as they are.
- Key names that are words ("Space", "Escape") are translated; the symbols (⌥, ⌘) stay.
- Restart Shepit shows only when the picker differs from the value Shepit started with, not when the resolved language differs: Same as macOS and English both mean English on this Mac, and telling them apart would mean reading macOS's own language list around Shepit's.
- The language is set for every command, the debug ones included (§4.2).
- Without `xcstringstool` the build goes on in English (§5.1).

## 12. The state today: the inventory

Counted on `main` at `18917a0` (v0.10.0). "Ukrainian" means a string literal with Cyrillic letters outside comments.

### 12.1 Ukrainian strings, by file

Written into notes or databases and read back (6 strings in 3 files):

| File | Strings | Written to | Read back |
|---|---|---|---|
| `ShepitCore/MeetingNote.swift` | 4: the call label `Співрозмовники` (`callLabel`); "⚠ Запис перервано о HH:MM:SS" (`interruptedLine`); "⚠ Мікрофон перестав записувати о …" and "⚠ Звук дзвінка перестав записуватися о …" (`stoppedLine`) | the note: the label in headers, the ⚠ lines on lines of their own. The label is also a person key in `meetings.sqlite` (`people.key`, `lines.current`, `lines.original`) | the label is compared word for word in `Names.key` (never a person), `MeetingPage.paragraphs` (stands alone), `NameImport.align` (left out) and, through the session's `liveLabel`, `Speakers.relabel`. The ⚠ lines are read only by their "⚠" start (`MeetingNote.parse`); their words are never compared |
| `ShepitCore/MeetingQueue.swift` | 1: "⚠ не вдалося розпізнати" (`failedText`) | the note, as an entry's text | compared word for word in `MeetingNote.parse` (kept as the entry's text), `MeetingPage` (shares, paragraphs) and `MeetingStore` (counts 0 words) |
| `ShepitCore/Settings.swift` | 1: "Я", the microphone's label when `meetingMyName` is empty and the macOS account has no full name | the note's headers; `meetings.you` | through `meetings.you`, never by the word |

Only shown (4 places in 4 files):

| File | Strings | Where |
|---|---|---|
| `Shepit/Settings/EnginesSection.swift` | "Співрозмовники" in an English hint: "Without it every call voice stays “Співрозмовники”" | Settings → Engines, speaker detection |
| `Shepit/AppHost.swift` | 2: the sample dictation Preview shows ("Сьогодні я відкрив pull request…") | Settings → Dictation panel → Preview |
| `Shepit/Settings/SettingsSections.swift` | «пул реквест» in the style prompt's English hint, as the wrong spelling the prompt prevents | Settings → Dictation |
| `ShepitCore/AddWord.swift` | "джира" in Add word's English hint ("джира = Jira") | Add word |

Not interface, staying as they are (§3): the default style prompt (`Settings.swift`, 1), the built-in drop phrases (`Dictionary.swift`, 5, not shown since 0.9.0), the fillers (`MeetingNote.swift`, 6), Teams' and Meet's Ukrainian mute labels (`MeetingTitle.swift`, 4), the Russian-only letters (`MeetingLanguage.swift`), the samples of `Shepit overlay-test` (`OverlayPanel.swift`, 4).

The 🎙 menu, the app menu, the call panel, the dictation panel and its notices, every alert and every section of the window and Settings have no Ukrainian string. Shepit sends no macOS notifications: its notices are shown in the dictation panel, its alerts are `NSAlert`s.

### 12.2 English strings written into notes and read back

- `Person N`: written by `Speakers.assign` (when a transcript is ready) and `MeetingStore.newPerson` (Give this line to → New person); read by the pattern `Person \d+` in `Names.key` (not a name), `MeetingPage` (the initials "P1") and `MeetingStore.newPerson` (the next free number). It is also a person key in `meetings.sqlite`. It stays (§6).
- The front matter's keys (`date`, `time`, `title`, `app`, `tags: [transcript]`): Obsidian's, they stay.
- `{weekday}` in the meeting file name (`Sun`…`Sat`, `MeetingFileName`): a file name is data; it stays.
- "Teams call", "Meeting": shown when a meeting has no name, never written; translated.

### 12.3 What there is to translate

- About 200 distinct strings are already SwiftUI literals in 19 view files, found by `xcstringstool extract`: most in `DictationsView` (33), `MeetingsView` (32), `SettingsSections` (25), `PeopleView` (23), `DictionarySection` (20), `EnginesSection` (16), `StatisticsDictation` (15), `CallsSection` and `MeetingsSection` (13 each). They need no code change, only their Ukrainian.
- The rest are `String`s built in code: the pages ShepitCore builds as data (`StatisticsPage` 53, `HomeModel` 28, `MeetingPage` 25, `MenuModel` 23, `CallOffer` 19, `PeoplePage` 19, `DictionaryPage` 17, `DictationPage` 14, `StatusText` 14, `Period` 11, the settings errors in `SettingsValidation` 31), the strings Shepit's own controls take as `String` (`Hinted`, `ChoicePicker`…, most of `SettingsSections`' 64), and the app's AppKit code (`AppHost` 28, `MeetingsModel` 23, `AppHost+Meetings` 18, `AppDelegate`'s menu 16, the dictation and call panels).
- A rough count of every literal that reads as words is 1,152 in 89 files; less the debug commands, the logs, other apps' window names and the engines' internal errors, **about 800–1,000 strings**.
- **Dates:** month and weekday names are English on purpose (`DateFormatter.english`, `en_US_POSIX`) in `DictationPage`, `MeetingPage`, `PeoplePage`, `Period` and `StatisticsPage`.
- **Numbers** already follow the Mac's region (`.formatted()`: "1 234 567").
- **Plurals** are built by hand in English in 12 places ("1 person" or "3 people", `phrase\(s)`, `\(unit)s`).
- **Shown raw values:** `SettingsModel.Section`'s raw value is both a page's title and what is remembered; the theme, the speech languages and the call modes show titles from data.
- **Info.plist:** three permission prompts macOS shows (Microphone, System Audio Recording, Speech Recognition).

## 13. What was checked

On 2026-12-11, with a test package and a test app bundle in a scratch folder (Xcode 26.6, Swift 6.3.3):

- **SwiftPM resources don't work with our build.** With `defaultLocalization: "en"` and a `.xcstrings` declared as a resource, `swift build` (what `build-app.sh` runs) copies the raw `.xcstrings` into the target's bundle and compiles nothing: no `.lproj`, so every lookup gives English. And `Bundle.module` looks for that bundle at the app bundle's root (`Shepit.app/Shepit_ShepitCore.bundle`, where a signed app can't keep it) or at the absolute `.build` path, and stops the app with `fatalError` when neither is there. `build-app.sh` copies only the binary.
- **What works:** a catalog compiled with `xcrun xcstringstool compile` into the app's `Contents/Resources/en.lproj` and `uk.lproj`, looked up through `Bundle.main` from a library target and from the app. With Ukrainian chosen the test app printed "Почати запис | 1 людина | 3 людини | 5 людей | 21 людина", and the English with English.
- **Choosing at launch:** the language set in the argument domain before the first lookup took effect; nothing was written to the preferences.
- **It takes a restart:** `Bundle.main` settles its language at the first lookup.
- **Keys:** `swift build -Xswiftc -emit-localized-strings` wrote the exact keys (`%lld people`); `xcstringstool extract`, which reads source without the compiler, writes `%arg` for an interpolation, so its keys don't match.
- **Dates:** a formatter in `uk` gave "11 грудня (пʼятниця)", "11 груд.", "грудень 2026", "пт 12:05".
- **This Mac's languages:** English first, then Ukrainian; its region Ukraine.
