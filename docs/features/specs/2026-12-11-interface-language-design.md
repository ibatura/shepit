# Shepit in English or Ukrainian: design

- **Date:** 2026-12-11
- **Status:** first draft: the inventory (§4) and what was checked about the build (§5); round 1 (§6): the note's words answered, the rest open.
- **Place in the build order:** "Next" item 2 in `docs/future-ideas.md`, "Shepit in English or Ukrainian" under "New ideas".
- **Builds on:**
  - the window shell design, `2026-11-13-window-shell-design.md` §6: Settings, Appearance among them;
  - the meetings design, `2026-11-14-meetings-design.md` §4 and §8: the store's person keys, and the note's headers changed with it;
  - the voices design, `2026-11-17-voices-design.md`: `Person N` and names given by voice;
  - the transcript format design, `2026-12-03-transcript-format-design.md` §4: the three shapes of a header.

## 1. Intent

Shepit's interface is English with a few Ukrainian words in it: the call side is `[Співрозмовники]` in a meeting, a ⚠ line says "Запис перервано о 14:31:00", and a line that couldn't be recognised says "⚠ не вдалося розпізнати". Nothing says why those are Ukrainian and the rest isn't. The author (2026-12-11, dictated): the interface is a jumble; make it consistent, and let the user switch the interface language.

This part makes every word Shepit shows come from one language, English or Ukrainian, chosen by the user. The note's own words are a file's, not the interface's: they become English in every note, whatever the interface, and every note written before keeps reading.

## 2. Decided by the author

Before the spec (2026-12-11): two interface languages, English and Ukrainian, and the user switches between them.

Round 1 (2026-12-11, dictated), on a note's own words (Q1 in §6):

- **The interface language and a note's language are separate.** The task changes only the interface. A note's text is in the meeting's speech language (Ukrainian, English or Auto-detect), and the interface language doesn't touch it: a Ukrainian interface can write an English note and the other way round.
- **Shepit's own words in a note are always English.** A note is a file, and what is in a file isn't changed by the interface. So the call label, the ⚠ lines, the unrecognised line and `Person N` are written in English whatever the interface; only `Співрозмовники` needs a new, English name (§6, Q5). A note written before keeps its Ukrainian words and reads as it does today.
- **The interface itself is in two languages.**

Q2–Q5 are still open (§6).

## 3. Goals, non-goals, anti-goals

- **Goals:**
  - every word Shepit shows is in the interface language: the 🎙 menu, the app menu, the window and Settings, the call panel, the dictation panel and its notices, alerts, hints, dates and plurals, and the three permission prompts macOS shows for Shepit;
  - the user chooses the language (§6, Q2 and Q3);
  - a new note's own words are English in both interface languages: the call label (renamed from `Співрозмовники`), the three ⚠ lines, the unrecognised line and "Me" for "Я";
  - a note written before keeps reading as it does today: `[Співрозмовники]` stays the call side (never a person, left out of paragraphs and Import names), "⚠ не вдалося розпізнати" stays an unrecognised line, and `Співрозмовники` keys in `meetings.sqlite` keep working.
- **Non-goals:**
  - the speech languages (Dictation's and Meetings' Language, uk / en / auto), which are recognition settings and stay as they are; a note's text follows them, never the interface;
  - the default style prompt (a Ukrainian sentence the engine imitates), the built-in drop phrases, the fillers and the Ukrainian mute-button labels Shepit reads in Teams and Meet: they are speech or other apps' words, not Shepit's interface;
  - the debug commands (`call-watch`, `overlay-test`, `bench`, `voices-check`…), the logs, `settings.json`'s keys, and the README and docs, which stay English;
  - errors macOS or an engine writes (`localizedDescription`), which come in macOS's language.
- **Anti-goals:**
  - no note, database or file depends on the interface language, and none written before is changed: what is written stays as written;
  - no word of the interface language in a speech setting, and no speech language in the interface choice;
  - nothing sent over the network, no translation service.

## 4. The state today: the inventory

Counted on `main` at `18917a0` (v0.10.0). "Ukrainian" means a string literal with Cyrillic letters outside comments.

### 4.1 Ukrainian strings, by file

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

### 4.2 English strings written into notes and read back

- `Person N`: written by `Speakers.assign` (when a transcript is ready) and `MeetingStore.newPerson` (Give this line to → New person); read by the pattern `Person \d+` in `Names.key` (not a name), `MeetingPage` (the initials "P1") and `MeetingStore.newPerson` (the next free number). It is also a person key in `meetings.sqlite`.
- The front matter's keys (`date`, `time`, `title`, `app`, `tags: [transcript]`): Obsidian's, they stay.
- `{weekday}` in the meeting file name (`Sun`…`Sat`, `MeetingFileName`): a file name is data; it stays.
- "Teams call", "Meeting": shown when a meeting has no name, never written.

### 4.3 What there is to translate

- About 200 distinct strings are already SwiftUI literals (`Text("…")`, `Button("…")`, `Toggle`, `.help`, `Section`…) in 19 view files, found by `xcstringstool extract`: most in `DictationsView` (33), `MeetingsView` (32), `SettingsSections` (25), `PeopleView` (23), `DictionarySection` (20), `EnginesSection` (16), `StatisticsDictation` (15), `CallsSection` and `MeetingsSection` (13 each). They need no code change, only their Ukrainian.
- The rest are `String`s built in code: the pages ShepitCore builds as data (`StatisticsPage` 53, `HomeModel` 28, `MeetingPage` 25, `MenuModel` 23, `CallOffer` 19, `PeoplePage` 19, `DictionaryPage` 17, `DictationPage` 14, `StatusText` 14, `Period` 11, the settings errors in `SettingsValidation` 31) and the app's AppKit code (`AppHost` 28, `MeetingsModel` 23, `AppHost+Meetings` 18, `AppDelegate`'s menu 16, the dictation and call panels). Each needs `String(localized:)`.
- A rough count of every literal that reads as words is 1,152 in 89 files; less the debug commands, the logs, other apps' window names and the engines' internal errors, **about 800–1,000 strings**.
- **Dates:** month and weekday names are English on purpose today (`DateFormatter.english`, `en_US_POSIX`) in `DictationPage`, `MeetingPage`, `PeoplePage`, `Period` and `StatisticsPage`. In Ukrainian they need the Ukrainian forms: "11 грудня (пʼятниця)", "11 груд.", "грудень 2026" (checked on this Mac).
- **Numbers** already follow the Mac's region (`.formatted()`: "1 234 567").
- **Plurals** are built by hand in English ("1 person", "3 people", "phrase\(s)", "\(unit)s"). Ukrainian has three forms (1 людина, 3 людини, 5 людей).
- **Choices shown from data:** the theme, the speech languages ("Ukrainian", "English", "Auto-detect"), the call modes, `CallApp.title` (brand names, they stay), the engines' and models' names (they stay).
- **Info.plist:** three permission prompts macOS shows (Microphone, System Audio Recording, Speech Recognition).

## 5. How the strings are kept: what was checked

Checked on 2026-12-11 with a test package and a test app bundle in a scratch folder (Xcode 26.6, Swift 6.3.3):

- **SwiftPM resources don't work with our build.** With `defaultLocalization: "en"` and a `.xcstrings` declared as a resource, `swift build` (what `scripts/build-app.sh` runs) copies the raw `.xcstrings` into `Proto_Core.bundle` and compiles nothing: no `.lproj`, so every lookup gives English. And `Bundle.module` looks for that bundle at the app bundle's root (`Shepit.app/Shepit_ShepitCore.bundle`, where a signed app can't keep it) or at the absolute `.build` path, and stops the app with `fatalError` when neither is there. `build-app.sh` copies only the binary today.
- **What works:** one catalog, `app/Resources/Localizable.xcstrings`, outside the SwiftPM targets. `build-app.sh` compiles it with `xcrun xcstringstool compile` into `Shepit.app/Contents/Resources/en.lproj` and `uk.lproj` (`.strings` and `.stringsdict`). Code in every target uses `Bundle.main` (the default of `String(localized:)` and of SwiftUI's `Text("…")`), which in the app is `Shepit.app`. The test app printed "Почати запис | 1 людина | 3 людини | 5 людей | 21 людина" with Ukrainian chosen, and the English with English.
- **Choosing the language at launch:** set in the process's argument domain (`UserDefaults.setVolatileDomain(["AppleLanguages": […]], forName: UserDefaults.argumentDomain)`) before the first string is looked up. Nothing is written to Shepit's preferences.
- **It takes a restart.** `Bundle.main` settles its language at the first lookup and keeps it. A change at once would mean handing a bundle and a locale to every string and view, and drawing the menu, both panels and the window again (§6, Q3).
- **macOS's per-app language comes free.** Once the app has `en.lproj` and `uk.lproj`, System Settings → General → Language & Region → Applications lists Shepit, writes the choice into Shepit's preferences and asks to restart it.
- **Keys stay in step with the code.** `swift build -Xswiftc -emit-localized-strings` writes every key the code uses, with its exact form (`%lld people`), and `xcrun xcstringstool sync` adds the new ones to the catalog and marks the gone ones stale, as Xcode does. (`xcstringstool extract` reads source without the compiler and writes `%arg` for an interpolation, so its keys don't match.)
- **Tests stay English.** In `swift test`, `Bundle.main` isn't Shepit.app, so a lookup gives the key, the English. The tests that compare English text keep passing; Ukrainian is checked against the catalog itself (§6, Q4).
- **The author can edit the catalog in Xcode**, which opens a `.xcstrings` as a table of English and Ukrainian, plurals included.

## 6. Round 1: asked on 2026-12-11

Q1. **A note's own words** (the call label, the ⚠ lines, "⚠ не вдалося розпізнати", `Person N`, "Я"): answered by the author on 2026-12-11 in their own words, not one of the options offered (the interface language at Start, recommended; always English; as today; the meeting's speech language). **Always English, whatever the interface**: a note is a file, and the interface language doesn't reach it (§2).

Still open:

Q2. **Where the choice lives, and its default:**
  - a. **Shepit's own setting**, `interfaceLanguage` in `settings.json`, in Settings → Appearance: Same as macOS (the default), English, Українська (recommended). Same as macOS also lets macOS's per-app language decide. This Mac's language list starts with English, so nothing changes until the author chooses;
  - b. the same, with English as the default (as "New ideas" said);
  - c. only macOS's per-app language, with no setting in Shepit.

Q3. **When the change shows:**
  - a. **after a restart, with Restart Shepit next to the choice**, greyed while a dictation or a transcript runs (recommended);
  - b. after a restart, with no button: the user quits and opens Shepit;
  - c. at once, without a restart: every string and view takes the language from Shepit's state, much more code and more to break.

Q4. **The Ukrainian strings:**
  - a. **Claude translates them all, after the author approves a glossary** of about 30 words first (transcript, call, meeting, note, person, voice, engine, model, hotkey, dictation…); the author checks each part in the installed app at the gates and can change any string in Xcode's catalog editor; `make test` fails while a string has no Ukrainian (recommended);
  - b. Claude translates them all; the author checks them only in the app;
  - c. the author writes them.

Q5. **The call label's English name** in new notes, in place of `Співрозмовники` (the call side before speakers are told apart, or when speaker detection found nobody):
  - a. **`Others`** (recommended): short, reads naturally in a transcript (`[Others] 10:00:03`), and is clearly not a person;
  - b. `Call`;
  - c. `Participants`;
  - d. `Remote`.

## 7. My calls (not confirmed one by one)

- The speech pickers are named "Dictation language" and "Meeting language" everywhere (Settings says "Language" in both today; the 🎙 menu already says so), and the new one "Interface language", so the two kinds of language never share a name.
- The interface choice shows each language in its own words ("English", "Українська"), so a user who picked the wrong one finds the way back.
- The settings errors (`settings.json: "x" must be a boolean`) are translated, with the key and the values left as they are.
- The example words in two English hints («пул реквест», "джира") stay Ukrainian in both languages: they are examples of Ukrainian speech. Preview's sample dictation stays Ukrainian too.
- Key names that are words ("Space", "Escape") are translated; the symbols (⌥, ⌘) stay.
- A new note's ⚠ lines read "⚠ Recording interrupted at 14:31:00", "⚠ The microphone stopped recording at 14:31:00" and "⚠ Call audio stopped recording at 14:31:00"; an unrecognised line is "⚠ not recognised"; the microphone's last-resort label is "Me". Shepit reads the old Ukrainian forms too, wherever it reads these today.
- The window shows a note's labels as the note writes them, in both interface languages: `[Others]` and `Person 1` in a new note, `[Співрозмовники]` in an old one. They are the file's words, like a person's name. (The other way, the window would show `Person 1` and the call label in the interface language while the note keeps English.)
