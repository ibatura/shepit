# How Shepit fits together

The code, part by part, and the numbers settled along the way. Read the part you are changing. Each part's spec and plan are in `docs/features/`; what it left open is in `docs/future-ideas.md` under "Left open"; its checks are in `docs/auto-test-checklist.md` (Claude's) and `docs/manual-test-checklist.md` (the author's).

## Packages

A SwiftPM package in `app/`:

- `ShepitCore`: pure logic with tests (settings, dictionary, meeting session and notes, meeting names, language choice, the stores, every section's page as data).
- `ShepitEngines`: whisper.cpp, WhisperKit, Parakeet, Apple Speech.
- `Shepit`: the app (menu, hotkeys, overlay, audio, call tap, the window, Accessibility scan of meeting apps in `MeetingApps.swift`).

`scripts/`: build, sign, install, uninstall, model downloads (pinned SHA-256 in `scripts/models/`). A plain `swift build --package-path app` on a fresh clone needs `scripts/build-whisper-lib.sh` first.

## Data

- `settings.json` in `~/.config/dictation/`; every output has a path setting with a local default under `~/.local/share/dictation/`.
- The SQLite databases share one setting, `databasesFolder`, read at launch: `stats.sqlite` (version 2), `meetings.sqlite` (version 4), `dictations.sqlite`. `SQLiteFile` creates a missing file only on a write and runs numbered upgrades in one transaction. A transaction takes the write lock first (`BEGIN IMMEDIATE`), so it waits for another connection's write instead of failing. Opening a connection takes that lock only when the file needs an upgrade or has no version row yet.
- `MeetingStore.transaction` keeps the steps that put the changed notes back, and runs them when the body throws or the `COMMIT` fails; an inner transaction puts back only its own.
- Every query reads part of a table through an index, or reads it all on purpose and says so (query plans design, 2026-11-24). A new or changed query gets `EXPLAIN QUERY PLAN` in its task's review.
- `dictionary.json`, `meeting-names.json` (remembered names of repeating meetings), the meeting notes in their folder.
- `CallApp.rawValue` is what files keep; `CallApp.title` is the name on screen ("Google Meet").
- **Owner-only** (`OwnerOnly`, meeting page design §7): `AppHost.start` makes the data folder 0700 and tightens a looser one; `SQLiteFile` sets each database 0600 right after `sqlite3_open` (its `-journal` takes the same); `meeting-names.json`, the failed audio (a kept call's too), `active-meeting` and the notes `NoteWriter` makes are set 0600 after each write (a note is made 0600 from its first byte, `OwnerOnly.create`), and the folders made for them 0700. A folder the author picked and a file made before keep theirs; an atomic rewrite keeps a file's permissions.
- **Logs** (`NSLog`) give an error's kind and code only, `loggable(_:)`: its message could name a note, and so a meeting.
- **A read off the main thread** opens a connection of its own with `MeetingStore.read(in:_:)` (a meeting's page, People's list), as the prints and May also be in do.

## Debug commands

- `Shepit call-watch`: which process takes and releases the microphone (its bundle ID), and what Shepit takes it for. No call's name. Set `DICTATION_HOME`: like every command it reads `settings.json` for the interface language.
- `Shepit panel-test`: the call panel.
- `Shepit overlay-test [light|dark] [card|minimal]`: the dictation panel in every state, printing each step's frame; runs beside the installed Shepit.
- `Shepit menubar-test`: each menu bar icon for 2 s, in a status item of its own.
- `Shepit voices-check`: how voice recognition does on the stored samples, in counts only.
- `Shepit tap-test <seconds> <out.wav>` and `Shepit capture-test <seconds> <out-dir>`: the call's sound alone, and both of a meeting's streams, as WAVs with a log. Through `open -n -g -a build/Shepit.app --args …`, so that macOS asks in Shepit's name.

## Parts

| Part | Merged | Release | Spec and plan (`docs/features/`) |
|---|---|---|---|
| Dictation, settings, statistics, meeting transcripts (phases 1–3) | 2026-10 | | `specs/2026-10-04-dictation-tool-design.md`, `specs/2026-10-17-meeting-transcription-design.md`, `specs/2026-10-18-native-app/` |
| Visual style | 2026-11-11 | | `specs/2026-11-11-visual-style/` |
| Call offer | 2026-11-13 | | `2026-11-12-call-offer` |
| Window shell | 2026-11-14 | | `2026-11-13-window-shell` |
| Meetings | 2026-11-16 | | `2026-11-14-meetings` |
| Dictations and Dictionary | 2026-11-17 | | `2026-11-16-dictations-dictionary` |
| Statistics | 2026-11-17 | | `2026-11-17-statistics` |
| Voices and People | 2026-11-20 | | `2026-11-17-voices` |
| Import names, version and About | 2026-11-21 | v0.2.0 | `2026-11-20-import-names` |
| Back and forward | 2026-11-22 | v0.3.0 | `2026-11-22-back-forward` |
| Settings review | 2026-11-24 | v0.4.0 | `2026-11-23-settings-review` |
| Query plans | 2026-11-25 | v0.4.1 | `2026-11-24-query-plans` |
| App icon | 2026-11-30 | v0.4.2 | `specs/2026-11-25-icon-and-name-design.md`, `plans/2026-11-26-icon.md` |
| Dictation panel's look | 2026-12-02 | v0.5.0 | `2026-12-01-dictation-look` |
| Dictations section's look | 2026-12-03 | v0.6.0 | `2026-12-03-dictations-look` |
| Import names from Google Meet | 2026-12-03 | v0.7.0 | `2026-12-03-meet-import-names` |
| Dictionary look | 2026-12-07 | v0.9.0 | `2026-12-04-dictionary-look` |
| Meeting page and private data | 2026-12-10 | v0.10.0 | `2026-12-09-meeting-page` |
| Interface language | 2026-12-14 | v0.11.0 | `2026-12-11-interface-language` |
| Slack calls | 2026-12-18 | v0.13.0 | `2026-12-11-slack-calls` |
| Known bugs, fixed together | | v0.14.0 | `2026-12-18-known-bugs` |
| First-run wizard | 2026-12-27 | v0.15.0 | `2026-12-26-first-run-wizard` |
| Meet in other browsers | | the next version | `specs/2026-12-27-meet-browsers-design.md`, `plans/2026-12-31-meet-browsers.md` |

### Meeting transcripts and names

- A meeting's name: the Teams window title, the Meet tab title or page bar, the first part of Slack's huddle window title (the channel, or the person in a DM), or the name remembered for a repeat (`meeting-names.json`). Zoom shows no topic. Mute state is read from all four apps; in Slack's windows only a button counts as the mute control, since two of its checkboxes also read "Mute…".
- **The call's sound** is a Core Audio process tap (`CallTap`), which runs from Start, on silence too. It must never wait for the first sound (`kAudioAggregateDeviceTapAutoStartKey`): another app opening a Bluetooth headset's microphone meanwhile froze the Mac's audio (2026-12-22). To check it: `tap-test` with nothing playing, then `capture-test` in a second process, with the headset as the default microphone.
- `MeetingSession.receive` keeps each block to sound before the voice detector, the WAVs and the recognizer: NaN and infinities become silence, and the rest is held within full scale. A single such sample breaks FluidAudio's Silero VAD for good (every later frame reads as speech). The first such block of each stream is logged, with its time and no content.
- `Inventions` leaves out entries nobody said: «Увага на екран» on its own, and a run of two or more of the prompt's terms. A lone «Дякую» stays: nothing measured tells an invented one from a spoken one (known bugs spec §12).
- **The microphone** is asked for by a dictation, a meeting's start and the setup (`Permissions.askMicrophone`, `requestMicrophone`). A panel's start waits for macOS's prompt (`waitsForMicrophone`) and then goes on through `.startCurrent`.
- **People told apart:** `SpeakerDetection.run`, at Stop and by Detect again, tries the call's whole audio, then the lines alone put together, placed only by overlap: the detector leaves out a voice with under 2 s of speech in a 10-s window.
- **Nobody told apart:** the note's last line says why (`MeetingNote.Undetected`), and the page draws its red box from that line, so the database keeps nothing. At Stop the session itself moves the call's audio to where `MeetingServices.keptCalls` says, as a `KeptCall` (`failed/meeting-<its start>.wav`, and a `.json` with the lines' places and no text), before its folder goes.
  - A `KeptCall` goes by the meeting's start, to the millisecond: the session knows it before the meeting is listed, and no other meeting has it.
  - `MeetingStore.placeSpeakers` gives people only to lines still under the call's label, in seconds that have as many lines as at Stop.
  - It is deleted when people are found, when every line was given by hand, with Delete audio, with its meeting, with Clear history…, and by `FailedAudio.cleanup` at launch, every hour and when `failedAudioHours` changes; a call is kept for 24 hours at most (`FailedAudio.until`). Only a change deletes it (`MeetingsModel.edit`), never a read. The folder is left out of backups.
- `AppHost.meetingControl` is the one answer to whether a transcript can start, and `canStartMeeting` says why not: the hotkey, the menu, Home and the call panel all ask it. It is busy until the last transcript is listed and its people are named (`meetingListing`): started in between, a new one would lose its place in `CallOffer`.

### Call offer

- `CallWatch` polls which app holds the microphone; `CallOffer` (ShepitCore) decides; `CallPanel` shows the panel; `AppHost+Calls.swift` wires them.
- A call confirmed while a transcript records is that transcript's call (`ours`), whoever started it and when; only a confirmed call's end begins the stop countdown, and Keep recording answers that one end. An app set to Off is followed only while a transcript records.
- **One list:** `CallOffer.calls` has every call app that holds the microphone, each on its own way to being a call: 3 s of it unbroken, then for a checked holder its looks, one at a time (`follow`). The newest confirmed one is `call`, which the panel and Home's Start are for; the others confirmed are answered, and the last of them comes back when it ends. While a transcript records during its call, or a start is on its way, nothing takes its place (`waiting`). `CallOfferTwoCallsTests` has a random run that checks what always holds.
- A start that can't happen comes back as `.startRefused`: the host says why, and the offer returns.
- A call's end is the app releasing the microphone for 3 s. Teams, Zoom, Slack and Meet (in Chrome, Canary, Safari, Firefox and Opera) keep it while muted (checked on calls, 2026-11-13, 2026-11-23, 2026-12-11 and 2026-12-31).
- One end comes sooner: Teams' screen before joining, closed (`.leftBeforeJoining`), as Teams can hold the microphone long after Cancel (41 s, 2026-12-24). `MuteFollow` tells it: its mute control's window was "Meeting join", is gone, and no other Teams window can be a call's (`MeetingTitle.leftBeforeJoining`). Teams then counts as a checked holder until a call of it is seen.
- `CallSource`: an app's microphone is its call (Teams, Zoom); a checked holder's counts only once its call is seen (`.checked`): a browser with a Meet tab, or Slack's helper (`com.tinyspeck.slackmacgap…`) with a huddle window. Slack's helper also holds the microphone for a voice clip and while its Audio & video settings are open, which show no huddle. After 3 s `CallOffer` asks `.lookFor(app)`; one that sees no call is followed by three more 3 s apart, as the call may still be joining, then by one after 10, 20 and 40 s and every minute while the holder keeps the microphone (Teams, after a call left before joining: every 10 s); one whose call isn't seen holds up no other. Slack's windows are read only in the app whose bundle ID is Slack's. A look's answer names its app and browser; an answer nobody waits for changes nothing.
- **Meet's browsers** (Meet in other browsers design):
  - `Browser` (ShepitCore) is one browser: its bundle ID, its name, and whether its windows' titles end with that name. `Browser.supported` is the list; `Settings.browsersOn` is that list without those that are off, and with those the user added (`callBrowsers`).
  - Whose microphone it is, `CallWatch` tells by the program's path: the outermost `.app` in it. Canary's helper has Chrome's bundle ID, so the ID alone doesn't say. Safari's holder is macOS's own `com.apple.WebKit.GPU`, in no app: it counts as Safari's while Safari runs.
  - So any app that holds the microphone may be a browser to `CallSource`, and `CallOffer.follows` asks the settings (`Settings.canBeCall`) whether it is one that is on. Only that browser is looked at for its call, and two browsers are two calls. One switched off while a transcript of its call runs is followed to its end by the microphone alone.
  - A browser that is off is never read: `MeetingApps` takes its browsers from `MeetingApps.browsersOn`, empty until `AppHost.reloadConfig` has read the settings, and a `MuteButton` found there before reads as gone.
  - `MeetingApps.tabs` finds a window's tabs (tab buttons, or a tab group's children) and its pages, which it doesn't go into. What is asked of Meet's page (the name, the mute button) starts from the pages. Both have a second of their own beside the scan's limit, so that hundreds of tabs don't leave the button unfound; a look for the button alone reads no tabs of a window that shows another page.
- A confirmed call with no name that is taken again after a release asks for its name again (Slack lets the microphone go for a moment on joining).
- **The mute control:** `MuteFollow` (ShepitCore) decides, a step twice a second: when to look for one, when it is gone, and what to tell (`MuteEvent`). `MuteWatch` runs it on its own queue with `MuteButton`, which reads the control through Accessibility; `MuteFollowTests` gives it controls of its own.
  - **Meet's tab behind another one:** its button is gone from the page, but the call isn't. `MuteFollow` keeps the last state while the button's window shows another page, until the tab is back, no tab of that window is Meet's, or `CallOffer` says that the call ended (`callEnded`). In doubt it says "not muted": words too many are better than words lost.
  - **Meet's small window** (Chrome shows one when its tab goes behind) has a button of its own, which is followed while it is there.
  - The watch looks in the browser of the call as it is now (`MuteWatch.look(in:)`): a call joined again in another browser goes on in the same transcript.
- A look for a call whose app is known (the check, the name lookup, a panel transcript's mute watch) walks only that app's windows (`MeetingApps.scan(only:)`); Start by hand walks only the app of the call Shepit follows, and every app when there is none.
- A call that starts while the last transcript is finishing gets its offer once it has (`CallOffer`'s held phase).
- Each app's choice (Auto, Offer, Off) and the rules by name: see Settings review.
- The panel's countdowns (the offer's hide, Auto's start, the stop, Transcript ready) run on `CallOffer.panelTime`, which stands while the pointer is on the panel, 10 s at most each time it comes. `PointerHold` says when: also within 20 points of the card on the way to it, and no longer once the pointer has left the card. `CallPanel.onPointer` sends a `.tick` as it comes and leaves, so the countdown goes on at once. A Start pressed in an offer's last second was lost to the tick that hid it (2026-12-16).
- A press of the panel's buttons leaves a line in the system log (`Shepit call panel: main pressed on Start transcript`), with the button's name and no call's name.

### Meeting languages

- One switch, `Settings.languageForEachMeeting`; off, every meeting gets `meetingLanguage` as before, and the apps' and rules' languages stay in the file unused (meeting languages spec §4).
- `Settings.callLanguage(app:name:)` (`CallRules.swift`): the language of the first rule that matches the name, else the app's (`callLanguages`), else `meetingLanguage`. The same first rule decides Auto · Offer · Off.
- A call's pick is `CallOffer`'s: the panel's menu and This meeting's language send `.languageChosen`, and `Call.picked` keeps it; Not this call and Don't record drop it. `CallOffer.language(app:name:_:)` is the one place a meeting's language is worked out: the pick when the call is of that app, else `callLanguage`. The panel's menu, Home, the panel's starts (`Effect.start`) and a start by hand (the name dialog's Language row) all take it.
- `MeetingSession.language` is read in `pump()` for each phrase it sends, so a change reaches the phrases waiting in the queue; `MeetingServices.transcribe` takes the samples, the stream's leaning and the language.
- The session keeps each language its phrases used with the clock time of its first phrase (never before the last change's). At Stop, if that differs from the language it started with, `MeetingNote.settingLanguage` sets the note's `language` line (`English → Ukrainian (22:37)`); `frontMatter` wrote the first at Start. The line names its languages in English whatever the interface (`MeetingNote.languageNames`), and the meeting's strip reads them back to codes.
- `meetings.sqlite` keeps the line in `meetings.language` (version 4), read from the note like the app. `MeetingPage.languageStrip` makes the page's strip from it (a line without times gets equal stretches), and `LanguageStrip.widths` gives each stretch 8 pt at least, since the note keeps only the minute.

### Window shell

- `AppHost.snapshot()` builds an `AppSnapshot` (ShepitCore) from live state plus cached `Lookups` (devices, downloads, history, permissions; gathered when the menu or window opens and by the 2-s poll).
- `MenuModel` builds the menu and the menu bar's `MenuIcon`, which `MenuIcon.image` draws (`MenuIcon+Image.swift`; a template when plain, so macOS tints it) and `MenuController` shows, and `HomeModel` builds Home from it; `MainWindow` pulls Home through a closure. Actions are `AppAction`.
- `MainWindow` gathers the `Lookups` again when the window becomes key, so a window that comes back is current; closing it clears Dictations' search.
- The window is never narrower than its content (`sizingOptions = [.minSize]`, so the smallest size changes with the section and the language); `MainView` sets a floor for the sections that need less. A `contentMinSize` set by hand is reset to 0 by the hosting controller.
- Window code: `app/Sources/Shepit/Window/` and `AppHost+Window.swift`.
- An alert that isn't a sheet on the window opens through `Dialogs.swift`: `ask()` from a task, `runInFront()` from an event. Never `runModal()` in a task: it holds the main actor, so dictation, transcripts and panels stop until the dialog is answered. Timers are `TimerBox`, which goes on under a dialog; a plain `Timer` stops. Both keep the dialog above other apps, as macOS can refuse to bring Shepit to the front.

### Meetings

- `FrontMatter` is the one reader of a note's front matter, for `MeetingNote.parse` and for its changes (`setting`): a BOM, values on several lines and YAML's escapes are read, and a change replaces all the lines of a value.
- `NoteWriter.remove` deletes an empty note with the folders made for it, when they are empty. Locate note… compares files, not paths (`MeetingsModel.use`).
- `meetings.sqlite` lists every transcript: meetings, their people and who said each line, no transcript text.
- `MeetingNote` reads notes and pairs headers with stored lines by `Place` (timestamp and order in that second).
  - A header is `[label] 2026-10-26 14:05:12` (the clock), `… 14:05:12 · 00:00:12` (both) or `[label] 00:00:12` (from the start), as `meetingLineTime` asks at Start (`MeetingNote.LineTime`, `entry`). `Speakers.header` reads all three. The key that pairs a header with its stored line (`Entry.timestamp`, `lines.timestamp`) is the clock where there is one, otherwise the time from the start; `Entry.shown` is what the window shows. `MeetingNote.date(key:start:)` and `MeetingStore.Line.span(start:)` turn a key into a time, adding a time from the start to `meetings.start`.
  - The session writes each entry and reads it back with `parse`, so the keys it stores are the note's own.
- `MeetingStore` (ShepitCore) changes the store and the note's headers together (`change`, `rename`, `remove`, `add(note:)`, `delete`). It is in four files: the meetings list and notes (`MeetingStore.swift`), persons and People's reads (`+People`), voices (`+Voices`), Detect again (`+Speakers`).
- `MeetingPage` turns them into list rows, people and transcript rows. The list's groups are Today, Yesterday, This week, Last week, then months; each group's `kind` tells the view how to draw its title.
  - `Page.paragraphs` groups the rows for Join lines: one stored person, a pause of at most 3 s, at most 60 s a paragraph. ⚠, unpaired, empty, unrecognised, multi-line and `[Participants]` entries stand alone (and `[Співрозмовники]`, the call label before 0.11). It is only how the window draws them; `copied` gives Copy's text with them, and without them when given no lines. A paragraph's lines aren't given one by one: the view shows a hint to untick Join lines (remembered in the window's `UserDefaults`, `meetingJoinLines`).
- A person's share counts every stored line once: by its entry's words when the two pair, else by the words the store kept (an entry whose time was edited in Obsidian); an entry with no stored line counts for nobody.
- In the app, `MeetingsModel` is the section's state and `MeetingsView` draws it. The running transcript is `AppSnapshot.meeting` (`LiveMeeting`); `AppHost.addToMeetings` lists a finished one.
- **Reads off the main thread** (meeting page design §9): `load()` reads the note with the meeting's people, lines and known names on a connection of its own. `edit`, `rename` and `add(notes:)` first read their notes with `warm` (`Window/Warm.swift`), since a note iCloud Drive offloaded is downloaded when read; the change itself reads and writes the note on the main thread, in its transaction. Copy reads its note off the main thread.
- **Keeping the place** (meeting page design §4): `MeetingsModel.edits` counts the changes started, `reads` the pages read, and `changed` says whether the last change ran; `edit` returns what its change returned, nil when it didn't run, and always ends in a read. `TranscriptLayout` (in `MeetingsView.swift`, not observed) keeps each drawn run's frame and the `MeetingPage.Anchor`: Give and Delete line `hold` theirs (Delete line's next line, `anchor(deleting:…)`); on `edits`, `changeStarted` takes it, or the top line while the transcript fills the top (`topAnchor`); on `reads`, `pageRead` gives the zero-height mark at the top of the run that holds it (`kept(…)`) and the anchor point `top / viewport`, so the run's new height (a joined paragraph's) doesn't matter. A change that didn't run (`MeetingsModel.changed` false) doesn't scroll; every change, also one that can't start, ends in a read. A line that joins a paragraph whose first line was off the screen keeps the next run drawn where it was.

### Dictations and Dictionary

- Every dictation goes to `dictations.sqlite` with its app; `history.log` is no longer written or read, and Clear history… deletes it.
- `DictationStore` (ShepitCore) keeps the entries and reports every change (an entry added or deleted, or a reset after a prune or Clear history…) to `AppHost.refreshHistory`, which refreshes Home and Recent and passes it to `MainWindow.dictationsChanged`: the Dictations section on screen takes it without a read; otherwise it is marked stale and reads again when it is shown. `DictationPage` builds the section's lines (each day's title and counts, then its rows, first and last marked for the rounded group), periods and texts.
- Search: `DictationSearch` (ShepitCore) finds the typed text on UTF-16, with ’ ʼ and ' as one, and `DictationSearch.Results` holds what a search found with its current find, kept in step as dictations come and go; `DictationStore.search` reads the period off the main thread on a connection of its own. `DictationsModel` cancels a search when another starts and throws away its read, and passes a new or deleted dictation to the results without a read.
- `DictionaryStore.change` edits `dictionary.json` as the file is now, with the edits on `DictionaryFile`.
- `DictionaryPage` (ShepitCore) is the Dictionary section as data. Its `parts` are the headings by `meetingDictionary`: "Dictation and meetings" over Terms and Replace and "Dictation only" over Drop, or one "Dictation only" tagged "Off for meetings". Each `Group` has its title, count, engines, line and hint; `rules` are sorted by what is heard. The built-in drop phrases still work but aren't shown.
- `RuleEdit` is the open replace rule row: one at a time, its two fields and its own error. `save` writes the row as a rule on the dictionary as its file is now, and closes it or keeps why it was refused; `follow` closes the row when the file changes or removes its rule.
- `MeetingDictionary` (`Dictionary.swift`) is what a meeting takes from dictation, made at Start in `AppHost.meetingServices`. While `meetingDictionary` is on: dictation's request as `AppHost.request` makes it (the style prompt and the terms; English parts get the terms only) and the replace rules; off, `apply` takes the prompt out for every part. Never the user's drop phrases, which could cut another person's real words; `finish` still runs `DictionaryRules.process` on every segment, so the built-in ones are cut either way.
- In the app, `DictationsModel` / `DictationsView` and `DictionarySection` in `Window/`. `DictionarySection` draws `DictionaryPage`; the arrow after the first heading opens Settings → Meetings, where `MeetingsSection` has the switch.

### Statistics

- `Stats` (ShepitCore) computes the numbers from `Stats.Rows`; `StatisticsPage` turns them into each view's tiles, bars, lines and texts. `stats.sqlite` keeps each meeting's call app.
- `StatsPeriod` is a `Period` preset or a custom range of days, shared with Dictations and People.
- In the app, `StatisticsModel` reads the rows and builds the pages (on appear, on a change of period, after every `AppHost.recordStats` write and past midnight); `StatisticsView` and its three views only draw them.

### Voices and People

- With Remember voices on (People; off by default) every transcript line keeps a voice sample in `meetings.sqlite`: 256 numbers from speaker detection, no audio. The author's first 10 minutes of speech on the microphone give their own.
- A person's print is the mean of the samples of the lines they have now, so naming, merging, giving a line and reset change it with nothing else to update.
- When a transcript is ready, an unnamed Person N is named by a print (threshold 0.7, margin 0.1, at least 3 samples) and marked "recognised by voice".
- **Recognise voices again** (meeting page design §6), in `MeetingMenu`: `MeetingsModel.recogniseAgain` reads the prints off the main thread, then `MeetingStore.recognise` names and returns a `Recognition`: who, in the meeting's order, or why nobody (`everyoneNamed`, `noVoices`, `tooFewSamples`, `noSureMatch`). It leaves out the meeting's `declined` pairs (May also be in's unchecked ones) and persons another key of the meeting already has, except You; the ready transcript runs the same, with its count. `MeetingPage.recognised` is the alert's text, shown once the page is read again.
- Samples go with their meeting, with Delete voice and Delete all voices, and after 30 days for a person with no name; `secure_delete` is on.
- The temporary view `line_voices`, made on every open, is each sample with its line's person now; every voice read goes through it.
- `Voices` (ShepitCore) makes prints, recognises and suggests; `PeoplePage` builds the section's list, a person, their talk and meetings.
- Prints are read off the main thread with a connection of their own (`MeetingStore.prints(in:)`): at Stop, and by `PeopleModel`, which keeps them until the store's `version` changes.
- So are the two other reads of every sample:
  - May also be in (`suggestions(in:for:prints:)`), one read at a time, with the prints in the same step when `PeopleModel`'s are older than the store. A read that ends after the choice, the store or Remember voices changed reads again.
  - Forgetting old unnamed voices (`forgetUnnamedVoices(in:before:)`), at launch and after each meeting is listed. It deletes only samples that belong to nobody named, so the prints don't change.
- In the app, `PeopleModel` / `PeopleView`; `EditableTitle` (Controls) is a person's and a meeting's name, saved with Save or Enter. `PeopleModel.reload()` reads the list (`meetings()`, `summaries`) on a connection of its own and returns its task; a newer read cancels the one before, and `apply` waits for its own. The chosen person's talk and `listed(person:)` stay on the main thread.
- **Settled:** the microphone's 10 minutes and recognition (mean, 0.7, margin 0.1; your voice only from the microphone) with `Shepit voices-check`. On 2026-11-20 it gave 11 recognised, 0 wrong, 2 missed at 0.7, so 0.7 stays until more people are in several meetings. A Teams `.vtt` of one call agreed with Shepit's speakers on 79–98% of each one's time. These numbers stay fixed, not settings (settings review, 2026-11-23).

### Import names

- Import names… in a finished meeting reads a Teams or Zoom `.vtt`, or a Meet Caption Saver `.txt`, the author picks, finds where it sits in the meeting by trying every whole-second shift (it must clearly beat every shift a minute away; with no such shift to compare, the meeting is too short to tell, `TooShort`), and shows a sheet. A note whose lines lie outside the meeting is of another time zone, and its times are moved by it first (`NameImport.inside`). Apply names makes one `MeetingStore.change`. Nothing of the file is kept.
- `SpeakerTranscript` (ShepitCore) reads cues (start, end, speaker) and drops the text. A file that starts with `WEBVTT` is read as a `.vtt`, any other as Meet's `[HH:MM:SS] Name: text` lines: a cue starts at its time less the first cue's (a day added past midnight) and lasts half a second a word. `cues(contentsOf:)` reads at most 10 MB of the file, and refuses a larger one or one that isn't UTF-8.
- `NameImport.align` refuses a file longer than 6 hours before it makes its per-second arrays, lines the cues up with `MeetingStore.lines` (timed by `timed`: seconds, or half a second per word) and matches people; `NameImport.sheet` builds the `Sheet`, which is also what the author edits (`clashes`, `canApply`, `changes`). A person named otherwise than the file gets `Row.fileSays` and an unticked row; a speaker matched by several people is held by whoever shares most with it, and the others are offered as merges into them, unticked when they have a name. A ticked merge takes the merged person's name out of `clashes`.
- In the app, `MeetingsModel.importNames` / `applyNames`, `ImportNamesSheet` in `Window/`; `NameField` reports each edit with `changed`.
- **Settled:** the numbers in the spec's §11, on the author's meetings; for Meet, the Meet spec's §5 on the author's sample (2026-12-03).

### Version and About

- `app/Resources/Info.plist` holds the version; `scripts/build-app.sh` writes the commit as `CFBundleVersion`; About Shepit is in the menu bar menu and the app menu.
- The app icon is `app/Resources/AppIcon.icon`, an Icon Composer file kept as text, which `scripts/make-icon.py` writes. `scripts/build-icon.sh`, which `build-app.sh` calls, compiles it with `actool` into the bundle's `Assets.car` and `AppIcon.icns`; without Xcode 26's `actool`, or when it fails, the build goes on without the icon and says why.
- `.github/workflows/release.yml` makes the tag and the release when a merge into `main` raises the version.

### Back and forward

- `BackForward` (ShepitCore) is the history: visit, back, forward, peek, replace; 50 steps, in memory while Shepit runs.
- `WindowPlace` and `WindowNavigation` (`Window/WindowNavigation.swift`) build the place from the section and the Meetings and People choices, and record every change of it themselves (Observation, read on the main actor's next turn, so a change made in one go is one step). They also apply a step and give the hints.
- Whether a step is alive, and its name in a hint, come from the sections: `MeetingsModel.describe` and `PeopleModel.describe`, which ask the store (`store.meeting`, `MeetingStore.listed(person:)`). `WindowNavigation.describe` also reads what the sections show, so the arrows are drawn again after an edit that takes their step away.
- `MainWindow.meetingAdded` turns the running transcript's steps into the meeting's; the end of every transcript (`onFinished` in `AppHost+Meetings`) drops what is left of them.
- In `MainView`: `SectionList` is the sidebar list, icons only when collapsed; `WindowButtons` holds the sidebar button and the arrows; `RecordingDot` stands for the recording card when collapsed.

### Settings review

- `SettingsModel.Section` is the seven pages: each one's `line` and `keys` (a test checks every key of the file is on exactly one). A remembered Overlay or Calls page opens Dictation or Meetings.
- **Calls:** `CallRules.swift` (ShepitCore) has `CallMode`, `CallRule` and, on `Settings`, `callMode(for:)`, `hasCallRules(for:)` and `callChoice(app:name:)`.
  - `validateSettings` reads an old file's `callApps`, `callOffer` and `callAutoStart` into `callModes`, and `model` and `previewModel` into `engines`, so `Settings` has none of them.
  - `CallOffer` waits for the call's name (`naming`, 5 s at most) only while the app has a rule with text; last time's name of a repeating meeting (`.remembered`) shows until the app's, and decides at the end of the wait.
  - `CallsSection` draws the part, and `BrowserTiles` Google Meet's browsers in it; `SettingsModel.setCallMode` writes every app's choice, so the store drops `callOffer`, `callAutoStart` and `callApps` on the first change.
  - Google Meet's row opens to its browsers (`BrowserTiles`): `Settings.browserTiles(installed:)` says which are tiles and which can be added, from the apps macOS lists for web pages (`InstalledBrowsers`). A supported browser is in `callBrowsers` only while it is off, so one supported later is on by itself.
  - A row of `.fixedSize()` menus takes the room of a text field beside it and sets the window's minimum. At the narrowest window (810 pt) a row of Settings has about 340 pt, so a rule's name has a line of its own, and `ViewThatFits` breaks the menus in two.
- **Home and the menu:** `HomeModel` and `MenuModel` from `AppSnapshot`, which has `meetingModels` and `recentMeetings`; the actions `setLanguage`, `setMeetingLanguage` and `openModels`.
- **Engines and models:** `EnginesSection`, the models by kind; `EngineTask.title` and `MeetingModel.job` name the jobs.
- **Controls** (`Window/Controls.swift`): `SettingField` (a text setting with Save, Enter and Esc; `axis: .vertical` for the style prompt; its unsaved draft kept in `SettingsModel.drafts` while the page is not shown), `NumberMenu` (a number as a menu of set values), `Hinted`, `ChoicePicker`. `prominent()` is every main button's style, the call panel's too: a bare `.borderedProminent` disappears in light while its window isn't active. A `.defaultAction` button of a sheet doesn't need it: macOS turns it plain grey, readable, by itself.
- `Window/PeriodMenu.swift`: `PeriodMenu` and how each section keeps its `StatsPeriod` in the app's preferences. `DictationStore.page(in:)` and `MeetingStore.presences(of:in:)` take a range with an end.

### Setup and model downloads

- **The setup** (first-run wizard) takes the place of the sidebar and the section while `WindowNavigation.setup` has a page; any section chosen, or the window closed, ends it. Its pages are `SetupPage`; page 1's rows, words and the one blue button are `Setup.build(AppSnapshot)` in `ShepitCore`, so they are tested without the app. Pages 2 and 3 are controls of Settings over the same keys. There is no key of its own in `settings.json`.
- **By itself it opens once**, decided in `AppHost.beginFirstSetup`, before anything at the start opens a database: `FirstSetup` looks at the file `first-setup` in the data folder (`open`, `closed`), and without one at the databases and at what is missing. While it is `open`, Shepit makes no login item; the setup's end does.
- **What is missing has one source, the disk:** `AppSnapshot.missing` (every model the settings need) and `dictationModelMissing`. Home, the menu, the status, the setup and ⌥Space ask it, not the engine's load error. `setupUnfinished` (dictation's model, or a microphone never asked for) turns Home's rows and the menu's lines into one.
- **`AppHost.lookUpModels`** reads which models are here and loads one that dictation waited for, whoever put it there; it opens no database.
- **`ModelDownloader`** appends to `<model>.part` as the bytes come, and goes on from its size with `Range`, by a new downloader too: Hugging Face's redirect is followed anew each time, as its address lives about an hour. A model gets its name only when every checksum is right. After an error of the network or the server the part stays; Cancel, a full disk and a wrong checksum delete it. Progress is in bytes of all the models of a download (`ModelDownload`), whose sizes are in `ModelSources`; `DownloadProblem` has the plain words.
- **macOS asks for the call's sound** only when something listens: `AppHost.askForCallSound` runs a `CallTap` for 2 seconds with nobody at its end.
- **A dictation into Shepit's own field** is inserted by `AppHost.paste` itself (`Paster.ownField`), with no clipboard and no Accessibility.
- **To try it:** `scripts/try.sh --first` starts as a new person does. Shepit Check downloads only from `tests/model-server.py` (its Info.plist has `ShepitModelServer`), which serves this Mac's models and can be slow, break off or give a damaged file.

### Dictation panel

- `OverlayPanel` (`OverlayPanel.swift`) is an `NSPanel` that ignores the mouse, is never key, sits at `.statusBar` and joins every Space. Its SwiftUI view is in an `NSHostingView` inside a plain content view, as in the call panel, so the window never resizes itself: after each change `refit` lays the host out and moves the window only when the frame changed.
- `OverlayView` draws the card (Card: 420 pt, `.regularMaterial`, corner 12) or the capsule (Minimal) from `OverlayModel`: recording, transcribing, done or a notice, plus an `aside`, a notice shown over a recording or a transcription that goes on. The controller's `OverlayEvent.message` ends the dictation (`endsDictation`) and takes the panel's place; `.aside` (the microphone lost) and the app's own notices go over it.
- `RhombusMeter` draws the menu bar's own bars (`MenuIcon.bars`) with `Canvas`, each column scaled by `OverlayLayout.meterScales` (four bands mirrored into seven columns) or, while transcribing, `waveScales`.
- Every `panel.message` names its `NoticeSymbol` (SF Symbols); the controller's notices take the warning one.
- The panel only fades in and hides at once; a generation counter keeps a late timer from hiding a newer state.
- `Settings.liveDraft` (Live draft on and the look Card) decides the draft, the launch preload and Home's missing models. `overlayStyle` is `position`, `showTimer` and `look`; an old file's other look keys are ignored.

### Interface language

- **The strings** are English in the code; their Ukrainian is in `app/Resources/Localizable.xcstrings` (and the permission prompts in `InfoPlist.xcstrings`). `scripts/build-strings.sh`, run by `build-app.sh`, compiles both with `xcstringstool` into the bundle's `en.lproj` and `uk.lproj`; a debug build has neither, so it is English. Every target looks strings up in `Bundle.main`.
- **Lookups:** a SwiftUI literal (`Text`, `Button`, `.help`) is looked up as it stands; any other shown text goes through `String(localized:)`. A function or init that receives shown text takes a `LocalizedStringResource` or `String.LocalizationValue` (`MenuItem(title:)`, `ChoicePicker`, `StatCaption`, `OverlayPanel.message`, `SettingsValidation.field`), so the literal passed to it is found where it stands; its `verbatim:` twin takes text shown as is (a dictation, a person's name, a problem already looked up). A `String` variable given to `Text` is shown as is; joins of two shown values ("name · time") are `Text(verbatim:)`, never keys.
- **Keys in step with the code:** the debug build writes each source file's strings (`-emit-localized-strings` in `Package.swift`) to `app/.build/strings/<Target>/`. `make strings` syncs the catalog from them (`strings.py sync`, which writes it sorted and byte for byte as `xcstringstool` does, so a diff shows only what changed). `strings.py check`, in `make test` through `tests/strings_test.sh`, fails when the catalog and the code differ, a string has no Ukrainian, or the Ukrainian's placeholders don't match. `todo` lists what needs Ukrainian, `fill MAP.json` writes it, `literals` lists prose literals no lookup reaches.
- **Counts:** `counted(n, one:, other:)` (`Counted.swift`) picks "1 meeting" or "\(n) meetings"; the second's Ukrainian has one, few, many and other. A count inside a sentence is a key of the whole sentence. An integer placeholder must have plural forms unless the key's comment says "not a count" (a time, a place in a list). With two numbers, the first is passed as text, so the plural follows the second («2 з 3 зустрічей»). A number grouped by `.formatted()` is a `%@` key and follows the Mac's region.
- **Dates and decimals:** `DateFormatter.shown(_:)` (`DateFormatter+Shown.swift`) and `InterfaceLanguage.shownLocale`, which decimals use too: Ukrainian only when the bundle has it and Shepit runs in it, so the tests stay English; `title(from:)` raises a month's first letter («Грудень 2026»). `DateFormatter.english` is for data (file names).
- **The launch** (`main.swift`): before anything else, `InterfaceLanguage.read(settingsData:)` reads `interfaceLanguage` raw from `settings.json` and sets `AppleLanguages` in the argument domain to one language, so nothing is written to the preferences; Same as macOS gives Ukrainian only when `Locale.preferredLanguages` starts with it (`InterfaceLanguage.languages(macOS:)`). The first string looked up fixes the language for the whole run, so a static let that holds shown text is read only after this (Swift's are lazy). Restart Shepit (`AppAction.restart`) quits; `applicationWillTerminate` starts a `/bin/sh` that opens Shepit once the old process has gone; `InterfaceLanguage.restartBlocked` greys it during a dictation or a transcript.
- **What stays English:** a note's own words (`[Participants]`, the ⚠ lines, "Me", "Person N"; `MeetingNote` and `MeetingQueue` also read the Ukrainian ones written before 0.11), the values `settings.json` and the databases keep, `CallApp.rawValue`, the engines' technical errors and the debug commands' output.
