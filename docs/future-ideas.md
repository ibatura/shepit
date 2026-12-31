# Future ideas

What comes next, what the finished parts left open, and what was set aside and why. Only what is still ahead is here: what is done is in `CHANGELOG.md`, in the specs and plans in `docs/features/`, and in this file as it was up to 2026-12-25 (`git show be00457:docs/future-ideas.md`).

- **A task's name is its address.** It has no number: other places say its name, so a new order changes only the list below. A name doesn't change once it is given.
- **The order is the author's.** They sort the cards on their backlog page, under the same names; the shared session copies that order here.
- **Reading:** the list below, then the one section you need. Not the whole file.

## Next

The author's order. Each is one branch, by `docs/process.md`. A task in work says so, with its branch.

- **Transcripts as good as Wispr Flow's and SuperWhisper's**
- **Faster code throughout Shepit**
- **Built-in manual, also for LLMs**
- **Cleaner meeting transcripts**
- **Quiet start from the menu bar**
- **Google Meet in Canary, Safari, Firefox and Opera** (in work since 2026-12-27, branch `claude/meet-in-other-browsers-1b240d`; the author took it out of the order)
- **One rules file per call app** (after the browsers)
- **Slack in a browser** (after the rules files)
- **Engines and models: who uses what, what's missing**
- **Dictations: lighter search**
- **Better speaker recognition: by app, then other models**
- **Your own comments in the transcript**
- **One style of hover hints, clearer panel buttons**
- **Search and groups in People**
- **Check day on real calls**
- **Screen sharing in the meeting note**
- **App Store build**
- **"How you speak" module**
- **Hide sensitive data on screen**
- **Russian on mixed calls**
- **When each person spoke**
- **A new call while the last transcript is still being finished** (its place isn't chosen yet)

Later, in the author's order:

- **A new name for Shepit**
- **No name for a Zoom call**
- **Auto language mixes Ukrainian and English**
- **Telegram calls** (low priority)

## Tasks

What each task in the lists above is. The order here means nothing.

### Transcripts as good as Wispr Flow's and SuperWhisper's

The author, 2026-12-14 and 2026-12-18: two ideas made one task.

SuperWhisper gets better text out of simpler models than Shepit does (2026-12-14), and one meeting the author ran through both Shepit and Wispr Flow came out better in Flow (2026-12-18).

- **First, the analysis:** what is wrong in Shepit's transcripts, why, and what would fix it. Its result is a list of causes, each with its measured effect and a fix.
- **Then, the fixes:** the author picks from that list, and what is too big becomes a task of its own.
- **What the comparison with Flow says** (one hour, Ukrainian with some Russian, 2026-12-14; the report stays outside the repository, as it quotes the call):
  - Shepit's note has 5,691 words, Flow's 6,597: about 14% fewer.
  - Shepit's sentences are cut into two to four entries (733 in an hour).
  - English that nobody said: "and more" 16 times, and whole invented sentences.
  - Names and Ukrainian words are spelled worse, and Russian comes out worse still.
  - Who spoke can't be trusted in either. Shepit is better at times and the note's front matter; Flow has neither.
  - There was no corrected text to compare with, so these are differences, not error rates.
- **Flow's models aren't Shepit's.** As Wispr describes it, Flow transcribes only in its cloud, on speech models of its own (Canto), and after a meeting a second pass goes over the whole recording and corrects the live text. Shepit stays local, so the analysis looks for what can be done on the Mac. Ukrainian isn't on the list of languages Flow's Notetaker supports, yet it did better, so the way the audio is handled may matter as much as the model.
- **SuperWhisper is the closer comparison:** it can run local models, so with the same model in both, what is left is the handling: the decoding settings, the prompt, voice detection, how the audio is cut and prepared, and the model's variant.
- **What Shepit does today that could explain it** (from the code, not measured yet):
  - **No second pass.** The text written live is final. At Stop the call's audio is still on disk (`call.wav`, used for speaker detection), so a pass over the whole of it is possible there. Of the microphone only about the first 10 minutes of speech are kept.
  - **Short phrases, each on its own.** `PhraseCutter` ends a phrase at a 0.6 s pause and drops one with under 0.4 s of speech. The engine gets no text from the phrase before, while Whisper works on 30 s at a time.
  - **Voice detection twice** with whisper.cpp: `PhraseCutter` cuts by Silero, then `params.vad` runs it again inside the phrase. Quiet words can go at either step.
  - **Auto knows only Ukrainian and English.** Russian is read as Ukrainian, and a short piece can be taken for English, which may be where the invented English comes from.
  - **One guess per phrase:** greedy decoding at temperature 0. WhisperKit's retry at a higher temperature is off (`temperatureFallbackCount: 0`).
  - **Nothing checks the result:** the model's own doubt (no-speech and average probability) isn't read. Only a short list of fillers is dropped.
  - **Words left out on purpose** count as lost too: while muted or dictating, and your phrases that repeat the call's.
- **How to find out:**
  1. Take that meeting's engine and model from `stats.sqlite`, and its meeting language.
  2. Choose a recording that isn't confidential, as Flow sends it to its cloud: Ukrainian with Russian and English, several people, 10 minutes. Correct its text by hand.
  3. Run it through Shepit, Flow and SuperWhisper (local models only). Measure each one's word error rate against that text, and count dropped and invented words (`tools/accuracy/evaluate.py` has the word error rate).
  4. Change one thing at a time in Shepit: the whole recording in one pass, longer phrases, the text before as context, one voice detection, large-v3 against large-v3-turbo, a fixed language against Auto, the retry.
- **Invented words** are part of this task. In a team call of 2026-11-13, 63 entries had one or two words, among them "Thank you.", "Okay" and "Super" in a Ukrainian call. «Увага на екран» and the dictionary's terms read back are left out since 0.14.0; a lone "Thank you" or «Дякую» still gets into a note, as neither the voice detector nor a second hearing in English told an invented one from a spoken one (known bugs spec §12).
- Related, kept apart: "Cleaner meeting transcripts", "Russian on mixed calls", "Auto language mixes Ukrainian and English".

### Faster code throughout Shepit

The author, 2026-12-14.

Go through the code and make Shepit run better and faster.

- **Measure first:** start-up, model loading, a dictation from the hotkey to the paste, a meeting's Stop, opening the window's sections, and memory. Then fix what costs the most.
- Slow points already noted elsewhere, which stay where they are: Dictations' search ("Dictations: lighter search"); the live draft that transcribes the last 20 s every 2 s ("Cheaper live preview" under "Set aside"); the two speaker detections run one after the other at Stop ("Voices" under "Left open"); a main-thread write that waits for a long read ("Query plans" under "Left open").

### Built-in manual, also for LLMs

The author, 2026-12-03.

People get confused about what they have to do and what each part is for. A manual that says what every section and setting does, written so that it can also be copied whole and given to Claude or another LLM to ask questions about Shepit.

- To think through: where it lives (a Help item in the 🎙 menu and the window, a page in the window, a file), whether it is the README or a text of its own, and how it stays true as Shepit changes.
- Related: "One style of hover hints, clearer panel buttons" (Import names…'s hint says where to get the file). Colleagues also asked what `[Participants]` and a stray `Person N` are.

### Cleaner meeting transcripts

The author, 2026-11-16, from how Shepit wrote a team call; the check, 2026-12-04.

- **Entries cut mid-sentence.** The end of a phrase lands in the next entry, sometimes under another person. Join short neighbouring entries of one person, or cut phrases at better places. Join lines (0.8.0) joins the two halves of one person's phrase, but only in the window; the end of a phrase under another person stays here.
- **The dictionary's check on call recordings** (dictionary look spec §10), with `tools/accuracy/evaluate.py`, counts only:
  - a "terms only" variant, and one per part of the dictionary;
  - meeting-shaped clips of 10–25 s cut from a real call, each with a hand-corrected reference;
  - a silence and near-silence set, to count invented words;
  - a mixed Ukrainian and English set on Auto;
  - whisper.cpp turbo, WhisperKit turbo and Parakeet.
- **Then the prompt, if the check shows a difference.** WhisperKit gives English parts the Ukrainian style sentence too, and Apple Speech splits the prompt on ", ", so the style sentence is glued to the first term. The style sentence is a Ukrainian dictation sentence, the likelier cause of English written in Ukrainian; the terms are the author's dictation words and may pull a call toward words nobody says.
- Related, kept apart: "Transcripts as good as Wispr Flow's and SuperWhisper's", which looks at how phrases are cut and decoded as a whole.

### Quiet start from the menu bar

The author, 2026-12-08.

Start meeting transcript in the 🎙 menu brings Shepit to the front and asks the meeting name, which takes the author away from the call. Wanted: Start from the menu starts at once, takes the name by itself and leaves the author where they were; Start in the window (Home's Start transcript) asks the name in the window, as now.

- **Today:** the menu's Start meeting transcript, Home's Start transcript while no call is seen, and the meeting hotkey all run `startMeeting()` (`AppHost+Meetings.swift`). With `meetingAskTitle` on (the default) and `{title}` in the file name, it calls `NSApp.activate()` and asks in an `NSAlert` ("Meeting name", with the name found or last time's name filled in and recent names under ▾), then gives the front back to the app that had it. Home's Start for a call it sees (`.startCall`) already starts without asking, through the call offer.
- **The name by itself:** as the call offer's `.lookForName` does it: last time's name of a repeating meeting at once, then the name the app shows, looked for up to 5 times a second apart. With `meetingAskTitle` off, Start today takes only the name its first look finds: no repeating meeting's name, no later look.
- **To settle:** whether the meeting hotkey works as the menu (no window) or as the window; whether the window asks in the same dialog or a sheet on the window; what becomes of `meetingAskTitle`; how a name found after the start reaches the note and its file name; what the menu's Start does when no call is seen and nothing names it.
- **One name lookup** for the menu's Start and the call panel: each has its own today.
- **Start brings Shepit's open window along with the name dialog** (the author, 2026-12-25). The dialog needs the keyboard, so Shepit becomes the active app, and macOS brings its other window forward too; with the window closed only the dialog comes. Better: the dialog alone. To try: a dialog that takes the keyboard without making Shepit active; then J19 and J20 again.

### Google Meet in Canary, Safari, Firefox and Opera

The author, 2026-12-08; browsers in Settings, 2026-12-11. The rules files and Slack in a browser, written down here at first, are tasks of their own since 2026-12-28.

A Meet call in a Chromium browser other than Google Chrome, with Chrome running too, brings no offer; Safari and Firefox likely bring none either. A transcript started by hand records the call today.

- **Which browsers** (the author, 2026-12-08): Chrome Canary, Safari, Firefox and Opera; not Chrome Beta. Edge, Brave, Arc and Chromium, already in both lists, stay as they are. Canary's helper already matches `com.google.Chrome`, so for Canary only its name is missing from the second list.
- **Why, from the code** (not yet seen on a call): a browser's call is found in two steps, each with its own fixed list.
  - The process that holds the microphone must start with one of `CallSource.browsers`' bundle IDs: Chrome (its Beta and Canary too), Edge, Brave, Arc, Chromium. Any other browser's microphone (Safari, Firefox, Opera, Vivaldi, newer Chromium browsers) is not a call at all.
  - The Meet tab is looked for only in apps whose name is exactly one of `MeetingTitle.browsers`: `MeetingApps.scan` reads tab titles only for them, and `.lookFor(.meet)` and the name lookup walk only their windows (`MeetingApps.scan(only:)`). "Google Chrome Beta" or "Google Chrome Canary" pass the prefix match in `MeetingApps.apps()` but not this one, so their tabs are never read.
  - With two browsers open, a Meet tab in either counts for the microphone of any: the look for Meet doesn't ask which browser holds it.
- **To find out** (`Shepit call-watch` during a Meet call in Canary, Safari, Firefox and Opera): the bundle ID of the process that holds the microphone (in Safari it may be a WebKit process rather than Safari itself) and whether it keeps it while muted; whether the tab titles and the Meet page's name are in the browser's accessibility tree (Safari's and Firefox's trees differ from Chromium's, and `AXManualAccessibility` is Chromium's and Electron's).
- **Then:** one list of browsers, each with its bundle ID and name, in place of the two; the browser that holds the microphone is the one searched for a Meet tab.
- **Browsers in Settings** (the author, 2026-12-11). The browsers Shepit supports are on by default; other browsers can be switched on or off in Settings → Meetings → Calls, beside the call apps.
  - To think through: whether the list shows only the browsers Shepit knows, or every browser installed on this Mac; whether a browser on by default can be switched off too; how a browser Shepit has no bundle ID or name for is matched, given the one list of bundle ID and name above; Chrome Beta, not supported by default, as one of the browsers to switch on.
- **Arc, Edge and Brave:** their helper bundle IDs were never probed; the match is a case-sensitive prefix.
- **A browser with no Meet tab** that holds the microphone is looked at every 10 s for as long as it holds it, after four looks in its first 12 s. It shouldn't be.

### One rules file per call app

The author, 2026-12-11; a task of its own, after "Google Meet in Canary, Safari, Firefox and Opera", 2026-12-28.

What Shepit knows about each call app is spread over several places today: `CallApp`, the bundle IDs in `CallSource`, a loop per app in `MeetingTitle.detect`, the window list and Zoom's menu in `MeetingApps`, and the mute labels shared by all. Adding Slack touched each of them. Instead: one protocol with one struct per app, holding its bundle IDs, its window or app names, whether its microphone needs a check (as Meet's and Slack's do), how its name is read from a window title, and which control is its mute. A new app is then one new file.

- Nothing changes for the user: Teams, Zoom, Slack and Meet, checked on real calls, work as before, and that is what its review and its calls check.
- To think through: the order between apps (Teams' call window wins over a Meet tab, a Slack huddle over a Teams chat) is a rule over all the apps, not one app's; a browser is app × browser, since Meet, and later Slack and Teams in a browser, live in one browser process; the one accessibility walk stays shared.

### Slack in a browser

The author, 2026-12-11; a task of its own, after "One rules file per call app", 2026-12-28.

A huddle in the Slack app gets the call panel; the same huddle in a browser brings nothing. The microphone belongs to the browser's helper, and a browser counts only with a Meet tab (`CallSource.checked(.meet)`, `.lookFor(.meet)`). It needs a second kind of tab to look for, as Teams in a browser does.

- To find out: the tab title of a huddle.

### Engines and models: who uses what, what's missing

Colleagues' calls of 2026-11-27, picked by the author on 2026-11-30; the author, 2026-12-03.

- **Whose model is whose.** "Live draft" in Engines and models doesn't say whether it belongs to dictation or to meetings (it is dictation's: the draft in the dictation panel while you speak). Either part the models visually into those for dictation and those for meetings, or say it in the text.
- A model a job uses that isn't downloaded is marked in Engines and models in red, with a warning icon and a line saying the job won't work until it is downloaded. Today Home lists it under Needs attention, but Engines and models only says "not downloaded" in grey.
- The engine and the model are one choice: one menu per job (Dictation, Live draft, Meetings) listing every engine's models, instead of an engine menu and then a model menu. A colleague asked why there are two, and the model menu vanished when the engine changed.

### Dictations: lighter search

From the reviews of the Dictations look, 2026-12-03.

- **Search** reads the whole period on every query, and a search typed over still reads to its end (a shortcut in `DictationStore.search`); make it cancellable if a history of tens of thousands makes it slow. Its connection runs the schema on open, a brief write lock.
- **A search's read holds the file** while it reads the period, so a dictation made meanwhile waits for it before its INSERT, and the paste with it (the end-of-branch code review). 5000 dictations read in about 10 ms of CPU; read in chunks, or give the search's connection a short busy timeout, if a long history makes it felt.

### Better speaker recognition: by app, then other models

The author, 2026-12-09.

A print per call app, then other voice models. Three steps, each decided by the one before.

1. **Check.** Once a few weeks of Meet calls have samples, run `Shepit voices-check` (counts only): is a person who was in Teams calls and in Meet calls recognised in one app and missed in the other? The mean, 0.7 and 0.1 were settled on Teams calls only. The numbers so far (2026-11-19, 918 samples of 12 people, 4 of them in two meetings or more): a known person's voice was 0.78–0.95 like their print, no other print came closer than 0.55, and a threshold of 0.8 missed a third of them.
2. **A print per call app**, if step 1 finds such misses. Teams, Zoom and Meet compress the audio differently, so one mean of a person's samples can fall between two sounds of their voice, as the author's own voice did when call lines and microphone lines were mixed (2026-11-19). A person's samples are kept apart by their meeting's app, and a voice is compared with the print of its own app, or with each and the nearest counts. The nearest of all samples was tried on 2026-11-19 and did no better than the mean; prints by app were not tried.
   - To think through: a person with fewer than 3 samples in one app; the margin when one person has several prints (their own prints are not rivals); more prints give a stranger more chances to come close; the author's microphone print stays apart, as now.
3. **Other voice models**, if step 2 doesn't help, or alongside it.
   - Candidates: CAM++ (3D-Speaker, 192 numbers), already in FluidAudio (`CampPlusEmbedder.embed(audio:)`, CoreML); ECAPA-TDNN (SpeechBrain) and TitaNet (NeMo), 192 numbers each, which need a CoreML conversion; the larger WeSpeaker variants.
   - Side by side with WeSpeaker (two samples per line; a name when both agree, or when either is sure) or in its place.
   - Prints of two models don't compare: their sizes and their numbers differ. Each sample needs its model in the store, and prints are per model. A model put in place of WeSpeaker starts its prints from nothing: the call audio is deleted, so old meetings can't be done again.
   - The threshold and margin are WeSpeaker's; another model gets its own from `voices-check`.
   - WeSpeaker's samples come free with speaker detection; another model is a pass of its own over each person's speech at Stop, which makes Stop longer (to measure).
   - Speaker detection itself (who spoke when) stays on WeSpeaker: its clustering (PLDA, VBx) is built for WeSpeaker's numbers.
   - A fair comparison: keep both models' samples for the same lines for some weeks, then `voices-check` on each. No audio is kept for it.

Also in this task:

- **Lines speaker detection could not place.** On one call 23 entries stayed `[Participants]` after Stop. Give them to the nearest voice, or show them in the window as an "Unknown" person that is easy to name. A colleague asked what they are, with two extra people from one call.
- **One voice split into two `Person N`.** A print names at most one key per meeting, so when speaker detection splits a voice in two (the author's echo as Person 1 and Person 4), only the closer one is named.

### Your own comments in the transcript

Colleagues' calls of 2026-11-27, picked by the author on 2026-11-30.

During a call, the author adds a comment of their own to the transcript at the moment it is about: what they think of the topic being discussed. It is marked as the author's comment, not as speech. To settle in a spec: dictated or typed, its hotkey, and how the note shows it. (A colleague first asked to say "Task…" or "Idea…" while muted and have the line go to a task or idea list.)

### One style of hover hints, clearer panel buttons

The author, 2026-12-04; the labels, 2026-11-30; the panels' buttons, 2026-11-18.

Every hover hint of one kind, with a better look. The author, after the Join lines hint showed: "the hovers across the whole program need redoing, made all of one kind, and their design improved".

- **Today:** macOS's own tooltip, shown after 0.25 s (`NSInitialToolTipDelay` in `AppDelegate`). It comes two ways: SwiftUI's `.help` on buttons and icons, and `HintedCheckbox` (`Controls.swift`), an AppKit checkbox with its own tooltip, because `.help` never shows on a `Toggle`'s checkbox. Settings also have hints written under a control (`Hinted`), which aren't hovers.
- **To think through:** one look for every hover hint (macOS's tooltip, or a small popover of Shepit's own); which controls need one and which don't; whether hints under settings stay as they are; that a hint stays readable by VoiceOver, as a tooltip is today.
- **Import names…'s hint** says where to get the file: how to download a meeting's transcript from Teams as `.vtt`. A colleague didn't know what the file was.
- **Statistics' Words per day chart** (per month over a long period) was read as unique words; its label says it counts every word spoken.
- **Clearer colours for the call panels' buttons.** The panels shown when a transcript starts or ends (Start transcript, Not this call, Start now, Don't record, Keep recording, Stop now) could colour their buttons so the right one is quicker to find and press. To think over with the author.

### Search and groups in People

Colleagues' calls of 2026-11-27, picked by the author on 2026-11-30.

People's list needs scrolling once a few weeks of meetings add up. A search or filter of the list first. Then a way to gather people: tags on people (a team, a company, a project) and a filter by tag, or groups. Which of the two is for the discussion when this part starts.

### Check day on real calls

The author, 2026-12-09.

The manual checks that wait for a call, done with the author in one day: I4, I6 and I14 (Import names; I14 is how Meet Caption Saver names the author's own speech), L3 (Cancel on the merge question, to look at again), T1–T6 (the time on each line), R6–R8 (Settings review) and J22 (a meeting with a lobby). What each one is, and every other check still open, is in `docs/manual-test-checklist.md`: a row without a passed result is open.

### Screen sharing in the meeting note

A team call of 2026-11-13, picked by the author on 2026-11-16.

When someone shares a screen during a call, take screenshots, or at least mark in the note what was shown and when.

### App Store build

Colleagues, 2026-11-13; the author, 2026-12-09: in the Mac App Store.

Colleagues asked for a link to try Shepit. Today they build it from GitHub themselves, signed with a local certificate.

- **To find out:** what the App Store's sandbox allows of what Shepit needs (Accessibility to paste and to read call windows, global hotkeys, System Audio Recording), and the Apple Developer account it takes.
- An app from the App Store also gets its updates there, so "Checking GitHub for a new version" (under "Set aside") would not be needed.

### "How you speak" module

Colleagues' calls of 2026-11-27, picked by the author on 2026-11-30.

Unique words (the vocabulary), filler words, how many words are Ukrainian and how many English, and how each changes month by month.

- Written as a module of its own, apart from today's statistics code.
- Off until enabled, for each person apart: your own in Settings or in People, and anyone else's only one by one, in People. Another person's speech analysed is a compliance question, so nothing is on by default.
- Today Statistics counts all words; it has no unique words.

### Hide sensitive data on screen

The author, 2026-12-15.

So that Shepit can be shown while sharing a screen or in a screenshot.

- **What:** a setting; when it is on, a "Sensitive data" switch appears in Shepit, in the window's toolbar or the 🎙 menu (still to settle). With the switch on, meeting names, people's names and dictations are hidden in the window, the menu and the panels.
- To settle: what else counts (transcript lines, voice names, note paths); how hidden text looks; whether the switch stays on after a restart.

### Russian on mixed calls

The author, 2026-12-15.

When one person on a call speaks Russian and the others Ukrainian, the Russian is recognised very badly.

- **First, find out why** on real recordings: the meeting language set to Ukrainian, Auto keeping one language for a whole stretch, or the model.
- **Then, what helps:** Russian among the meeting languages; a language of its own for the call's stream and for the microphone's; the language found for each phrase.
- Related, kept apart: "Transcripts as good as Wispr Flow's and SuperWhisper's" and "Auto language mixes Ukrainian and English". Since 0.12.0 each call app, rule and meeting can have a language of its own; Russian isn't among them.

### When each person spoke

The author, 2026-12-15.

A meeting's page shows only each person's share in People, so the meeting's course can't be seen.

- **What:** a timeline with a line per person in their avatar's colour, marking the stretches when they spoke. At a glance: who opened, who answered whom, the long monologues.
- The percentage in People gets a hover hint that says what it is: today, the person's words out of all the meeting's words (`MeetingPage.PersonRow.share`).
- **Before the spec:** an initiative of its own with much drawing, so several looks are drawn and chosen with the author first: a line per person or one shared strip, a scale in minutes, a click on a stretch that jumps to that place in the transcript.
- Related: "One style of hover hints, clearer panel buttons".

### A new call while the last transcript is still being finished

The author, 2026-12-18.

With calls back to back, the next one can't be recorded while Shepit still recognises the last phrases, tells the speakers apart and names them, so its start is lost. The author: finish the old transcript in the background and let the new one start at once.

- **Today:** there is one `MeetingSession` (`AppHost.meeting`), and it counts as active while it finishes (`.finishing`, `.detectingSpeakers`). `startMeeting` returns at once then, and the call panel holds a new call's offer until the transcript is done (the author, 2026-11-19).
- **What makes it possible:** at Stop both recordings end at once. What is left is the queue of phrases, speaker detection and the names, which need neither the microphone nor the call's sound.
- **To settle in the spec:**
  - one recognition engine for two transcripts: whose phrases go first;
  - speaker detection at the same time as live recognition, both on the Neural Engine: how much slower the new transcript gets;
  - `active-meeting` names one meeting today;
  - what the 🎙 menu, Home and the call panel show for two;
  - quitting while one is still finishing.
- Related: 0.14.0 only made Shepit say why it can't start; this takes the reason away. The speaker detections run one after the other at Stop ("Faster code throughout Shepit"): a shorter finish makes the gap smaller.

### A new name for Shepit

The author, 2026-11-26.

"Shepit" is taken by another Mac dictation app (icon and name spec §4). *Why later:* none of three looks pleased the author: mythology, Ukrainian and Celtic; a second look; folklore, tales and Kyivan Rus'. SPT, the author's own idea, is weak as a name. Amergin stays the interim choice, and nothing is renamed until the name is final. A candidate from a colleague, and the author's own thought too (2026-11-27): iShepit.

- **What it changes:** `CFBundleName`, the README and the window's texts, and perhaps the bundle id; a new bundle id means granting Accessibility, Microphone and System Audio Recording again. The data folders (`~/.config/dictation`, `~/.local/share/dictation`) don't carry the name.
- **SPT's letter logo** (icon and name spec §7, drawings round 4) waits with it.

### No name for a Zoom call

The author, 2026-11-23: put off, as Zoom isn't in use now.

Zoom shows no topic in its windows or menus (probed in November), so a Zoom call gets a name only when it repeats at a time it was named before; otherwise the panel says "Zoom call". For the same reason a rule for Zoom matches only a remembered name.

- **Ways to fix it:** the event running now in macOS Calendar ("Meeting names from calendars" under "Set aside"), or a new probe with `Shepit call-watch` during a Zoom call, in case a newer Zoom shows the topic.

### Auto language mixes Ukrainian and English

Colleagues' calls of 2026-11-27, picked by the author on 2026-11-30.

On mixed calls Auto sometimes takes one language for the other. Find out on real recordings where and why, before choosing a fix.

### Telegram calls

The author, 2026-12-04: low priority.

Wanted since the call offer ("FaceTime and Telegram if possible").

- **Works today:** a transcript started by hand records the microphone and everything the Mac plays, so a call can be recorded. No panel, no name, no mute state, no `app:` line.
- **The app needs** what Slack needed (Slack calls spec), for the Telegram desktop app: a `CallApp` case, a `CallSource` match and, if its call window has a title, a name. A call with one person has no meeting name, so the panel would say "Telegram call".
- **To find out** (`Shepit call-watch`): the bundle ID of the process that holds the microphone, whether it holds it while muted, whether a call's window can be told from the chat window (as Teams' pre-join screen), and the mute button's label. A group call (voice chat) may differ from a one-to-one call.

## Not sorted yet

Ideas with no place in the order. The author sorts them on the backlog page.

- **Recognise voices again in every recent meeting at once** (from the meeting page design §2, 2026-12-09). Recognise voices again works on one meeting; one step for every meeting of the last 30 days (whose unnamed voices are still kept) would name everyone a new print now matches, and say how many in which meetings.
- **The dictionary's Replace rules on an old note** (from the meeting page design §2). A rule added today could be applied to a past meeting's note, as the transcript would have it now. Terms can't: they are a prompt to recognition, which is over.
- **Whisper's inventions dropped from an old note** (from the meeting page design §2), once the list of invented words grows: the same lines dropped from a past note, with a count first.
- **A past meeting redone from its audio** (from the meeting page design §2; the author's call, for later). Speech recognised again with another model or language, speakers detected again, voice samples for a meeting recorded with Remember voices off. All need the call's audio, which Shepit deletes once the transcript is ready (since 0.14.0 it stays 24 hours when nobody was told apart, for Detect again), so it would mean keeping it for some days, against "audio is deleted on purpose" ("Finishing an interrupted session" under "Set aside").

## Left open

What the reviews and the author's checks found in each part and was left as it is. None of it blocks anything; what became a task is above. Checks nobody has done yet are in `docs/manual-test-checklist.md`: a row without a passed result is open.

### Call offer (2026-11-13)

- The Teams pre-join title is ignored in English only ("Meeting join"). Left as it is (known bugs spec §11): in another language that title would become the meeting's name, and Cancel on that screen ends a transcript only once Teams lets the microphone go; the other titles aren't in Teams' files, so they can't be found here.
- "Transcript ready" and "Call ended" panels also show with `callOffer` off. Left as it is (known bugs spec §11): off means Shepit doesn't offer; these two are about a transcript already started.
- Whether the panel's buttons take a click while a dialog is open was not tried (its countdown runs).
- Structure: `Settings.callApps` keeps strings.
- **Still to probe** with `Shepit call-watch`: Zoom and Meet joined by a link (the pre-join screen), Teams in a browser, FaceTime. A browser's microphone belongs to one helper process for all its pages, so any page using it while a Meet tab is open counts as the call.

### Window shell (2026-11-14)

- `Shepit panel-test` does not read `settings.json`, so its panel always follows the macOS theme (W9 can't show the theme there).
- Structure: engine names are in three switches; the warnings list is in both `HomeModel` and `MenuModel`; `AppHost.Lookups` repeats six `AppSnapshot` fields; `Placeholder` has a separate optional button title and action; Settings → Dictation lists microphones from its own CoreAudio query in `body`, not from the lookups.
- Not seen on screen: the shortcut recorder ending when the window closes, ⌘Q with no window, Home's Start after "Not this call" and with call offers off, the banner's Open dictionary file.

### Meetings (2026-11-16)

- Not seen on screen: the name list opening while typing, Escape on it, the warning when a finished transcript can't be listed.
- **A change to people or lines writes its note on the main thread,** in its transaction; the reads are off it.
- The question alert may answer twice (Cancel from the binding, then the button); harmless today.

### Dictations and Dictionary (2026-11-17)

- Text dragged in from another app that equals a term moves that term: nothing is lost (known bugs spec §11).
- Structure (the thermo-nuclear review): `addToDictionary(readSelection:)` is a boolean mode (the caller could read the selection); `FolderRow` takes the key, the key path and a URL closure for one setting; terms and drop phrases repeat the chip list code; `DictationStore.Entry` splits `AppRef` into two optionals and `appBundleID` is never read; `period`'s didSet empties `entries` to steer `reload()`'s limit.

### Statistics (2026-11-17)

- The previous period's call offers are read with the rest but not used: the Call offers table has no change against the previous period (`/code-review` of Task 4).
- Statistics → Meetings counts only what `stats.sqlite` recorded: notes added with Add notes… aren't in it, and meetings from before this part have no call app (Unknown in By app).

### Voices (2026-11-19)

- **The merge of a recognised You** is covered by tests only: at V9 there was nothing to merge, as on speakers the author's voice didn't come back through the Teams call.
- **Stop runs the two speaker detections one after the other** (call, then microphone). Running them side by side would shorten Stop, at the cost of memory; measure on a real meeting first (thermo-nuclear point 9, not picked).
- **The SQLite journal.** `secure_delete` overwrites deleted samples in `meetings.sqlite` itself, but the rollback journal held copies of the pages until it was deleted, and its blocks stay on disk until reused; so do Time Machine's local snapshots. An app can't overwrite them; FileVault encrypts them. The README says so. The same holds for deleted dictations in `dictations.sqlite`. `journal_mode = MEMORY` would keep the copies off disk at the cost of a damaged file after a crash mid-write.
- **A label that is a name** shows the person's spelling, which can differ from the note's header ("[olena]" shown as "ОЛЕНА"): the window shows one person under one name, and the author's file isn't rewritten for it (known bugs spec §11).
- **`personID`** folds every person's name through `name_key` on each lookup: a full scan, fine at today's sizes.
- **Store and structure:** `PeopleModel` uses `MeetingsModel.Notice` for its alerts (a shared notice next to `WindowSections` would serve both); the order of listing, recognition and the empty-note decision in `AppHost`'s `onFinished` has no test; nor has putting notes back when that fails (`NotesNotPutBack`), which a test can't cause without a hook in the middle of `change`.
- **Two people with one name** (Keep both) differ in People and in Merge into only by their meetings line ("6 meetings · last 10 Nov"); typing that name in a meeting goes to the one with the latest meeting. A way to pick between them in the name field is for a later part.

### Import names (2026-11-20)

- **Teams `.docx`** can't be read yet: a later part.
- **The numbers were settled on two meetings** (spec §11): lines up when every shift more than a minute away scores below 90% of the best; a match at 50% and 5 s. A transcript of 5 minutes or less may be refused. Look again if real files disagree.
- **Whole seconds:** a cue or line counts every second it touches, so a 0.2-s "Yes." across a second boundary counts as 2 s. This is the method checked on the author's files.
- **Tests:** the alignment tests build 30-minute meetings and add about 2.5 s to `make test`.
- **The name** stays Import names… with a hint on hover (the author, 2026-11-20: the name alone didn't say where the names come from).

### Back and forward (2026-11-22)

- **Back to a person reads twice:** their talk and suggestions are read when the person is chosen, and again when People appears (from the review of Task 2; skipped).

### Settings review (2026-11-23)

- **The old call keys** `callOffer`, `callAutoStart` and `callApps` are still read while `callModes` is missing, and validated. They can go in a later version, once no file of the author's has them.
- **Dragging rules** doesn't work in a grouped `Form` (`.onMove` needs a `List`); each rule has ↑ and ↓ instead (the author, 2026-11-23).
- **People's period menu** sits beside Who talked how much, not in a top bar: the period is the chosen person's, and People's bar is Remember voices.
- **Font size and Bars** stay − + steppers: small ranges tuned by eye (the author's pick, 2026-11-23). Every other number is a menu; a value from the file that isn't in the menu is listed too.
- **A meeting's people** still save on Enter or when the field is left, not with Save; the author's rule was for Settings. To look at with the author.

### Query plans (2026-11-24)

- **`keys(of:in:)`** now picks `people_person`. For You, it reads one row per meeting instead of the meeting's few. That is under 1 ms after a year (spec §10).
- **No index on `lines (meeting, current)`** (the author, 2026-11-24). It would take People's list from 32 to 26 ms after a year, and May also be in from 69 to 46 ms.
- **A main-thread write still waits for a long read on another connection** (the prints, May also be in): the file keeps the rollback journal, where a commit waits for every reader. It happens only when the two meet, where before the read itself ran on the main thread.
- **Tests:**
  - The plan tests copy the SQL of `meetings(limit:)` and `meetings(of:)`; a changed query is checked in its task's review.
  - May also be in's `store.version` check has no test: in a test the read starts only after the test's own write.
- **May also be in appears a moment after a person is chosen** (about 70 ms after a year), where it used to show at once when the prints were read. Assigning the same person again (back and forward) reads it again.

### Dictation look (2026-12-02)

- **An old `settings.json`** keeps its thirteen old look keys under `overlayStyle`. They are ignored, and Shepit doesn't remove them: a panel setting changed in Settings writes only its own key.

### Dictations look (2026-12-03)

- **AppKit's warning** "Application performed a reentrant operation in its NSTableView delegate" shows a few times in a session of scrolling and searching: three in 14 minutes at the Task 5 gate, eleven at K9, with All history scrolled to its end (so likely as pages load while scrolling). Nothing was seen to go wrong. AppKit says the warning will become an assert. Left as it is, as it isn't Shepit's (2026-12-19): caught in a test window with 5,000 entries, every one came from AppKit asking for the table's size while it caches its row heights, inside the update of SwiftUI's own `List`, with no Shepit code in the call. It comes with each change of the list's rows; a list without SwiftUI's `List` would be the way around it.
- **A period changed while searching** also reads a page of the list under the results.
- **The first open** of the section reads its page twice (`onAppear` and `returned`); cheap, left as is.
- **A new dictation goes on top unsorted**, since dictations don't overlap; sort if imports come.

### Meet import names (2026-12-03)

- **The author's own speech in a Meet file.** The sample had none (the author didn't speak), so how Meet Caption Saver names it ("You" or the account's name) is not known. You is never renamed or merged, so a wrong name can't land on you; I14 checks it at a Meet call where the author speaks ("Need to test later").
- **A short Meet file may be refused.** Parts of 5–7 minutes of the sample scored 79–89% against the 90% limit, as the `.vtt` spec found for files of 5 minutes or less. The file's own clock could place it instead (set aside by the author, 2026-12-03: one way to line up); look again if real files get refused.
- **Other Meet layouts:** only Meet Caption Saver's `[HH:MM:SS] Name: text` is read; Google's own transcript (a Google Doc) or another extension gets "this file is neither" until a sample comes.
- **Any plain-text file can be picked.** The picker's `.txt` lets it show `.md` and other plain text; the reader refuses them, and a file over 10 MB is refused before it is read (the end-of-branch security review). Up to that size, a log with many lines or thousands of different "names" within 6 hours is slow to read and line up (tens of seconds, off the main thread, as a `.vtt` would be); refuse many speakers if it is ever seen. A "name" has no length limit, but the author sees it in the sheet before Apply names.

### Transcript format (2026-12-04)

- **No "none" for the time:** the time in a header is the key that pairs it with its stored line.
- **⚠ lines keep the clock** whatever Time on each line says.
- **Converting a note between the times** needs a command of its own (the note's headers and the store's keys in one change); `meetings.start` keeps what it needs for meetings Shepit recorded, while Add notes… and crash recovery know only the front matter's minute.
- **A line typed in Obsidian as `[name] 12:30:45`** is now read as a header (the short shape); before, only the dated shape was. Lines Shepit writes are escaped.
- **Add notes… of a note with times from the start** counts from the front matter's minute, as a clock note's start already did.
- **A person named exactly as a speaker another person holds:** the holder's row shows the clash until the named person's merge is ticked, and the red caption doesn't point at the merge.

### Dictionary look (2026-12-07)

- **A line break in a hand-edited replace value** goes into the text as it is, so in a meeting note it could start what looks like another line (the end-of-branch security review). The window's field takes one line; only a hand edit of `dictionary.json` makes it, and meetings applied the rules before this part too. Left as it is (known bugs spec §11): harmless in a note, where an entry's text is put on one line (a test says so now); in dictation a rule can write a new line on purpose.
- **Drop cuts only a last sentence** that starts with the phrase, after `.`, `!`, `?` or `…`; after a comma or mid-text it stays. As designed: it is for what the engine invents on silence.

### Meeting page (2026-12-10)

- **A hang seen once** (Task 2's gate, debug build): the first try of E6 (a name typed, the page scrolled down, Enter) left the main thread in SwiftUI's `LazyLayoutViewCache.signalPrefetch()`, the transcript's `LazyVStack` placing its runs again without end and no frame changing, before the name was saved. Not seen again: the author's second try, scripted replays, a standalone copy of the layout, and the installed app's E1–E6. If it comes back: `sample` the process, and see whether the transcript's `onGeometryChange` per run or its zero-height marks are in the loop.
- **A declined pair is dropped after a print went to the closest key**: when two keys of one meeting both match a person and the closer one was declined for them, the other isn't named in its place. Rare, and on the safe side.
- **Recognise voices again's label** follows Remember voices when the menu is drawn again, not the moment it changes in Settings; a stale item does nothing.
- **People's list is empty for a moment** on its first appearance, until its read ends.
- **A new file under the data folder is `0644` for the moment** between its write and the `chmod` (`meeting-names.json`, failed audio, `active-meeting`), inside the `0700` data folder; a note is made `0600` from its first byte. A symlinked data folder's target is set `0700` at each launch.
- **People's list a moment old after Merge into** when another read of the list started meanwhile (the window became active): it corrects itself when that read ends.
- **Recognise voices again from a row's right-click** on a meeting that isn't open reads the open meeting's page again, harmlessly.

### Interface language (2026-12-14)

- **Names don't decline.** A person's or meeting's name after a preposition or verb stays as typed («Обʼєднати Олена К. з …»), as names are the user's own text.
- **«Прибрати»** names both Drop and Remove, as the spec's glossary has it.
- **Grouped numbers follow the Mac's region** (`.formatted()`), the decimals the interface: a Ukrainian region with the English interface shows «1 234» beside "0.6 h".
- **Key names:** only the space bar is named («Пробіл»); Escape, Return and the others stay as written on the keys.
- **English left on purpose:** the engines' technical errors (a library's failure, a model download's checksum or HTTP status), shown after «Помилка:»; the debug commands' output.
- **The permission prompts** follow macOS's language for Shepit (Language & Region → Applications), not Shepit's own choice: macOS shows them.
- **`strings.py literals`** garbles a literal with quotes inside an interpolation: noise in its list, nothing missed.
- **No test of the argument-domain merge** in `main.swift` (four lines, seen working at the gates).

### Meeting languages (2026-12-15)

- **A hand start finds the rule's language only from the name the call app shows.** With the name dialog off, Start looks for the call's name once: a call window still loading gives none, so the transcript gets its app's language, not its rule's. With the dialog on, a later look still fills it in; a name typed in the dialog or remembered for a repeating meeting doesn't change the language.
- **A language used for less than a minute** is a thin stretch on the page: the note keeps each change to the minute, so the strip can't tell how long it lasted.
- **A transcript cut short by a crash** keeps the `language` line it started with (a quit writes it, as Stop does).
- **A rule saved with no text** never matches, and Calls doesn't say so: the author's Meet rule was saved with none (a text is saved with Enter or Save), 2026-12-16.
- **Not taken from the end-of-branch reviews** (the author's pick, 2026-12-15): a pick in the 🎙 menu becomes the pick of a back-to-back call of the same app (it only preselects that call's language); the note rewritten twice at Stop, names then the language line, as the names' rewrite already risks an Obsidian save in the same moment; one bad hand-edited `language` in `settings.json` refuses the whole `callRules` or `callLanguages`, as `callModes` does; a name typed in the dialog picks no rule's language (spec §6); a hand-edited `language` line tens of thousands of characters long could stall the meeting's page (the regex, on the author's own file). From the thermo-nuclear review (2026-12-16): the switch still checked where each thing is shown; exact change times in `meetings.sqlite` beside the note's minute; the strip drawn as one column per stretch.
- **Not taken from the review after the merge with 0.11.0** (the author's pick, 2026-12-18): an open language menu holds the panel's countdown only within 20 points of the card, so its lower items may let it run on (as it did before the pointer held it; F5); the `language` line written at Stop when the switch was turned off during a meeting whose language changed; a hand-written `"language": null` in a rule refuses every rule, with the error.
- **Not taken from the task reviews:** tests for a `null` or number language in `callLanguages` (they share the tested refusal path); a test for a note missing at Stop; the strip's `DateFormatter` built on each render.

### Slack calls (2026-12-18)

- **Builds before this one refuse a settings file with Slack** in `callModes` or `callRules`: `CallApp(rawValue:)` knows no "Slack", so the whole file is invalid until those entries are removed by hand. An app this build doesn't know could be skipped instead of refusing the file, so a later app (Telegram) doesn't do the same.
- **The call side lost after a Bluetooth glitch** (the gate, 2026-12-14): in a 9-minute DM huddle the other side's lines stopped after the first minute, while the headset reported decode errors. Bad samples are now made harmless (above), but that they were the cause isn't proven: the call audio was gone. If it comes back, Shepit's log says whether bad samples came ("samples that aren't sound"); if not, the call tap heard silence. With the call side empty, the headset's leak into the MacBook microphone stayed under your name, since an echo is dropped only when the call side has the same words.
- **Two checked holders** of different kinds whose calls aren't seen (Chrome and Slack both holding the microphone) are looked at one at a time, so one's look can wait for the other's answer. Slack holds the microphone without a huddle for 12 s at most.
- **A language picked in the 🎙 menu during a transcript started by hand** before its call was seen records in that language, but isn't kept for the call: Home's Start after Stop takes the app's or rule's language (the price of keeping a pick off an unseen holder).
- **A transcript started by hand** doesn't know its app, so its mute watch walks every app's windows, as before.
- **Slack's accessibility tree is kept built** even with Slack set to Off, as Teams' is.

### Known bugs (2026-12-19)

- **A call joined while the name dialog of another is open** takes its place, so the transcript started from that dialog ends with the newer call.
- **The mute button is looked for only in the app the transcript began in** (the plan review of "Google Meet in other browsers", 2026-12-31; read in the code, not yet seen on a call). A Teams call ends, a Zoom call is joined while the panel counts down, and the same transcript goes on: `MuteWatch` still looks in Teams, so what is said while muted in Zoom goes into the note. That part follows a change of browser only.
- **A call that ends while its name dialog is open** leaves the transcript running (two reviewers on an old change, 2026-12-26; read in 0.14.0's code, not yet seen on a call). Start by hand opens the dialog; the call's end is noticed, but there is no transcript yet to end. OK then starts one with no call, and only the next call's end, or Stop, ends it. `AppHost.startMeeting()` doesn't look again whether the call is still there after the dialog.
- **The note's ⚠ line deleted by hand** takes the red box with it, and Detect again too, though the audio stays until its time is up: the box is drawn from that line.
- **An empty transcript goes without a reason.** "Empty meeting transcript removed" doesn't say that the microphone was off in the call's app all along, so it looks like lost speech (J12, 2026-12-25).
- **The kept audio's rules are spread out** (the quality review, 2026-12-25). "0 hours keeps nothing" is in three places (`FailedAudio.keep` and `until`, `AppHost.meetingServices`), `FailedAudio` knows a call by its file's name to end it after a day, and the folder, the hours and the time go into nearly every call. Better: one type that has the folder and the hours, with both rules in it.
- **Timers stand still under an open menu** (the quality review, 2026-12-25): the longest dictation's limit, the panel's meter, a transcript's second; only the call's ticker asks for more (`TimerBox(underMenus:)`). Better: one mode for all, once it is seen on screen that the window can be drawn again under an open menu.
- **Buttons lose the end of their names in the narrowest window** (Claude's trial of its own checks on 0.14.0, 2026-12-26; the author: a known bug). Settings → General → Files: "Open settings file" and "Open data folder", in Ukrainian all three. A meeting's page: "Import names…", in Ukrainian also «Скопіювати» and «Відкрити нотатку», and «Відкрити папку зустрічей» under the list. Settings → Meetings → Delays, in Ukrainian: two labels (seen on the 0.14.1 branch). The two languages' widths differ, so the fix is looked at in both.
- **A person's share of words disappears in the narrowest window** (the same trial): on a meeting's page in Ukrainian, with a long name, the share is squeezed to two dots between the name and «Об'єднати з».

### First-run wizard (2026-12-26)

- **Whether macOS allowed the call's sound** can't be seen: macOS has no call for it, so the row is never ticked, and a transcript says so only after 2 minutes of a silent call.
- **Continue after one of several models is whole** counts from what is still to come ("0 of 22.7 MB"), not from the whole download.
- **Orange text is pale in light mode** (the design reviewer, 2026-12-26): 2.2:1 on the page's grey, while small text needs 4.5:1. All of Shepit's warnings have the system orange (Settings, Home, the Dictionary, the setup). Better: one colour for them, darker in light mode (#B25000 in the setup's drawing).
- **A stopped download can't be thrown away** (the everyday review, 2026-12-26): up to 3 GB stay as `.part` in the models folder until the model is downloaded, and nothing shows them. Better: Delete… on such a row in Engines and models.
- **A dictation with no field to go into**, with Shepit itself in front: the panel says Done, and the text is only in the history (older than the setup, which makes it likelier). Better: leave it on the clipboard and say so.
- **Launch at login changed in a setup opened again** is followed only when it ends, and shows no problem with the login item; Settings → General does both.
- **Shepit's lines in the Mac's log can't be read** (seen in Shepit Check, 2026-12-27, macOS 26): macOS shows everything `NSLog` writes as `<private>`, in all of Shepit, so the log doesn't say why something failed. Better: `Logger` with the message marked public, in one helper, after checking that no line has dictated or call text.
- **Two hotkeys recorded at once** (the task reviewer, 2026-12-27; older than the setup): in Settings → Hotkeys a click on a second field doesn't end the first one's recording, and the end of either turns the global hotkeys on again. Better: one recording at a time.
- **Shepit Check run from a shell opens the author's own data** (2026-12-27): its folder is in `LSEnvironment`, which holds only for `open`. It happened once with `help`, and added a model's load to the author's statistics. Better: `main.swift` takes the folder from there itself, and an unknown command is an error.

## Set aside

### Dictation

- **Re-paste the last dictation hotkey** (e.g. ⌥⇧Space), for when the text landed in the wrong place. *Why not now:* the Recent submenu copies any recent dictation with one click.
- **Voice commands:** «новий рядок» → line break, «новий абзац» → blank line, maybe «кома»/«крапка». *Why not now:* whisper punctuates well; line breaks haven't been needed.
- **Pause media while recording.** *Why not now:* with headphones the music doesn't reach the microphone. It only matters with loud music through the laptop speakers.
- **Per-app profiles**, e.g. in Terminal no trailing period and a lowercase first letter. *Why not now:* unclear if needed.
- **Local LLM clean-up** of filler words and grammar. *Why not now:* adds 1–3 s per dictation and several GB of memory; the output is good enough.
- **Cheaper live preview.** Every 2 s the last 20 s are transcribed again. Could follow speech activity, shrink the window, or send only the new audio.
- **The panel's opacity** (asked by the author, 2026-12-02; left out). *Why not now:* the card's system material is already see-through and turns solid with Reduce transparency; an opacity for the whole panel would fade its text and rhombus too. If the card ever feels too solid or too see-through, a choice of material (Thin, Regular, Thick) changes the background and keeps the text sharp.

### Meetings

From the meeting transcription design (`docs/features/specs/2026-10-17-meeting-transcription-design.md` §3), 2026-10-26.

- **Real names read from the Teams or Meet window, or through the Graph API.** *Why not now:* fragile or needs company sign-in. Import names… takes them from a downloaded transcript instead.
- **Meeting names from calendars.** *Why not now:* window titles, the Meet page, remembered names and the name dialog are enough so far. Option (2026-11-06): read macOS Calendar (EventKit) after the author adds their Google or Microsoft account in System Settings → Internet Accounts. Local only, no sign-in inside Shepit; the event that runs now gives the name. It would give Zoom calls a name the first time. To be discussed again after the offer panel works. On 2026-11-23 the author saw a Zoom call with no name and put the fix off ("No name for a Zoom call"); this would be the fix.
- **Speaker labels live during the call.** *Why not now:* diarization needs the whole call to be accurate; labels come right after Stop.
- **On-screen live captions, meeting summaries.** *Why not now:* not needed for the notes. Summaries were asked for again: the last item of this list.
- **Only the meeting app's audio** instead of all system audio. *Why not now:* the app has to be picked per call; headphones and muting other sound work for now. Worth another look once Shepit knows which app the call is in.
- **Echo cancellation**, so speakers (not headphones) give clean attribution. *Why not now:* headphones solve it, and mic phrases that repeat the call within 5 s are dropped by their words (Test4: 17 of 19 repeats).
- **Names from a screenshot of Teams' speaker timeline** (the author, 2026-11-20). *Why not:* Shepit has no vision model, only speech models; it would need Apple's Vision text recognition for the names plus its own reading of the coloured bars by pixel, which breaks with any change of Teams' layout, zoom, theme or scroll, and a `.vtt` gives the same names with exact times. The author doubted it would work; set aside in the import names spec (`docs/features/specs/2026-11-20-import-names-design.md` §2). Worth another look only for meetings with the timeline and no transcript.
- **Paragraphs in the note file** (the author, 2026-12-03). *Why not:* the author chose to join lines only in the window: "We don't touch the notes; they stay, so that the link stays." Joining in the file would need the store to keep every line under a paragraph so that one could still be split (the transcript format spec §2, round 3); Obsidian keeps showing the note as short lines.
- **Searching across transcripts** (decided 2026-11-11). *Why not:* Obsidian does that.
- **Finishing an interrupted session** after a quit or crash. *Why not now:* audio is deleted on purpose; the note keeps what was written.
- **Meeting summaries with a local model** (colleagues asked, 2026-11-27). *Why not now:* the lowest priority (the author, 2026-11-30). A paid cloud model is out: it costs money and sends the call away. A local model the user downloads, as the speech models are, would keep everything on the Mac. To discuss when it comes up.

### Statistics

- **A leaderboard among colleagues** (a colleague, 2026-11-27): who speaks with the richest vocabulary, as a game. *Why not:* it needs a server that keeps and shares people's numbers, against "Everything stays local" and the compliance it gives.

### Security and housekeeping

From the audit of 2026-10-06. The items about the old Lua tool (whisper-server, sox, curl, `killStale`, `serverPort`) went away with the native app.

- **Tighter permissions for `~/.config/dictation`** *(declined for now)*. Its files are `0644` and the folder `0755`. The home folder is already closed to other users, so this is defence in depth. The data folder and its files are the owner's only since 0.10.0.
- **Recent menu reads the last 64 KB of history** (`History.tailBytes`); one huge transcript can push older ones out of the menu.
- **Pre-commit guard** against force-adding `tools/accuracy/recordings/`.
- **Checking GitHub for a new version** (the author, 2026-11-22; kept here on 2026-11-30). *Why not now:* it would be the first network call that isn't a model download the user asked for ("Everything stays local" in `CLAUDE.md`). Colleagues install Shepit from GitHub too since 2026-11-27, so the first reason (only the author installs) no longer holds, but the author keeps everything local. Perhaps later in another way, for example through the App Store, which checks for updates itself; before that, at most a Check for updates… button that reads `https://api.github.com/repos/ibatura/shepit/releases/latest` only when clicked.
- **Integration tests** for the running app (capture, engines, a long soak run): covered by unit tests and manual checks only.
- **Running the tests on GitHub** (the author, 2026-11-24). *Why not:* `make test` runs everything on the author's Mac after every task. Looked at again on 2026-12-18: runners are free for a public repository, but the speech models aren't there, and the rest takes about a minute here. Worth another look if others send pull requests.
