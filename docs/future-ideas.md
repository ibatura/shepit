# Future ideas

What comes next, and what was set aside and why. Reviewed with the author on 2026-11-11.

## Next

In the author's order, set with them on their backlog page on 2026-12-09: small items gathered into tasks of one branch each, numbered from 0. Every part follows `docs/process.md`.

1. **Slack huddles and calls** ("Slack calls" under "New ideas").
2. **Shepit in English or Ukrainian** (under "New ideas").
3. **Known bugs, fixed together** (under "New ideas"; the author, 2026-12-16; the three newest seen on v0.10.0): every known bug, by area, on one branch; its plan splits it into tasks.
4. **Recognition as good as SuperWhisper's** (under "New ideas"; the author, 2026-12-14).
5. **Faster code throughout Shepit** (under "New ideas"; the author, 2026-12-14).
6. **First-run wizard** ("A first-run wizard" under "New ideas").
7. **Built-in manual, also for LLMs** ("A manual, or help inside Shepit" under "New ideas").
8. **Cleaner meeting transcripts**: "Entries cut mid-sentence" (under "New ideas"; close to Join lines, `v0.8.0`, which joins the two halves of one person's phrase in the window, while the end of a phrase under another person stays here), and the check on call recordings with the prompt fix it may call for ("Dictionary look: left open"). "Whisper's inventions on near-silence" moved to Next item 3 (the author, 2026-12-16).
9. **Quiet start from the menu bar** ("Start from the 🎙 menu without the window" under "New ideas"), with one name lookup for the menu's Start and the call panel ("Structure" under "Call offer: left open").
10. **Google Meet in Canary, Safari, Firefox and Opera**, not Chrome Beta ("Google Meet in other browsers" under "New ideas"), with one list of browsers, and a browser with no Meet tab no longer looked at every 10 s ("Call offer: left open"), and Slack in a browser ("Slack calls" under "New ideas"; the author, 2026-12-11), with browsers switched on or off in Settings (the author, 2026-12-11), and one rules file per call app (the author, 2026-12-11).
11. **A language for the next meeting only** ("A main language, and another for one meeting" under "New ideas"): after that meeting Shepit goes back to the main language.
12. **Engines and models: who uses what, what's missing**: "Engines and models: whose model is whose" and "Models: what is chosen, and whether it can work" (under "New ideas").
13. **Dictations: lighter search**: the search's reads ("Search" and "A search's read holds the file" under "Dictations look: left open"). AppKit's table warning and the section's small bugs moved to Next item 3 (the author, 2026-12-16).
14. **Better speaker recognition: by app, then other models** ("Recognising people better" under "New ideas"), with "Lines speaker detection could not place" (under "New ideas") and "One voice split into two `Person N`" ("Voices: left open").
15. **Your own comments in the transcript** ("My comments in the transcript" under "New ideas").
16. **One style of hover hints, clearer panel buttons**: "Hints on hover, one kind across Shepit" and the labels of "Interface improvements" (under "New ideas"), and "Clearer colours for the call panels' buttons" (under "Minor ideas").
17. **Search and groups in People** ("Finding people when there are many" under "New ideas").
18. **Check day on real calls**: Import names I4–I6 ("Import names: left open"), L3 ("Meetings: left open"), T1–T6 ("Transcript format: left open"), R6–R8 ("Settings review: left open") and how Meet Caption Saver names the author's own speech ("Meet import names: left open").
19. **Screen sharing in the meeting note** ("Screen sharing in the note" under "New ideas").
20. **App Store build** ("A build colleagues can install" under "New ideas"; the author, 2026-12-09: in the Mac App Store). To find out: what the App Store's sandbox allows of what Shepit needs (Accessibility to paste and to read call windows, global hotkeys, System Audio Recording), and the Apple Developer account it takes.
21. **"How you speak" module** ("How you speak: a module of its own" under "New ideas").
22. **Hide sensitive data on screen** (under "New ideas"; the author, 2026-12-15).
23. **Russian on mixed calls** (under "New ideas"; the author, 2026-12-15).
24. **When each person spoke** (under "New ideas"; the author, 2026-12-15).

Later, in the author's order: a new name for Shepit, a name for a Zoom call, auto language mixing Ukrainian and English, Telegram calls (low priority, the author 2026-12-04). Everything else on the page is not sorted yet.

Done lately:
- **Meeting page: steady edits, voices again, private data** (Next item 0; the author, 2026-12-09: the first to fix). Spec `docs/features/specs/2026-12-09-meeting-page-design.md` (approved by the author on 2026-12-09), plan `docs/features/plans/2026-12-09-meeting-page.md`. Built on branch `meeting-page` (2026-12-10), version 0.10.0: a line given, deleted or renamed keeps its place on screen; a new person is highlighted; Recognise voices again in a meeting's ⋯ menu, which says who it named or why nobody; word shares count every stored line; Rename, Add notes…, Copy, a meeting's reads and People's list off the main thread; the data folder 0700 and the databases, Shepit's files and new notes 0600; Enter in a person's name field leaves the field (the author's remark at the gate). Left: "Meeting page: left open" below. Merged into `main` on 2026-12-11 as release `v0.10.0`.
- The Dictionary section's look, and whether the dictionary serves meetings ("The dictionary: a new look, and meetings too?" under "New ideas"; the author, 2026-12-03). Thought through with the author on 2026-12-04: one part on branch `dictionary-look`; direction A, three rounded groups; a switch in Settings → Meetings for the dictionary and style prompt, on by default; the author's own drop phrases no longer apply to meetings. Spec `docs/features/specs/2026-12-04-dictionary-look-design.md` (approved by the author on 2026-12-04). Built on branch `dictionary-look` (2026-12-07): headings that say where each group works ("Dictation and meetings" over Terms and Replace, "Dictation only" over Drop, an orange "Off for meetings" tag with the switch off), each group's engines and whether it works before or after recognition, a replace rule edited in its row with Save, the built-in drop phrases no longer shown (they still work); the switch "Use the dictionary and style prompt" in Settings → Meetings (`meetingDictionary`), and the author's drop phrases no longer reach meetings. Y1–Y8 passed. Plan `docs/features/plans/2026-12-04-dictionary-look.md`; left: "Dictionary look: left open" below. Merged into `main` on 2026-12-09 as release `v0.9.0`.
- **The transcript's time, names that get corrected, and paragraphs** (the author, 2026-12-03: "I put this at one of the highest priorities"). Three ideas on the meeting note, to be thought through together before a spec: a setting for the time on each line (the clock, the time from the meeting's start, both, or none); Import names that also checks the names already set; and joining one person's consecutive lines into a paragraph. Full write-up: "The transcript: time, corrections and paragraphs" under "New ideas". Thought through with the author on 2026-12-03: one part on branch `transcript-format`, the time first; paragraphs only in the window (the note and the database stay as they are); Import names offers name corrections and merges of whole people. Spec `docs/features/specs/2026-12-03-transcript-format-design.md` (approved by the author on 2026-12-03). Built on branch `transcript-format` (2026-12-04): Time on each line (the clock, from the start, or both), Join lines in the window, and Import names that offers corrections and merges of named people; T7–T12 and I15–I17 passed, T1–T6 put off. Merged into `main` on 2026-12-04 as release `v0.8.0`. Plan `docs/features/plans/2026-12-03-transcript-format.md`; left: "Transcript format: left open" below.
- **A new look for dictation** (the author, 2026-11-30: as soon as possible). Dictation is Shepit's oldest part and looks it.
   - The panel is merged into `main` on 2026-12-02 as release `v0.5.0` (branch `dictation-look`): a card on the system material with the menu bar's rhombus as its meter, and a Minimal style, a capsule with the rhombus and the time. Spec `docs/features/specs/2026-12-01-dictation-look-design.md`, plan `docs/features/plans/2026-12-01-dictation-look.md`; left: "Dictation look: left open" below.
   - The Dictations section, as a part of its own (the author, 2026-12-01), built on branch `dictations-look` (2026-12-03): days as rounded groups with their counts, each app's icon, Copy and Delete as icons, a search that steps through its finds, and a new dictation taken without a read; Meetings' list gets Today and Yesterday. Merged into `main` on 2026-12-03 as release `v0.6.0`. Spec `docs/features/specs/2026-12-03-dictations-look-design.md`, plan `docs/features/plans/2026-12-03-dictations-look.md`; left: "Dictations look: left open" below.
- **Import names from a Google Meet transcript** (the author, 2026-12-03: top priority after the Dictations section). The author has a Meet transcript saved from Chrome and the same meeting recorded in Shepit. Only the file's reader is new: the lining up by time, the Import names sheet and applying the names are the `.vtt` part's. What decides its size is whether the file has a time on every line, or only now and then; look at the sample first (its layout only, in counts and short fragments). Import names that also checks names already set (item 5) uses the same sheet. The sample (2026-12-03, saved by the Chrome extension Meet Caption Saver) has a time on every line, and the `.vtt` part's lining up found it as it is. Built on branch `meet-import-names` (2026-12-03): Import names… reads a Meet Caption Saver `.txt` as well as a `.vtt`; I11–I13 passed with the author's sample. Merged into `main` on 2026-12-03 as release `v0.7.0`. Spec `docs/features/specs/2026-12-03-meet-import-names-design.md`, plan `docs/features/plans/2026-12-03-meet-import-names.md`; left: "Meet import names: left open" below.

The query plans of every database (item 13 below) are merged into `main` on 2026-11-25 as release `v0.4.1`. The app icon (built on branch `icon-and-name`, 2026-11-26: H1, the menu bar's rhombus in convex bars, black to red, on linen, and the rhombus in the menu bar in every state instead of emoji) is merged on 2026-11-30 as release `v0.4.2`; spec `docs/features/specs/2026-11-25-icon-and-name-design.md`, plan `docs/features/plans/2026-11-26-icon.md`. The name is set aside: see "The name" under "Set aside". Left: the list under "Icon and name: left open" below.

## Planned, in this order

Build order agreed on 2026-11-11; items 8–13 ordered with the author on 2026-11-20, item 9 put first on 2026-11-21:

1. **Visual style with mockups**: done, `docs/features/specs/2026-11-11-visual-style/`.
2. **Offer to record when a call starts**: built on branch `call-offer`; manual checks C1–C10 and the three end-of-branch reviews are done (2026-11-13). Merged into `main` on 2026-11-13. Left: the list under "Call offer: left open" below.
3. **Window shell** with Home and Settings: built on branch `window-shell`; the three end-of-branch reviews are done and their findings fixed. Merged into `main` on 2026-11-14. Left: the list under "Window shell: left open" below.
4. **Meetings**: the database, names, merging people, giving a line to another person. Built on branch `meetings`; the three end-of-branch reviews are done and their findings fixed. Merged into `main` on 2026-11-16. Left: the list under "Meetings: left open" below.
5. **Dictations and Dictionary**: `dictations.sqlite` with the app of each dictation instead of `history.log`, the Dictations section with a period menu, the Dictionary section as in mockup 5, one `databasesFolder` setting. Built on branch `dictations-dictionary`; the three end-of-branch reviews are done and the author's picks fixed. Merged into `main` on 2026-11-17. Left: the list under "Dictations and Dictionary: left open" below.
6. **Statistics** with the new numbers: the period menu shared with Dictations plus Custom…, the Overview, Dictation and Meetings views, the meeting's call app in `stats.sqlite`. Built on branch `statistics`; the three end-of-branch reviews are done and their findings fixed. Merged into `main` on 2026-11-17. Left: the list under "Statistics: left open" below.
7. **Voices**: voice samples in `meetings.sqlite`, prints that follow the author's corrections, recognition when a transcript is ready, and the People section (rename and merge across meetings, Delete voice, May also be in, who talked how much, your voice from the microphone). Built on branch `voices`; the three end-of-branch reviews are done and the author's picks fixed (2026-11-19). Merged into `main` on 2026-11-20. Left: the list under "Voices: left open" below.
8. **Import names** from a transcript: Teams and Zoom `.vtt` in this part (spec `docs/features/specs/2026-11-20-import-names-design.md`), Teams `.docx` and the Meet `.txt` format later. Built on branch `import-names`; the three end-of-branch reviews are done and the author's picks fixed (2026-11-20). Merged into `main` on 2026-11-21 as release `v0.2.0`. Left: the list under "Import names: left open" below.
9. **Version and About Shepit** (the author, 2026-11-21: next, before everything else below): see "Version and About Shepit" under "New ideas". Done on branch `import-names`, merged on 2026-11-21: version 0.2.0, the build's commit, About Shepit, and a workflow that makes the tag and release when a merge raises the version (it made `v0.2.0`). The check for new versions is set aside (the author, 2026-11-22): see "Security and housekeeping" under "Set aside".
10. **Every setting reviewed** with the author, with automatic start per app, rules by meeting name, what each engine is for and the voice numbers: see "Every setting reviewed" under "New ideas". Built on branch `settings-review` (2026-11-23), version 0.4.0: seven Settings pages, Home as a status page, the 🎙 menu in groups, Auto · Offer · Off per call app with rules by meeting name, every model in Engines and models, one period menu, and the same controls everywhere. Spec `docs/features/specs/2026-11-23-settings-review-design.md`, plan `docs/features/plans/2026-11-23-settings-review.md`. Merged into `main` on 2026-11-24 as release `v0.4.0`. Left: the list under "Settings review: left open" below.
11. **L3 again** with the author (Cancel on the merge question): see "Meetings: left open".
12. **Fix: no call offer for Google Meet in Chrome** (found by the author on 2026-11-17): see the last item under "Call offer: left open". Task 9 of the settings review, on a real Meet call with the author. Done on branch `settings-review` (2026-11-23).
13. **Every database query on an index, every index used** (the author, 2026-11-17): see the item under "New ideas".
    - `stats.sqlite` was checked in the Statistics part.
    - `meetings.sqlite` and `dictations.sqlite` are checked on branch `query-plans` (2026-11-24). Spec `docs/features/specs/2026-11-24-query-plans-design.md`, plan `docs/features/plans/2026-11-24-query-plans.md`. Merged into `main` on 2026-11-25 as release `v0.4.1`.
      - `meetings.sqlite` version 3 adds indexes on `meetings (start)` and `people (person)`.
      - The fill of old meetings' words goes, with its scan of every line.
      - May also be in and the forgetting of old voices are read off the main thread.
      - A transaction takes the write lock first.
      - `dictations.sqlite` needed nothing, and no index was unused.
    - Left: the list under "Query plans: left open" below.
14. **Back and forward in the window** (the author, 2026-11-20; on 2026-11-22: now, before items 10–13), with a sidebar that collapses to its icons (asked on 2026-11-22 while trying it). Built on branch `back-forward` (2026-11-22), version 0.3.0. Merged into `main` on 2026-11-22 as release `v0.3.0`. The spec is `docs/features/specs/2026-11-22-back-forward-design.md`. Left: the list under "Back and forward: left open" below.

Each gets its own spec and plan.

### Call offer: left open (2026-11-13)

Found by the reviews of the branch and not changed; none blocks the merge except the first, which needs a check on a call.

- **Mute in Zoom and Meet (check before relying on it).** A call's end is the app releasing the microphone for 3 s. If Zoom or Meet releases it while the author is muted, the transcript stops mid-call. Teams keeps it (a 32-minute call, 2026-11-13). Check: start a transcript, mute for 30 s, see whether "Call ended" appears. Teams checked this way by the author on 2026-11-13 (a 63-second call, no stop while muted, the note has no pre-join name), Zoom on 2026-11-23 (a 73-second call, muted and unmuted, no stop). The author's second call that night was a Teams meeting (68 s, no stop either), and the store, the note and `stats.sqlite` all say Teams. Meet on 2026-11-23 in Chrome (Task 9 of the settings review): Chrome kept the microphone from the offer until the author left, muted or not.
- Arc, Edge and Brave: their helper bundle IDs were never probed (`Shepit call-watch` during a Meet call shows them); the match is a case-sensitive prefix. Now part of "Google Meet in other browsers" under "New ideas" (Next item 10).
- A browser holding the microphone with no Meet tab is looked at every 10 s for as long as it holds it.
- The Teams pre-join title is ignored in English only ("Meeting join"). Now in "Known bugs, fixed together" (Next item 3).
- Removing an empty call transcript leaves a folder that was created for it (`meetingFileName` with folders). Now in "Known bugs, fixed together" (Next item 3).
- "Transcript ready" and "Call ended" panels also show with `callOffer` off. Now in "Known bugs, fixed together" (Next item 3).
- Whether the panel's buttons take a click while a dialog is open was not tried (its countdown runs).
- Speech in the first seconds after Start on a pre-join screen: one test note had only the line said after Cancel; not looked into. Now in "Known bugs, fixed together" (Next item 3).
- Structure: the call app is now a `CallApp` from window detection to the session (Meetings part, 2026-11-15); `Settings.callApps` keeps strings, there are still two browser lists, and the menu's Start and the panel each have their own name lookup.
- ~~**No offer for Google Meet in Chrome (to fix).**~~ Done on branch `settings-review` (2026-11-23): On 2026-11-23, on a Meet call in Chrome with the author: Chrome's helper (`com.google.Chrome.helper`) took the microphone, the offer came with the call's name and Start worked; Chrome kept the microphone while the author was muted. Two things were found and fixed (7577aac): the first panel was drawn in pieces, the card growing from the top left (the countdown bar's animation took in the card's first layout, drawn after the panel was on screen), which may be why the offers went unseen; and Chrome now puts its tab strip at depth 7, below the depth-6 limit of the look for tab titles, so a Meet tab behind another tab was not found. The author, 2026-11-17: during a Meet call in Google Chrome the panel with Start never appears, so nothing starts. C1 passed in Chrome on 2026-11-12, so something changed since (Chrome, its helper's bundle ID, the tab title, or Shepit). Start with `Shepit call-watch` during a Meet call in Chrome: does it see Chrome holding the microphone, and which name does it find?
- **No name for a Zoom call (put off).** The author, 2026-11-23: a Zoom call got no name, while Teams and Meet find theirs. Zoom shows no topic in its windows or menus (probed in November), so Shepit names a Zoom call only when it repeats at a time it was named before, and the panel says "Zoom call". `meeting-names.json` has no Zoom entry yet, so no Zoom call gets a name today. Put off by the author on 2026-11-23: Zoom isn't in use now. Ways to fix it: the event running now in macOS Calendar ("Meeting names from calendars" under "Set aside"), or a new probe with `Shepit call-watch` during a Zoom call, in case a newer Zoom shows the topic.

### Window shell: left open (2026-11-14)

Not blockers; the reviews of the branch found them and they were left as they are.

- Manual checks W1–W10 were not done one by one; the author clicked through the window on the installed app (2026-11-14) and it worked. Not seen on screen: the shortcut recorder ending when the window closes, ⌘Q with no window, Home's Start after "Not this call" and with call offers off, the banner's Open dictionary file.
- `Shepit panel-test` does not read `settings.json`, so its panel always follows the macOS theme (W9 can't show the theme there).
- ~~`examples/settings.json` has `theme` and `accentColor` but not `meetingHotkey`~~: done in the settings review (2026-11-23).
- ~~The test that every settings key is in exactly one Settings section only checks "at most one"~~: done in the settings review (2026-11-23).
- Structure, for the next parts (the first two done in the settings review, 2026-11-23: Home has no engine pickers, so only `SettingsModel.setEngine` writes `engines`, and the job titles are `EngineTask.title`): ~~the `engines` object is written in two places~~; ~~the job titles and hints are in `HomeModel` and `EnginesSection`, and differ~~; engine names are in three switches; the warnings list is in both `HomeModel` and `MenuModel`; `AppHost.Lookups` repeats six `AppSnapshot` fields; `Placeholder` has a separate optional button title and action; Settings → Dictation lists microphones from its own CoreAudio query in `body`, not from the lookups.
- ~~Home greys out Mode, Language, Microphone and the engine pickers while their job runs, but the same keys stay editable in Settings~~: Home has no settings since the settings review (2026-11-23).
- A minimized window shows its old Home for up to 2 s after it comes back. Now in "Known bugs, fixed together" (Next item 3).

### Meetings: left open (2026-11-16)

Found by the reviews of the branch and by the author's checks, and left as they are.

- Manual checks: L1, L2, L11 and L12 pass (2026-11-16). L3 found the Cancel bug, fixed in commit 8211d5d, to look at again. L4–L10 the author will check in use. Not seen on screen: the name list opening while typing, Escape on it, the warning when a finished transcript can't be listed.
- Notes edited by other tools: a `title` written as a multi-line YAML block, YAML escapes other than `\"` and `\\`, and a UTF-8 BOM before the front matter are not read as Shepit writes them. Now in "Known bugs, fixed together" (Next item 3).
- ~~A change to people or lines reads and writes the note on the main thread (opening a meeting reads it off the main thread).~~ Rename and Add notes… read their notes off the main thread first since branch `meeting-page` (2026-12-10), as the other changes do; the change itself still writes on the main thread, in its transaction. Locate note… reads no note. A note in iCloud Drive that macOS offloaded would hold the window, and dictation hotkeys, while it downloads. (People's changes read their notes off the main thread first since the Voices part, and Meetings' since the review of 2026-11-19; Rename, Add notes… and Locate note… still don't.)
- Locate note… compares paths as written: the same note picked through a symlink or another letter case reaches the store, which refuses it with SQLite's own message. Now in "Known bugs, fixed together" (Next item 3).
- ~~Word shares count only entries paired with the store: a second edited in Obsidian drops out of every share.~~ Every stored line counts once since branch `meeting-page` (2026-12-10).
- `MeetingStore.add` uses `INSERT OR IGNORE`, so any constraint failure would read as "already listed". Now in "Known bugs, fixed together" (Next item 3).
- The question alert may answer twice (Cancel from the binding, then the button); harmless today.

### Dictations and Dictionary: left open (2026-11-17)

Found by the reviews of the branch and not changed: the author fixed points 1–4 of the thermo-nuclear review and went on.

- Manual checks: D3 passes (2026-11-16, a test home with 5000 entries); D1, D2 and D4–D9 not checked one by one yet.
- ~~A new dictation, with the window open on Dictations, reloads every loaded entry~~ Done on branch `dictations-look` (2026-12-03): the section takes a new or deleted entry without a read, and a section not on screen reads when it is shown again. Before: a new dictation, with the window open on Dictations, reloaded every loaded entry and rebuilds every line before the text is pasted: with All history scrolled to 5000 entries that delays the paste. Each next page also rebuilds the lines of every loaded entry. Reading only the newer entries, or reloading after the paste, would keep a dictation at one INSERT.
- "Today" and "Yesterday", and a period's start, were fixed when the list was built: a window left open over midnight showed them stale until the next change. (Fixed in the Statistics part, 2026-11-17: past midnight the open section reads its period again.)
- Dictionary section: ~~a replace row saves on Enter or when its focus leaves; switching section or closing the window with an edit in a field may drop it~~ (done on branch `dictionary-look`, 2026-12-07: a rule is edited in its row with Save; a row left open is dropped when the section is left and kept when the window is closed). Terms are identified by their text, so a hand-edited file with a term twice gives one id to two chips and × removes both. Text dragged in from another app that equals a term moves that term. These two are now in "Known bugs, fixed together" (Next item 3). ~~A chip's × is only transparent until hover, so Full Keyboard Access can reach and press it unseen~~ (done on branch `dictionary-look`: the × also shows on keyboard focus).
- A drag right after a hand edit of `dictionary.json` no longer loses the edit (fixed with point 2 of the review).
- `history.log` from older versions is no longer read, pruned or deleted by Clear history…: its dictations stay on disk until the user deletes the file (the README says it can be deleted). Clear history… could delete it too. Now in "Known bugs, fixed together" (Next item 3).
- Structure, from the thermo-nuclear review (points 5–10, not done): `addToDictionary(readSelection:)` is a boolean mode (the caller could read the selection); `FolderRow` takes the key, the key path and a URL closure for one setting; terms and drop phrases repeat the chip list code; `DictationStore.Entry` splits `AppRef` into two optionals and `appBundleID` is never read; `period`'s didSet empties `entries` to steer `reload()`'s limit. (Done in the Statistics part, 2026-11-17: `DateFormatter.english` has its own file; the sections' models are one `WindowSections`.)

### Statistics: left open (2026-11-17)

Found by the reviews of the branch and not changed: the author had all eight points of the thermo-nuclear review and all five of `/code-review` fixed; `/security-review` found nothing.

- Manual checks: the author looked at the views on the installed app while they were built; S1–S8 not checked one by one yet.
- The previous period's call offers are read with the rest but not used: the Call offers table has no change against the previous period (`/code-review` of Task 4).
- Words per saved person (style spec §5.6) needs voice prints: part 7 (Voices). Decided in the voices spec (§3): Statistics → Meetings stays as it is; who talked how much is in People.
- Statistics → Meetings counts only what `stats.sqlite` recorded: notes added with Add notes… aren't in it, and meetings from before this part have no call app (Unknown in By app).

### Voices: left open (2026-11-19)

Found by the reviews of the branch and not changed: the author had all eight picked points of the thermo-nuclear review and all ten of `/code-review` fixed (one only in the README, one not a bug); `/security-review` found nothing.

- **Checks with real calls.** V2, V4–V7, V9 and V10 passed on 2026-11-20, V3 except the panel's count; V9 had nothing to merge (on speakers the author's voice didn't come back through the Teams call), so the merge of a recognised You is covered by tests only. The author left V1, V8 and the panel's count for everyday use.
- ~~**How much of the microphone.**~~ Settled with the author (2026-11-19): 10 minutes stay. On the call of 15:59 the author spoke 68 s in 25 lines and every line got a sample; their microphone voice was 0.9 alike across two meetings. Before: `micVoiceSeconds` is 600 (10 minutes of your speech) for now: Stop gets slower by the speaker detection of that audio (8.5 s for 5 minutes and 16.3 s for 10 on synthetic speech). Until 2026-11-19 it was the meeting's first 10 minutes: on the call of that day the author first spoke 17 minutes in, and no sample of theirs was kept. Now mic.wav keeps the whole microphone and detection hears only the author's lines. After the author's next real meeting with Remember voices on: count the microphone samples (read-only, numbers only) and settle the minutes with the author.
- ~~**Threshold, margin, mean or nearest.**~~ Settled with the author (2026-11-19), `voices-check` on 918 samples of 12 people, 4 of them in two meetings or more: a known person's voice was 0.78-0.95 like their print, no other print came closer than 0.55, and a voice with no print elsewhere was at most 0.55 like anyone. The threshold is 0.7 (0.8 missed a third of them), the margin 0.1 and 3 samples stay, and the mean stays: the nearest sample did no better than the mean at a lower threshold and needs every sample, so `Voices.Match` is gone. Your voice is now only your lines from the microphone: the 39 call lines given to you on 2026-11-18 were 0.14 alike your microphone and blurred your print (0.63-0.69 like your own meetings). Check again with `voices-check` as meetings add up (the author, from 2026-11-20); now step 1 of "Recognising people better" (Next item 14). Before: recognition used the mean of a print, 0.8 and 0.1, and needs 3 samples. The author's store had 200 samples of 2 people and nobody in two meetings (2026-11-18), too few to settle them. Run `Shepit voices-check` after the meetings of the checks; then remove the losing match mode from `Voices.Match`, which only `voices-check` uses now (thermo-nuclear point 4).
- **Stop runs the two speaker detections one after the other** (call, then microphone). Running them side by side would shorten Stop, at the cost of memory; measure on a real meeting first (thermo-nuclear point 9, not picked).
- **The SQLite journal.** `secure_delete` overwrites deleted samples in `meetings.sqlite` itself, but the rollback journal held copies of the pages until it was deleted, and its blocks stay on disk until reused; so do Time Machine's local snapshots. An app can't overwrite them; FileVault encrypts them. The README says so. The same holds for deleted dictations in `dictations.sqlite`. `journal_mode = MEMORY` would keep the copies off disk at the cost of a damaged file after a crash mid-write.
- **One voice split into two `Person N`.** A print names at most one key per meeting, so when speaker detection splits a voice in two (the author's echo as Person 1 and Person 4), only the closer one is named.
- **Narrow window.** At the narrowest window long names in the People list are cut short, and the sidebar's "Meetings" can break as "Meet-ings". Now in "Known bugs, fixed together" (Next item 3).
- **Notes and labels** (from `/code-review` of Task 1): a label that is a name shows the person's spelling, which can differ from the note's header ("[olena]" shown as "ОЛЕНА"); clearing the name field of a person added from a note's label unlinks them, but the row still shows the label, so the field seems to do nothing; `personID` folds every person's name through `name_key` on each lookup (a full scan; fine at today's sizes). The two label bugs are now in "Known bugs, fixed together" (Next item 3), no longer under "Later".
- **Store and structure** (from `/code-review` of Tasks 3 and 5): `MeetingStore.merge` and `rename` don't refuse You as the source (only the view hides the controls); `PeopleModel` uses `MeetingsModel.Notice` for its alerts (a shared notice next to `WindowSections` would serve both); a failed change in Meetings shows the note's path twice (in the title and in the reason); the order of listing, recognition and the empty-note decision in `AppHost`'s `onFinished` has no test; nor has putting notes back when that fails (`NotesNotPutBack`), which a test can't cause without a hook in the middle of `change`. Merge and rename not refusing You, and the path shown twice, are now in "Known bugs, fixed together" (Next item 3).
- **Two people with one name** (Keep both) differ in People and in Merge into only by their meetings line ("6 meetings · last 10 Nov"); typing that name in a meeting goes to the one with the latest meeting. A way to pick between them in the name field is for a later part.

### Import names: left open (2026-11-20)

Found by the reviews of the branch and not changed: the author had all five points of the thermo-nuclear review and all six of `/code-review` fixed (one not a bug); `/security-review` found nothing.

- **Checks with real files.** I1 and I9 passed on 2026-11-20 ("everything works"), I2, I8 and I10 on 2026-11-21; I4 and I5 are open, I6 waits for names on the 29 Oct meeting. I3 (Zoom's `.cc.vtt`) and I7 (a Zoom call with its `.vtt`; the store has none yet) are put off for long (the author, 2026-11-22): "Need to test later" in `docs/manual-test-checklist.md`.
- **Teams `.docx`**: a later part. ~~**The Meet `.txt` format**~~: done on branch `meet-import-names` (2026-12-03), from the author's sample: see "Meet import names: left open".
- **The numbers were settled on two meetings** (spec §11): lines up when every shift more than a minute away scores below 90% of the best; a match at 50% and 5 s. A transcript of 5 minutes or less may be refused. Look again if real files disagree.
- **A meeting under a minute** accepts any file: no shift lies a minute away from the best. Now in "Known bugs, fixed together" (Next item 3).
- **Whole seconds:** a cue or line counts every second it touches, so a 0.2-s "Yes." across a second boundary counts as 2 s. This is the method checked on the author's files.
- **Another time zone:** a line's time is read from the note in today's time zone, so a meeting recorded in another time zone (travel) shows "the file starts …" off by the difference; the matches are right, since the shift takes it up. A change of summer time is fine: each date gets its own offset. Now in "Known bugs, fixed together" (Next item 3).
- **Tests:** the alignment tests build 30-minute meetings and add about 2.5 s to `make test`.
- **The name** stays Import names… with a hint on hover (the author, 2026-11-20: the name alone didn't say where the names come from).

### Back and forward: left open (2026-11-22)

- **Checks with the author:**
  - B1–B4, B10 and B13 passed on 2026-11-22;
  - B3 in a name field wasn't confirmed on its own;
  - B5–B9, B11 and B12 are open.
- **Back to a person reads twice:** their talk and suggestions are read when the person is chosen, and again when People appears (from the review of Task 2; skipped).
- **What the arrows show:**
  - They ask the store whether a step's meeting or person still exists, with single-row reads, when they are drawn.
  - They aren't redrawn when the store changes under them, for example after an edit in Meetings. Until the next change of place, an arrow can name a step that a click then skips. Now in "Known bugs, fixed together" (Next item 3).
- **The collapsed column** is the same list as the sidebar, with icons only, beside the section; macOS's own sidebar returns when it is opened.
- **The arrows' place:** they sit next to the sidebar button. With the full sidebar shown, that is right of the sidebar, left of the section's name. The author kept it (B13).
- **Tests:** each `UserDefaults` suite the tests make is emptied but leaves a 42-byte file in `~/Library/Preferences`. The older model tests leave theirs full. Now in "Known bugs, fixed together" (Next item 3).

### Settings review: left open (2026-11-23)

- **Checks with real calls:** R6 (Teams: Offer, a rule's Off, a rule's Auto) and R7 (Zoom set to Off) need calls; R8 needs a copy of a 0.3.0 `settings.json` read by a test build. R1–R5 and R9–R11 passed on 2026-11-23.
- **The old call keys** `callOffer`, `callAutoStart` and `callApps` are still read while `callModes` is missing, and validated. They can go in a later version, once no file of the author's has them.
- **Zoom rules** match only a name Shepit remembers for a repeating meeting, since Zoom shows no topic ("No name for a Zoom call" above).
- **Dragging rules** doesn't work in a grouped `Form` (`.onMove` needs a `List`); each rule has ↑ and ↓ instead (the author, 2026-11-23).
- **People's period menu** sits beside Who talked how much, not in a top bar: the period is the chosen person's, and People's bar is Remember voices.
- **Font size and Bars** stay − + steppers: small ranges tuned by eye (the author's pick, 2026-11-23). Every other number is a menu; a value from the file that isn't in the menu is listed too.
- **Text fields outside Settings** (~~the Dictionary's replace rules~~, which have Save since branch `dictionary-look`, 2026-12-07; a meeting's people) still save on Enter or when the field is left, not with Save; the author's rule was for Settings. To look at with the author.
- **The Add word dialog** is English now; its hint keeps a Cyrillic example ("джира = Jira"), since the mishearing is Ukrainian.

### Query plans: left open (2026-11-24)

- **`keys(of:in:)`** now picks `people_person`. For You, it reads one row per meeting instead of the meeting's few. That is under 1 ms after a year (spec §10).
- ~~**People's list (`summaries`, 33 ms after a year)** and one meeting's reads stay on the main thread.~~ Both off the main thread since branch `meeting-page` (2026-12-10).
- **No index on `lines (meeting, current)`** (the author, 2026-11-24). It would take People's list from 32 to 26 ms after a year, and May also be in from 69 to 46 ms.
- **A main-thread write still waits for a long read on another connection** (the prints, May also be in): the file keeps the rollback journal, where a commit waits for every reader. It happens only when the two meet, where before the read itself ran on the main thread.
- **Tests:**
  - The plan tests copy the SQL of `meetings(limit:)` and `meetings(of:)`; a changed query is checked in its task's review.
  - May also be in's `store.version` check has no test: in a test the read starts only after the test's own write.
- **May also be in appears a moment after a person is chosen** (about 70 ms after a year), where it used to show at once when the prints were read. Assigning the same person again (back and forward) reads it again.
- **Every open of a connection takes the write lock for a moment.** The schema's `INSERT INTO schema_version … WHERE NOT EXISTS` does this even when it inserts nothing. A background read (the prints, May also be in) that opens while a main-thread change holds the lock for more than 5 s fails. That can happen when a note in iCloud is slow, and the read then shows nothing until the next reload. This was already true for the prints. A `SELECT` before the `INSERT` would make an open of a current file read-only (end-of-branch review, 2026-11-24). Now in "Known bugs, fixed together" (Next item 3).
- **A failed `COMMIT`** after `change` rewrote the notes doesn't put the notes back: only a throw from the body does. It needs a reader to hold the file for more than 5 s. Now in "Known bugs, fixed together" (Next item 3).

### Icon and name: left open (2026-11-26)

- **The rename** (spec §4), set aside with the name. A new name changes `CFBundleName`, the README and the window's texts, and perhaps the bundle id; a new bundle id means granting Accessibility, Microphone and System Audio Recording again.
- **SPT's letter logo** (spec §7, drawings round 4), set aside with the name.
- **G6:** the `.icns` on a Mac with macOS 14 or 15 (in "Need to test later" in the checklist).

### Dictation look: left open (2026-12-02)

- **The panel's opacity:** set aside (see "Set aside", Dictation).
- **An old `settings.json`** keeps its thirteen old look keys under `overlayStyle`. They are ignored, and Shepit doesn't remove them: a panel setting changed in Settings writes only its own key.

### Dictations look: left open (2026-12-03)

- **AppKit's warning** "Application performed a reentrant operation in its NSTableView delegate" shows a few times in a session of scrolling and searching: three in 14 minutes at the Task 5 gate, eleven at K9, with All history scrolled to its end (so likely as pages load while scrolling). A row's page read already waits for the table's update; the cause is not found and nothing was seen to go wrong. AppKit says the warning will become an assert. Now in "Known bugs, fixed together" (Next item 3).
- **Search** reads the whole period on every query, and a search typed over still reads to its end (a shortcut in `DictationStore.search`); make it cancellable if a history of tens of thousands makes it slow. Its connection runs the schema on open, a brief write lock.
- **A search's read holds the file** while it reads the period, so a dictation made meanwhile waits for it before its INSERT, and the paste with it (the end-of-branch code review). 5000 dictations read in about 10 ms of CPU; read in chunks, or give the search's connection a short busy timeout, if a long history makes it felt.
- **Clear history at the moment a search starts** can leave a new empty `dictations.sqlite`: the search found the file, then opened it after it was deleted (the end-of-branch security review). It holds no dictations. Now in "Known bugs, fixed together" (Next item 3).
- **An app not on this Mac** keeps the grey icon until Shepit restarts, even once it is installed (`AppIcons` remembers the miss). Now in "Known bugs, fixed together" (Next item 3).
- **A closed window** doesn't clear the search; leaving the section does. Now in "Known bugs, fixed together" (Next item 3). A period changed while searching also reads a page of the list under the results.
- **The first open** of the section reads its page twice (`onAppear` and `returned`); cheap, left as is.
- **A new dictation goes on top unsorted**, since dictations don't overlap; sort if imports come.
- **Manual checks K10 and K11** (Meetings on a Monday, the window open past midnight) are in everyday use.

### Meet import names: left open (2026-12-03)

- **The author's own speech in a Meet file.** The sample had none (the author didn't speak), so how Meet Caption Saver names it ("You" or the account's name) is not known. You is never renamed or merged, so a wrong name can't land on you; I14 checks it at a Meet call where the author speaks ("Need to test later").
- **A short Meet file may be refused.** Parts of 5–7 minutes of the sample scored 79–89% against the 90% limit, as the `.vtt` spec found for files of 5 minutes or less. The file's own clock could place it instead (set aside by the author, 2026-12-03: one way to line up); look again if real files get refused.
- **Other Meet layouts:** only Meet Caption Saver's `[HH:MM:SS] Name: text` is read; Google's own transcript (a Google Doc) or another extension gets "this file is neither" until a sample comes.
- **Any plain-text file can be picked.** The picker's `.txt` lets it show `.md` and other plain text; the reader refuses them, and a file over 10 MB is refused before it is read (the end-of-branch security review). Up to that size, a log with many lines or thousands of different "names" within 6 hours is slow to read and line up (tens of seconds, off the main thread, as a `.vtt` would be); refuse many speakers if it is ever seen. A "name" has no length limit, but the author sees it in the sheet before Apply names.
- **A `.vtt` whose `WEBVTT` isn't on its first line** now gets "this file is neither" instead of "This isn't a WebVTT transcript."

### Transcript format: left open (2026-12-04)

- **T1–T6, the time on each line, are put off** ("Need to test later"); T2 needs a call.
- **Obsidian still shows short lines.** Join lines is only the window's; paragraphs in the file are set aside ("Set aside → Meetings").
- **No "none" for the time:** the time in a header is the key that pairs it with its stored line.
- **⚠ lines keep the clock** whatever Time on each line says.
- **Converting a note between the times** needs a command of its own (the note's headers and the store's keys in one change); `meetings.start` keeps what it needs for meetings Shepit recorded, while Add notes… and crash recovery know only the front matter's minute.
- **A line typed in Obsidian as `[name] 12:30:45`** is now read as a header (the short shape); before, only the dated shape was. Lines Shepit writes are escaped.
- **Add notes… of a note with times from the start** counts from the front matter's minute, as a clock note's start already did.
- **A person named exactly as a speaker another person holds:** the holder's row shows the clash until the named person's merge is ticked, and the red caption doesn't point at the merge.
- **The name "Join lines"** stays; the author: "not a very nice name, but it explains more or less".

### Dictionary look: left open (2026-12-07)

- **The check on call recordings** (spec §10), from the proposals under "The dictionary: a new look, and meetings too?": a variant per part of the dictionary, meeting-shaped clips with hand-corrected references, near-silence, Ukrainian and English on Auto, three engines. Counts only.
- **The prompt while the switch is on** (spec §10): WhisperKit gives English parts the Ukrainian style sentence too, and Apple Speech splits the prompt on ", ", so the style sentence is glued to the first term. Fix after the check, if it shows a difference.
- **A rule takes away a capital letter.** A rule writes its word as given, so a sentence that starts with a caught word starts in lower case ("commit …"), in dictation as in meetings. Seen at Y6 (2026-12-07). Now in "Known bugs, fixed together" (Next item 3).
- **Y6 with the switch off** wasn't seen on the author's words: Whisper large-v3 wrote "commit", "release" and "deploy" in Latin itself, so no rule had anything to catch. `MeetingDictionary`'s tests cover off.
- **«Foo» and «foo» in a hand-edited file:** neither rule can be edited (`setRule` refuses the other as the same phrase), only deleted. Shepit lowercases keys on every write, so only a hand edit makes it. Now in "Known bugs, fixed together" (Next item 3).
- **A refused rule's error** stays under its row until the next Save, even once the field is fixed. Now in "Known bugs, fixed together" (Next item 3).
- **A long phrase is cut** in its chip or row with no hint that shows it whole. Now in "Known bugs, fixed together" (Next item 3).
- **A rule refused by a hand edit made in the last 2 s** (the end-of-branch code review): the row checks Save against the dictionary as last read, so a hand edit that just added the same heard phrase makes the write fail, and its reason shows at the top of the window instead of under the row, which stays open. Now in "Known bugs, fixed together" (Next item 3).
- **A line break in a hand-edited replace value** goes into the text as it is, so in a meeting note it could start what looks like another line (the end-of-branch security review). The window's field takes one line; only a hand edit of `dictionary.json` makes it, and meetings applied the rules before this part too. Now in "Known bugs, fixed together" (Next item 3).
- **Drop cuts only a last sentence** that starts with the phrase, after `.`, `!`, `?` or `…`; after a comma or mid-text it stays. As designed: it is for what the engine invents on silence.

### Meeting page: left open (2026-12-10)

- **A hang seen once** (Task 2's gate, debug build): the first try of E6 (a name typed, the page scrolled down, Enter) left the main thread in SwiftUI's `LazyLayoutViewCache.signalPrefetch()`, the transcript's `LazyVStack` placing its runs again without end and no frame changing, before the name was saved. Not seen again: the author's second try, scripted replays, a standalone copy of the layout, and the installed app's E1–E6. If it comes back: `sample` the process, and see whether the transcript's `onGeometryChange` per run or its zero-height marks are in the loop.
- **Checks put off** ("Meeting page" in the checklist's "Need to test later"): E7 on a meeting with a voice nobody named (none in the author's last 30 days; left for the people who use the release), E8's greyed item, E9's new note after the next meeting (`dictations.sqlite` is `-rw-------`, checked on 2026-12-10).
- **A declined pair is dropped after a print went to the closest key**: when two keys of one meeting both match a person and the closer one was declined for them, the other isn't named in its place. Rare, and on the safe side.
- **Recognise voices again's label** follows Remember voices when the menu is drawn again, not the moment it changes in Settings; a stale item does nothing.
- **People's list is empty for a moment** on its first appearance, until its read ends.
- **A new file under the data folder is `0644` for the moment** between its write and the `chmod` (`meeting-names.json`, failed audio, `active-meeting`), inside the `0700` data folder; a note is made `0600` from its first byte. A symlinked data folder's target is set `0700` at each launch.
- **People's list a moment old after Merge into** when another read of the list started meanwhile (the window became active): it corrects itself when that read ends.
- **Recognise voices again from a row's right-click** on a meeting that isn't open reads the open meeting's page again, harmlessly.

### New ideas (the author, 2026-11-15; not ordered yet)

- **Version and About Shepit** (the author, 2026-11-21; next to build, the highest priority). Shepit must show which version it is: an About Shepit item, perhaps in the 🎙 menu, with the version. The version is kept on GitHub too, so each installed build can be found there. Checking for a new version with a request to GitHub is in question: it would be the first network call that isn't a model download the user asked for ("Everything stays local" in `CLAUDE.md`), so at most a button that asks GitHub only when clicked; to decide with the author in the spec.
  - Done on branch `import-names` (2026-11-21, the author: 0.2.0): `Info.plist` says 0.2.0, `build-app.sh` writes the commit it builds as `CFBundleVersion`, and About Shepit (🎙 menu and app menu) shows macOS's About panel, "Version 0.2.0 (ff170a9)". Also (the author: "automatically when the pull request is merged"): `.github/workflows/release.yml` runs when a push to `main` changes `Info.plist`, and makes tag `v<version>` and the release "Shepit <version>" with `docs/releases/<version>.md`, or GitHub's generated notes; a version already released is skipped. Its first run, on the merge of `import-names` (2026-11-21), made tag `v0.2.0` on the merge commit and the release with `docs/releases/0.2.0.md`, marked latest. The check for new versions is set aside (the author, 2026-11-22): see "Security and housekeeping" under "Set aside". Before: `Info.plist` said `0.1.0` and never changed, and the repository had no tags.
  - How it could be done (for the spec): the version in one place (`CFBundleShortVersionString`, or a `VERSION` file that `build-app.sh` writes into it), and the commit (`git describe`) as `CFBundleVersion`, so a build tells which commit it is; About as macOS's standard About panel (`orderFrontStandardAboutPanel`: name, version, build), in the 🎙 menu and the app menu; on GitHub a tag such as `v0.2.0` on `main` after each merged part, perhaps a release with notes; a check would read `https://api.github.com/repos/ibatura/shepit/releases/latest` (public, no sign-in) and compare.

Done 2026-11-16: Open Shepit brings an open window to the front (W11); Reveal in Finder and Copy path in a meeting's menus (L14). Other dialogs (Add word, the meeting name, Quit during a meeting) still call `NSApp.activate()`, which macOS 26.4 refuses while another app is active; no trouble reported with them so far.

From a team call of 2026-11-13 (colleagues' questions, and how Shepit wrote that call: 283 entries), picked by the author on 2026-11-16:

- **Screen sharing in the note.** When someone shares a screen during a call, take screenshots, or at least mark in the note what was shown and when.
- **Automatic start per app.** Done on branch `settings-review` (2026-11-23): Auto, Offer or Off per app (`callModes`). "Start automatically" only for Teams, only for Zoom, and so on; today `callAutoStart` is one switch for every app, and `callApps` only picks where the panel appears. Asked for again by the author on 2026-11-16: for each of Teams, Zoom and Google Meet, choose whether a call starts a transcript on its own, offers one, or does nothing.
- **Rules by meeting name** (the author, 2026-11-16). Done on branch `settings-review` (2026-11-23): `callRules`, each an app, contains or is, a text and Auto, Offer or Off. A list of meeting names with what to do for each: offer instead of starting on its own, or do nothing at all. It needs a name when the call starts, so it works for Teams and Meet, not for Zoom, which shows no topic (`meeting-names.json` already remembers names of repeating meetings).
- **Statistics the colleagues asked about:** how many transcripts, how much you talked, who talked how much, the share of time in meetings, by app. Most of it is already in part 6 (Statistics); "who talked how much" by name needs part 7 (Voices).
- **A build colleagues can install.** They asked for a link to try Shepit. Today it is built from source and signed with a local certificate; a downloadable build they can install would need its own signing story. Since 2026-11-27 colleagues build it from GitHub themselves. The check for new versions stays set aside (the author, 2026-11-30): see "Security and housekeeping" under "Set aside".
- **Lines speaker detection could not place.** 23 call entries stayed `[Співрозмовники]` after Stop. Give them to the nearest voice, or show them in the window as an "Unknown" person that is easy to name. Part of "Interface improvements" below since 2026-11-30.
- **Whisper's inventions on near-silence.** 63 entries had one or two words, among them English "Thank you.", "Okay", "Super" in a Ukrainian call and a few "Дякую." under your own name. Widen the filler list, or drop very short entries the model was unsure of. Now in "Known bugs, fixed together" (Next item 3).
- **Entries cut mid-sentence.** The end of a phrase lands in the next entry, sometimes under another person. Join short neighbouring entries of one person, or cut phrases at better places.
- **The call panel should slide in finished.** Done on branch `settings-review` (2026-11-23, 7577aac): the panel is laid out before it is shown, slides in whole from beyond the screen's right edge (2026-11-24: the panel opens out leftwards from that edge with the card at its left, so the card never shows on a screen beside it), and only the countdown bar is animated. Before: the offer, stop and "Transcript ready" panels appear in pieces: the text and the card are drawn apart, and the card flies in from the top left before it lands in the top right. It should slide in from the right edge, already fully drawn. A likely cause: `CallPanel.show` orders the panel front at its old frame (`.zero` the first time) before SwiftUI has drawn the new state, and places it again on the next pass.
- **A new look for the dictation overlay**: merged on 2026-12-02 as release `v0.5.0`; see "Next".
- **What each engine is for** (the author, 2026-11-16). Done on branch `settings-review` (2026-11-23): Engines and models lists every model by kind with what it is for and what uses it. Settings → Engines and models lists engines and models without saying why there is more than one: the author's Mac has two whisper.cpp models on disk (`large-v3` and `large-v3-turbo`) and three tasks that can each pick any of them. Say in the window what each engine and model is good at (speed, accuracy, memory, languages), which one is recommended for which task, and when a model on disk is not used by anything and can be deleted.
- **Every setting reviewed** (the author, 2026-11-16). Done on branch `settings-review` (2026-11-23); the voice numbers stay in code (spec §2). Go through all of Settings with the author: is each setting still valid and still needed, is its text clear, can it be better. Drop what nobody uses, merge what overlaps, and fix the hints. The two items above (auto-start per app, rules by meeting name) and "What each engine is for" fit into this pass. Also to discuss (the author, 2026-11-19): whether the voice numbers, now only in code, become settings: the threshold 0.7 (`Voices.threshold`), the margin 0.1 (`Voices.margin`), 3 samples (`Voices.enough`), 10 minutes of your speech (`MeetingConfig.micVoiceSeconds`) and 30 days for unnamed voices (`AppHost.forgetOldVoices`). My advice was to keep them in code, settled with `voices-check`, or at most hidden `settings.json` keys with nothing in the window. A spec first, as for the window's other parts.
  - **The author's remarks while looking through Settings (2026-11-22)**, for the spec. What is on each page today is in brackets.
    - *Where things are.* Several pages hold what belongs to another:
      - **Models.** Engines and models picks and downloads the engines for Dictation, Live draft and Meetings. The voice detection and speaker detection models are only in Meetings → Transcript → Models, where they can be downloaded and nothing can be chosen. All models belong in one place.
      - **Language.** The dictation language is the first thing in General ("Language"), not in Dictation; the meeting language is in Meetings. Why is a dictation setting in General?
      - **Overlay.** It isn't clear what it is or what it is for (it is the dictation panel: recording, transcribing, the live draft). It belongs to dictation, so why a page of its own next to Dictation? And its look (position, font size, meter) is apart from Appearance.
      - **Meetings and Calls.** What is a meeting and what is a call, and why are they two pages that don't refer to each other? (Meetings: notes, the file name, blocking dictation, the language, recognition, the models. Calls: the offer, automatic start and stop, the apps.)
      - **History and privacy.** Whose history: dictations' or meetings'? Statistics is on that page too. (History: save history, Recent menu items, failed audio, Clear history…; then Statistics, Voices, Databases.)
      - **Appearance.** It is good, but only the theme and the accent colour: little. Why isn't the overlay's look here? What else could go here?
      - **Hotkeys** is more or less fine.
    - *Calls → Apps.* Teams, Zoom and Google Meet each have an on/off switch, and nothing says what on or off means (today: which apps the offer and automatic start watch). The author wants three choices for each app: start automatically, offer a transcript, or do nothing. This is "Automatic start per app" above. The page also needs a line on what it is for.
    - *Every page* should say in a line what it is for and what its settings change.
    - *The 🎙 menu* (the menu of the menu-bar icon) is unclear: it has Start meeting transcript, Copy last dictation, and then the models and Language. Is that Language for dictation or for meetings? The menu should keep one order: the meeting items together, the dictation items together, then the app's own items (Open Shepit, About Shepit, Settings…, Quit). Open Shepit and Settings… both open the window: is one of them a duplicate? The author asked how best to lay it out. (Today, top to bottom, "|" for a separator: the status line, "Ready — whisper.cpp large-v3-turbo"; while a transcript runs, "⏺ Recording · name · 12:34"; ⚠ lines for settings errors, the hotkey, Accessibility and the microphone | Open Shepit ⌘O | Start or Stop meeting transcript | Copy last dictation, Recent (the last 10 dictations, `historyMenuItems`), Add word… | Mode, Language, Dictation engine | About Shepit, Settings… ⌘,, Quit Shepit ⌘Q. Language is the dictation language (`language`); the meeting language is only in Settings → Meetings. Mode is how the dictation hotkey works: Toggle or Hold to talk. Open Shepit opens the window on the section it had last, Settings… on Settings. `MenuModel.build`.)
      - *Recommendations (not decided):*
        - Groups split by separators, in the author's order, each led by its state as a line that can't be clicked, so the state says which group it belongs to. Meeting: "No call", the call found ("Weekly sync · Teams") or "⏺ Recording · Weekly sync · 12:34", then Start or Stop meeting transcript. Dictation: "Ready — whisper.cpp large-v3-turbo", then Copy last dictation, Recent dictations ▸, Add word to dictionary…. macOS 14 has small grey section headers for menus (`NSMenuItem.sectionHeader`), and Shepit needs 14.2, so each group can be headed "Meeting" and "Dictation" with its state line under it.
        - The ⚠ lines stay first, above both groups: they are what needs doing, and each opens its fix, as today.
        - Each item says what it acts on: "Add word to dictionary…" for Add word…, "Recent dictations" for Recent. Start and Stop meeting transcript and Copy last dictation already do.
        - Mode, Language and Dictation engine leave the menu. They are settings that rarely change, and a menu-bar app's menu is for what is used often; the window has all three (Hotkeys, General, Engines and models). If the author switches the dictation language often, keep only that one, in the dictation group, as "Dictation language ▸", so it can't be taken for the meetings' language.
        - Settings… stays next to Open Shepit, in the last group: Open Shepit ⌘O, Settings… ⌘,, About Shepit, Quit Shepit ⌘Q. It isn't a duplicate: Open Shepit goes back to where the author was (Meetings, say), Settings… goes straight to Settings. And Settings… ⌘, is where every Mac app has it, so it is where people look. If one has to go, it is Settings…, since the sidebar reaches Settings in one more click.
    - *Home* repeats settings that live on other pages. The author keeps the transcript's state (the running meeting), the status, and the last dictations. In question, in the author's words: "Mode": not sure it is needed; Language: why here?; Dictation: it is chosen in Dictation; Microphone: it is in Dictation; Reload model and Reload settings: what for?; the "Download models…" link: it is clear where models are anyway; the model choice: it is in Engines and models. The author thinks most of these don't belong on Home, and asked how Home is best laid out. (Today, four groups. *Dictation*: Status, the status line; a warning row each for a hotkey problem, Accessibility (Allow…) and microphone access (Open System Settings); Mode, Language, Microphone; "Changes apply at once" with Reload settings and Reload model. *Engines: which model does which job*: a picker each for Dictation, Live draft and Meetings, and the Download models… link to Engines and models. *Meeting*: no call, a call found or a transcript running, with Start transcript or a red Stop. *Last dictations*: the last 10 with time, app and Copy, and All dictations. Reload settings reads `settings.json` and `dictionary.json` again after an edit by hand, since nothing watches the files; Reload model unloads the dictation and live draft models and loads them again. Errors in the two files show in a bar above every section, Home included. `HomeModel`, `HomeSection`.)
      - *Recommendations (not decided):* Home is a status page: what Shepit is doing now, what needs attention, and what happened last. Settings live only in Settings; Home links there only from a problem. Top to bottom:
        - *Needs attention*, only when something is wrong, each with one button that fixes it: the hotkey problem, Accessibility (Allow…), microphone access (Open System Settings), and a model that is chosen but not downloaded (Download…, which opens Engines and models). Today's warnings stay; the missing model is new: today it shows only as an error in the status, or in the meeting row's hint.
        - *Dictation*: keep the status line. It already names the engine in use ("Ready — whisper.cpp large-v3-turbo"), so no picker is needed to see it.
        - *Meeting*: keep as it is: no call, a call found with Start transcript, recording with Stop, finishing.
        - *Recent*: keep Last dictations (10, Copy, All dictations). Add the last meeting: its name, app, day and length, a click opening it in Meetings.
        - Drop Mode: it is in Hotkeys, and it is how the hotkey works, set once.
        - Drop Language: it is in General today and goes to Dictation in this review. If it must be quick to switch, the 🎙 menu's "Dictation language" is the place, not Home.
        - Drop the engine pickers (Dictation, Live draft, Meetings) and the Download models… link: Engines and models has them, and a missing model comes up under Needs attention.
        - Drop Microphone: it is in Dictation. At most, the microphone in use as text next to the status, if the author wants to see it.
        - Drop Reload settings and Reload model. Reload settings goes next to Open settings file (General → Files), where an edit by hand starts; or Shepit watches the two files and the button goes. Reload model goes to Engines and models, or goes altogether if nobody needs it: a change of engine there already loads the new one.
    - *My first thoughts, to settle in the spec, not decided.*
      - Dictation gets its language, microphone, style and pasting, and the overlay as its "Panel" part. The overlay's look either stays with it or goes to Appearance.
      - One meetings page with the calls in it: per app start, offer or nothing; automatic stop; notes; language.
      - Engines and models with every model, the voice and speaker detection models included, each saying what it is for.
      - History and privacy names its parts after what they keep: Dictations, Meetings, Statistics, Voices.
- ~~**Owner-only permissions for the data**~~ (done on branch `meeting-page`, 2026-12-10; `~/.config/dictation` left as it is, meeting page design §3) (the security review of `query-plans`, 2026-11-24; the author agreed to note it). The databases (`meetings.sqlite` holds voice prints), the notes' state and the folder `~/.local/share/dictation` are created with macOS's defaults: files `0644`, folders `0755`. Only the home folder (`0750`) keeps other users out. A small change for a later branch: create the folder with `0700`, and set the files to `0600` when they are created (`SQLiteFile.open`, the other writers under the data folder).
- **~~App icon~~ and name** (the author, 2026-11-22). The icon is done on branch `icon-and-name` (2026-11-26): H1 and the rhombus in the menu bar. The name is set aside ("The name" under "Set aside"). As written before the branch: Shepit has no proper icon, and that isn't nice. Today `app/Resources/` holds only `Info.plist`, with no `.icns` and no asset catalogue, and `Info.plist` has no `CFBundleIconFile`; so the Dock and ⌘Tab (while the window is open), Finder and the About panel show macOS's generic app icon. The window shell spec left it out on purpose ("The Dock shows the generic icon until the author supplies one"). The menu bar shows no image either: the status item's title is text, 🎙 when ready, 🔴 while recording, ⏳ while transcribing, 🎙⚠ with a problem, and ⏺ in front while a transcript runs (`MenuModel.title`, set as `statusItem.button?.title` in `MenuController`).
  - An icon is to be generated and discussed with the author: the app icon (an `.icns` that `build-app.sh` copies into the bundle, named by `CFBundleIconFile`), and maybe a template image for the menu bar in place of the emoji, which macOS tints for light and dark menu bars.
  - The name: check whether "Shepit" is already used by another app, in the Mac App Store or elsewhere, so that it is at least roughly unique. If it is taken, find a new name. Not checked yet. A new name changes `CFBundleName` and perhaps the bundle id `dev.shepit.Shepit`; a new bundle id means granting Accessibility, Microphone and System Audio Recording again. The data folders (`~/.config/dictation`, `~/.local/share/dictation`) don't carry the name.
- **The same controls look and sit the same everywhere** (the author, 2026-11-22). Done on branch `settings-review` (2026-11-23): one period menu, number settings as menus, text settings with Save, Clear… as sheets; see "Settings review: left open". The window should feel like one app: where a section has the same kind of control as another, it looks the same and is in the same place. The period menu, which the author noticed first, is different in each of three sections:
  - Dictations: a menu labelled "Show", on the left of the top bar;
  - Statistics: a menu with no label, on the right, after the view's tabs, with Custom…;
  - People: a picker labelled "Period", on the right, in the person's part.

  Go through every section for such differences (top bars, period menus, buttons at the bottom, empty states, questions and alerts) and make them one way. It fits the settings review's pass, but it covers the whole window.
- **Voice prints that learn** (the author, 2026-11-17; for part 7, Voices). In the People section, merge two saved voices into one (the same person saved twice, or under two names). And make each print better over time: every time the author names a person, merges people or gives a line to someone else in a meeting, the voice of those lines goes into that person's print, so the next meetings recognise them more often.
  - *Possible, from what Shepit already has* (looked at 2026-11-17): speaker detection is FluidAudio 0.17.7's offline diarizer (pyannote + WeSpeaker), and each segment it returns carries a 256-number voice embedding (`TimedSpeakerSegment.embedding`) that `MeetingModels.Diarizer` drops today. FluidAudio also has a `SpeakerManager` with known speakers, matching by cosine distance, `updateMainEmbedding` (a running print), raw samples per speaker and `mergeSpeaker`. A print is a list of such embeddings, not audio.
  - *What it needs:* keep the embeddings of each line when the meeting stops (the call audio is deleted then, `MeetingSession.cleanUpAudio`), in `meetings.sqlite` next to the lines, so a correction made days later can still feed the print. A print keeps its samples with the meeting they came from: a wrong name given by mistake, or a line given back, takes its samples out again, and deleting a meeting or a person deletes them. Skip short or low-quality segments (`qualityScore`). The author's own microphone could give the author's print without any naming, which would also find the author's voice heard through the call.
  - *To find out in the spec:* the distance at which a saved voice counts as recognised; whether a running mean or the nearest of several samples matches better across apps and microphones (Teams, Meet and Zoom compress audio differently); how many samples a print needs before it is offered; and a check on real meetings of how often the right person is found before and after a few corrections.
  - Voice prints are biometric data: off by default (decided 2026-11-11), only on this Mac, never in `stats.sqlite`, each person and all of them deletable.
- **Back and forward in the window** (the author, 2026-11-20, while checking Voices). Arrows at the top of the window, as in a browser or Finder: a click on a meeting in People opens it in Meetings, and there is no way back to that person. It should work across the whole window: every section, and the meeting or person chosen in it, is a step. To settle in a spec: what counts as a step (a section, a meeting, a person, a period?), the keys (⌘[ and ⌘], the mouse's back and forward buttons, a two-finger swipe), and what a step to a deleted meeting or person does. Decided with the author on 2026-11-22 and written in `docs/features/specs/2026-11-22-back-forward-design.md`: a section and what is chosen in it is a step, each choice a step; ‹ › at the top, ⌘[ and ⌘], a hint on hover; gone steps skipped; the history lasts while Shepit runs, 50 steps. Built on branch `back-forward` (2026-11-22).
- **A sidebar that collapses to its icons** (the author, 2026-11-22, after trying back and forward). Today the sidebar button hides the whole sidebar. The author wants it to collapse to a narrow column of the sections' icons instead (Home, Meetings, Dictations, Dictionary, People, Statistics, Settings), as the Claude desktop app's sidebar does, with each section's name as a hint on hover. And the back and forward arrows could sit in the bar above the sidebar, next to its button, as in that app; to compare with where they are now (left of the section's name). SwiftUI's `NavigationSplitView` only hides its sidebar, so a collapsed one needs a sidebar of Shepit's own width and labels. Built on branch `back-forward` (2026-11-22): macOS's own sidebar when full; when collapsed, it is hidden and a column of Shepit's own icons takes its place, with the arrows next to the sidebar button in the window's bar (spec §10).
- **Every database query on an index, every index used** (the author, 2026-11-15; widened 2026-11-17). Check each query of `meetings.sqlite`, `dictations.sqlite` and `stats.sqlite` with `EXPLAIN QUERY PLAN`; where one scans a whole table or sorts in a temporary B-tree, add the index it needs. Then go through every index each database has and drop the ones no query uses (they only slow writes). Known at the time of writing (2026-11-15): in `meetings.sqlite`, `people` and `lines` are keyed by meeting first and `meetings.path` is unique, but the list sorts `meetings` by `start` with no index, and the name suggestions read all of `people` on purpose. `stats.sqlite` checked on 2026-11-17 (Statistics part, on the author's file at version 2): the reads of `dictations`, `meetings` and `offers` for a period each search their `time` index, which also gives the order; `offers` got its index in that part; `model_events` has none and is only written. Left: `meetings.sqlite`, `dictations.sqlite`, and whether each index is used.

From two calls with colleagues who use Shepit (2026-11-27), picked by the author on 2026-11-30:

- **My comments in the transcript.** During a call, the author adds a comment of their own to the transcript at the moment it is about: what they think of the topic being discussed. It is marked as the author's comment, not as speech. To settle in a spec: dictated or typed, its hotkey, and how the note shows it. (A colleague first asked to say "Task…" or "Idea…" while muted and have the line go to a task or idea list.)
- **How you speak: a module of its own.** Unique words (the vocabulary), filler words, how many words are Ukrainian and how many English, and how each changes month by month.
  - Written as a module of its own, apart from today's statistics code.
  - Off until enabled, for each person apart: your own in Settings or in People, and anyone else's only one by one, in People. Another person's speech analysed is a compliance question, so nothing is on by default.
  - Today Statistics counts all words; it has no unique words.
- **Finding people when there are many.** People's list needs scrolling once a few weeks of meetings add up. A search or filter of the list first. Then a way to gather people: tags on people (a team, a company, a project) and a filter by tag, or groups. Which of the two is for the discussion when this part starts.
- **Investigate: the meeting language Auto mixes Ukrainian and English.** On mixed calls Auto sometimes takes one language for the other. Find out on real recordings where and why, before choosing a fix.
- **Models: what is chosen, and whether it can work.**
  - A model a job uses that isn't downloaded is marked in Engines and models in red, with a warning icon and a line saying the job won't work until it is downloaded. Today Home lists it under Needs attention, but Engines and models only says "not downloaded" in grey.
  - The engine and the model are one choice: one menu per job (Dictation, Live draft, Meetings) listing every engine's models, instead of an engine menu and then a model menu. A colleague asked why there are two, and the model menu vanished when the engine changed.
- **Interface improvements** (a task of its own):
  - Import names…'s hint says where to get the file: how to download a meeting's transcript from Teams as `.vtt`. A colleague didn't know what the file was.
  - Statistics' Words per day chart (per month over a long period) was read as unique words; its label says it counts every word spoken.
  - `[Співрозмовники]` and stray `Person N`: see "Lines speaker detection could not place" above. A colleague asked what they are, with two extra people from one call.

From the author, 2026-12-03, while the Dictations section's spec was being written:

- **The dictionary: a new look, and meetings too?** Built on branch `dictionary-look` (2026-12-07): see "Next", item 1.
  - **A new look for the Dictionary section.** It looks old next to Meetings and, soon, Dictations. Redo its whole design the same way, after the Dictations section.
  - **What the dictionary reaches today** (two agents traced it on 2026-12-03). The author thought it was used only for dictation. It reaches meetings in full, with no switch. This was on purpose: the meeting design (`2026-10-17-meeting-transcription-design.md`) gives meetings "the same prompt as dictation".
    - Every meeting chunk (a phrase of up to 25 s) is recognised with dictation's prompt: the style prompt and the terms. With whisper.cpp, parts heard as English get the terms only.
    - Replace and drop then run on every segment (`meetingServices` in `AppHost+Meetings.swift`).
    - The dictionary is read at Start, so a change applies from the next meeting.
    - Nothing tells the user: not the Dictionary section, the README or Settings → Meetings. The section's hint names whisper.cpp and WhisperKit and leaves out Apple Speech.
    - No test covers the dictionary in meetings.
  - **Per engine** (any engine can do any job):
    - **whisper.cpp:** the prompt goes in as `initial_prompt`, about 224 tokens at most. On dictation clips, style and terms took the error rate from 28.0% to 18.2% (`docs/features/specs/2026-10-18-native-app/02-engines.md` §7). Not measured on meetings.
    - **WhisperKit:** as `promptTokens`, but always with the style prompt, so English parts get the Ukrainian style sentence too.
    - **Apple Speech:** as `contextualStrings`, split on ", ", so the style sentence is glued to the first term. Measured to change nothing in Ukrainian. It has no Auto language, so a meeting on Auto fails with it.
    - **Parakeet:** takes no prompt; only replace and drop help.
  - **Risks on meetings:**
    - **Drop.** A drop phrase removes the last sentence of a segment when that sentence starts with it (`stripHallucinations` matches the start). A drop phrase "Дякую" would also remove another speaker's real "Дякую за допомогу", and a segment left empty disappears from the note.
    - **Replace.** A replace rule also changes what other people say.
    - **Invented words.** The prompt may feed Whisper's inventions on near-silence. A term echoed alone would survive the filler filter. No data yet.
    - **The style prompt** is a Ukrainian dictation sentence. In meetings it is the likelier cause of English written in Ukrainian.
    - **The terms** are the author's dictation words and may pull a call toward words nobody says.
  - **Proposals for the spec (not decided):**
    - **A setting** for the dictionary in meetings, on by default so nothing changes. Separate switches for terms, replace and drop only if a check shows that one part helps and another hurts.
    - **Meetings get the terms without the style prompt**, as English parts already do with whisper.cpp. WhisperKit and Apple Speech are fixed to match.
    - **Drop in meetings** uses only the built-in phrases, or matches the whole segment instead of its start.
    - **The Dictionary section and Settings → Meetings say** that the dictionary applies to meetings, and which engines use the terms.
    - **A check on recordings** with `tools/accuracy/evaluate.py`:
      - a "terms only" variant and a variant per part of the dictionary;
      - meeting-shaped clips of 10–25 s cut from a real call, each with a hand-corrected reference (report counts only: call content is confidential);
      - a silence and near-silence set, to count invented words;
      - a mixed Ukrainian and English set on Auto;
      - whisper.cpp turbo, WhisperKit turbo and Parakeet.
  - **Decided on 2026-12-04** (spec `2026-12-04-dictionary-look-design.md` §2): the setting covers the style prompt too; drop in meetings uses only the built-in phrases; the section, Settings and the README say where each part applies. Meetings keep the style prompt while the setting is on. The check on recordings is later, an item of its own; fixing WhisperKit's and Apple Speech's prompts waits for it.

From the author, 2026-12-03, dictated after the Dictations section's spec (the author's words on the three: "I put this at one of the highest priorities"). The facts below were read from the code on 2026-12-03, no call content:

- **The transcript: time, corrections and paragraphs.** Three ideas on the meeting note. They touch the same lines and the same header, so they are best specified together; each can still be built alone. Done: merged into `main` on 2026-12-04 as release `v0.8.0` ("Done lately" under "Next").
  - **1. The time on each line, as a setting.**
    - **Today.** A line is two lines of the note: the header `[label] YYYY-MM-DD HH:MM:SS`, then the text on one line (`MeetingNote.entry`, `MeetingNote.swift:17`; the README's example, `README.md:215-231`). The time is the clock in the Mac's time zone (`config.calendar`). It is not read from the system clock: it is the call's start plus the position of the phrase in the audio (`wall`, `MeetingSession.swift:376`) plus the segment's start inside the phrase (`:406`). So the time from the start is known exactly (`entry.wallStart - startedAt`, the same as `offsets`, `:407`), and no pause can leave a gap in it: Shepit has no pause and no resume ("No resume", `:605`), and a gap in the audio is filled with silence to keep the indexes (`:301`). If a pause or resume is ever built, the time from the start must count only recorded time, or say so.
    - **The front matter has the start only to the minute** (`time: "14:05"`, `MeetingNote.swift:8-10`). The exact start is in `meetings.sqlite` (`meetings.start`). A time from the start computed from a note alone (a note added by hand with `Add notes…`, `MeetingStore.add(note:)`, `MeetingStore.swift:115-125`) can be wrong by up to 59 s.
    - **The idea.** A setting (a key in `settings.json`, for example `meetingTimes`) that says which time a header shows: the clock (as today), the time from the start (`00:00:00` and on), both, or none. It is read at Start, like the other meeting settings, so one note has one format.
    - **What it touches.**
      - The writer: `MeetingNote.entry` and `timestamp` (`MeetingNote.swift:17`, `:33`). The ⚠ lines (`interruptedLine`, `stoppedLine`, `:46`, `:50`) show the clock only; they may stay so.
      - The setting: `Settings.swift:115-120` (field and initialiser, `:174-178`), validation in `SettingsValidation.swift:121-124` (`oneOf`, as `meetingLanguage`), the page in `Settings/MeetingsSection.swift:20-31`, the key list in `Settings/SettingsModel.swift:62`, `examples/settings.json:32-34`, the README's table (`README.md:298-301`) and note example.
      - Existing notes stay as they are, and every reader must keep reading the old format.
    - **The risk: the header is also the line's key.** Much code reads the header back, and none of it accepts anything but exactly `[label] YYYY-MM-DD HH:MM:SS`:
      - `Speakers.header` (`Speakers.swift:79-83`) is a whole-line match. A header with anything after the clock is not a header: `MeetingNote.parse` (`:87`) drops the entry, so it is lost to the Meetings list, `Add notes…` and Apply names.
      - `Speakers.relabel` (`Speakers.swift:52`) changes only headers that still read exactly `[Співрозмовники] <timestamp>`, and rewrites a header as `[name] <timestamp>` (`:69`), which would drop any extra part. The README promises the same (`README.md:234`).
      - `meetings.sqlite` keys every line by `(meeting, timestamp, ord)` with the timestamp as the note's text (`MeetingStore.swift:91`, `:392-393`), and so do the voice samples and prints; `MeetingNote.pair` and `places` pair the note's headers with those rows by it (`MeetingNote.swift`, `MeetingPage.swift:8-10`). Two entries in one second are told apart by their order.
      - Import names times each line from its timestamp (`NameImport.timed`, `NameImport.swift:49-52`, through `MeetingNote.date`, which accepts only `YYYY-MM-DD HH:MM[:SS]`, `MeetingNote.swift:150`).
      - The window shows the last 8 characters of the timestamp as the line's time (`MeetingPage.swift:74`, `MeetingsView.swift:467`).
      - Statistics and People do not read times back; they use the stored words and seconds. Obsidian links to a note do not depend on the header.
    - **So the clock stays the key.** Two ways to add the time from the start: after the clock on the header (`[Ivan] 2026-10-26 14:05:12 · 00:00:12`, with `Speakers.header` and `relabel` taught to keep the extra part), or in place of the date (`[Ivan] 00:00:12`, which every reader above must then learn). "None" and "the time from the start only" take the clock out of the header, so the key must come from somewhere else (the order of the entry, or the offset), and a note without clocks cannot be paired with its rows after a rename or an `Add notes…`. Leaving them out of the first version is an option.
    - **Open for the author:**
      - **The default.** Both, or as today (the clock only). Both gives a note that reads well and is searchable by either time, but changes every new note and its first lines look busier; as today changes nothing for anyone who parses the notes, and the author turns the new time on. To decide together.
      - Whether "none" and "from the start only" are wanted at all, given the key above.
      - Whether the date is repeated on every line (it is today) or only the time of day is shown.
  - **2. Import names that also corrects.**
    - **Today.** Import names… reads a Teams or Zoom `.vtt`, or since 0.7.0 a Meet Caption Saver `.txt` (`SpeakerTranscript.cues`, `SpeakerTranscript.swift`: only each cue's start, end and speaker are kept), finds where it sits in the meeting by trying every whole-second shift (`NameImport.align`, `NameImport.swift:58`), and matches each person of the meeting to the file's speaker they share most seconds with. A person matches when they share at least 50% of their seconds with that speaker and at least 5 s (`matchShare`, `matchSeconds`, `:39`). What it compares is the person's lines as the meeting has them now (`timed`: start from the header's time, length from the line's seconds, else half a second a word) against the cues' times. The file is the ground truth only for who is who by time; it is read at the time of import and kept nowhere (`README.md:404`).
    - **When every speaker has a name.** `NameImport.sheet` (`:152`) marks a person whose name already equals the file's as `alreadyNamed` (`:167`); the sheet shows "already named" (`ImportNamesSheet.swift:61-62`) and Apply names stays disabled (`canApply`, `NameImport.swift`). Nothing says whether the names agree except that mark.
    - **What it already does about a wrong name.** A person with another name than the file's is offered the file's name, unticked (`:170`). That is the only correction. It is easy to miss, because the row looks like any other, and the share is shown but not what the current name is.
    - **What it does not do.**
      - A split (one real person as two `Person N`) is offered as a merge only when the second has no name yet (`:172-173`). Two named people are never offered a merge, and a person already named is never offered a split.
      - A merge of two real people into one `Person N` (the diarizer put two voices together) is never found: a line has one person, so a person's seconds are split between two file speakers, the share falls under 50%, and the person simply gets no match. Splitting means giving some of their lines to another person. The app has that action for single lines (`MeetingStore.give`, `MeetingStore.swift:228`) but the import never uses it. A line gets one speaker whole, by the most overlap (`Speakers.speaker(for:turns:)`, `Speakers.swift:29`), so a line that spans two speakers is wrong whichever it is given to.
      - The diarizer's own turns are not kept after Stop (the call audio is deleted); only each line's person and its seconds are. A correction can only use the lines' times against the file's cues.
    - **The idea.** Use the file as the truth and check the names too. The dialog lists, below the people, the corrections it can make, for the author to accept one by one: a name that disagrees with the file (stronger than today's unticked field), a split of two named people into one, a merge of two people the file calls one speaker, and lines to give to another person where the file's speaker changes inside a person's run of lines.
    - **What it would need.** The same overlap by second that `align` already computes, but per line (`owners`, `NameImport.swift:198`, and `shared`, `:66`) instead of per person: for each line, the file's speaker at its times and the person it has now. A person whose lines fall almost all under one speaker but with a clear second speaker for a long run is a merge; a speaker whose cues fall under two people is a split. It needs thresholds like the ones settled for alignment (spec §11 of the import names design) and a check on real meetings (counts only).
    - **Risks.**
      - A wrong correction. The file's own speaker can be wrong: Teams and Zoom attribute by the account that speaks, so a room with two people on one laptop, a dial-in, or a person who joins twice shows as one or two names that do not match the people. Everything is offered, nothing applied without a tick, and a correction should say what it will change in one line (and how many seconds back it up).
      - Lines moved to the wrong person change the note, the People section and the voices: a print is the mean of the samples of the lines a person has (`docs/architecture.md`, Voices and People), so giving lines to a person, or naming a person from a wrong match, changes who is recognised in later meetings. Wrong names in People are the worst outcome of this idea. A correction that moves or renames should leave the print unchanged until the author has accepted it, as Apply names does today (one `MeetingStore.change`).
      - The file's speaker can be named differently from the person already in People (for example a full name and a short one). Matching names by `Names.fold` (`NameImport.swift:167`) is as exact as today.
      - The clock shift (a meeting recorded in another time zone, `Import names: left open`) and a file of only part of the meeting weaken everything above the person level.
    - **Open for the author:** whether the first version offers only name corrections and splits/merges of whole people (no giving lines away), and whether the dialog shows a list at the bottom or a mark on each row.
  - **3. Lines joined into paragraphs.**
    - **Today.** The note is a list of short entries, like subtitles. One entry is one speech segment from the engine (`queue.done`, `MeetingSession.swift:406`): a phrase is cut at a pause of 0.6 s or at 25 s (`PhraseCutter`, `PhraseCutter.swift:37`), each phrase is recognised, and each segment of it is written as it comes (`write`, `:423-437`). Nothing joins entries of one person. The note has the two streams interleaved in time order, so your lines and the call's alternate as they were said. The call's lines are all `[Співрозмовники]` until Stop, when each is given a `Person N` by its place (`relabel`, `MeetingSession.swift:560-570`).
    - **The idea.** If Ivan speaks for two minutes, Ivan's consecutive lines become one paragraph with one name and one time. Better to read in Obsidian; the author wants to think about it.
    - **Options.**
      - **A.** Always join consecutive lines of one speaker.
      - **B.** Join up to a length (for example 300 characters, or 60 s) or until a pause (for example 3 s of silence between them), whichever comes first.
      - **C.** A setting with Off (as today), a pause, and a length.
      - A paragraph keeps the time of its first line. With a setting for the time from item 1, it could show the first line's time and, for a long paragraph, a time at each break.
    - **Trade-offs.** A long paragraph loses the time of each sentence, which matters for finding a moment in the recording or a name import's timing; it reads better, and the note is shorter. A pause rule keeps a thought together and still gives a time every few sentences. Joining across another person's short answer ("yes") is not done: only neighbours.
    - **What it touches.**
      - The writer. The note is append-only while the call runs and may be open in Obsidian (`README.md:234`), so a paragraph cannot grow in place without rewriting the file. Join after Stop, in the same step that gives the `Person N` labels, when a neighbour's speaker is known (call lines are all one label before). Before Stop, the note stays as today.
      - Everything that reads lines back: the pairing by `(timestamp, ord)` (`MeetingNote.pair`, `MeetingStore.swift:91`) would pair a paragraph with several rows; the voice sample and the seconds of each line (`MeetingStore.swift:92-95`) are per line, so the store would keep its lines and only the note would show paragraphs, or the store would keep one row per paragraph (a sample or two lost, seconds summed). `delete` and `give` for a line (`MeetingStore.swift:228`, `:324`) work on lines; they would need to work on part of a paragraph.
      - Import names: it times lines from their stored timestamp and seconds (`NameImport.timed`), so it works as long as the store keeps one row per original line; one row per paragraph spans pauses and is less exact.
      - The window's lines (`MeetingPage.swift:74`) and Copy read the note.
      - Existing notes stay as they are; a note could be joined later by a command, not on its own.
    - **Open for the author:** option A, B or C; the length and pause numbers; whether to join after Stop only (no live joining); whether the store keeps the original lines under a paragraph.
  - **Order.** Item 1 first (it fixes the format every later note has), item 3 next (it changes what the note looks like at Stop), item 2 last (it only needs the stored lines). Or item 2 first, since it needs nothing of the writer. To decide with the author.
  - **Decided with the author on 2026-12-03** (spec `docs/features/specs/2026-12-03-transcript-format-design.md` §2): all three in one part, the time first; the clock, both or the time from the start, the clock by default, the date kept in every header; paragraphs only in the window, at a pause over 3 s or 60 s, with a checkbox that is on by default, so the note and the store keep their lines and a line given away splits its paragraph by itself; Import names offers name corrections on the person's row and merges of named people, unticked, and no single lines given away. At the paragraphs gate (2026-12-04) the checkbox became "Join lines", and a joined paragraph's lines are given or deleted only with it unticked.

From the author, 2026-12-03, after the Meet import names part (dictated; "maybe there was something else, I'll say when I remember"):

- **A manual, or help inside Shepit.** People get confused about what they have to do and what each part is for. A manual that says what every section and setting does, written so that it can also be copied whole and given to Claude or another LLM to ask questions about Shepit.
  - To think through: where it lives (a Help item in the 🎙 menu and the window, a page in the window, a file), whether it is the README or a text of its own, and how it stays true as Shepit changes.
  - Related: "Interface improvements" above (Import names…'s hint says where to get the file; what `[Співрозмовники]` and stray `Person N` are).
- **A first-run wizard.** A dialog with only the simplest settings Shepit can't work without, so that someone who doesn't know it at all can download it and start using it: for example their name, and downloading the models.
  - To find out for the spec: what exactly Shepit can't work without today (Home's "Needs attention" already lists missing models), and what the wizard does for the permissions (Microphone, Accessibility to paste, System Audio Recording for calls): the user grants them in System Settings, so the wizard can only say why, open the right page and see when one is given.
- **Engines and models: whose model is whose** (small). "Live draft" in Engines and models doesn't say whether it belongs to dictation or to meetings (it is dictation's: the draft in the dictation panel while you speak). Either part the models visually into those for dictation and those for meetings, or say it in the text. Related: "Models: what is chosen, and whether it can work" above (one menu per job), and the author's remark on models of 2026-11-22 under "Every setting reviewed".

From the author, 2026-12-04, at the transcript format part's paragraphs gate (dictated):

- **A main language, and another for one meeting.** The author speaks Ukrainian on most calls. For an English call they switch the meeting language to English, forget to switch it back, and the next calls are recognised as English; the same happens after switching from Auto. The idea: a main language, and a language for the next meeting only, which goes back to the main one when that meeting stops.
  - To think through: where the one-meeting language is chosen (in Settings, or where the language is switched quickly today: the 🎙 menu's meeting language); whether dictation wants the same; how Shepit shows that the next meeting is not in the main language.
  - Related: "Investigate: the meeting language Auto mixes Ukrainian and English" above.
- **Shepit in English or Ukrainian.** The interface is English, with a few Ukrainian words: the call label `[Співрозмовники]`, the ⚠ lines ("Запис перервано о …") and the name "Я" when no name is known. The idea: two languages for the interface, English by default (the call label gets an English name) and Ukrainian, with every button, setting and hint translated, chosen in Settings → Appearance.
  - To think through: the call label and the ⚠ lines are written into notes and read back (`MeetingNote.callLabel` is compared in `Names`, `MeetingPage`, `NameImport` and `Speakers.relabel`), so old notes with `[Співрозмовники]` must still read after the label changes; whether a note's words follow the interface language; how the strings are kept (String Catalogs in the SwiftPM targets), and whether the choice is Shepit's own setting or macOS's per-app language.

From the author, 2026-12-04, after the same gate (dictated: Slack with medium priority, Telegram with low priority, not medium):

- **Slack calls** (medium priority, the author 2026-12-04; Next item 1). Slack was already wanted in "Offer to record when a call starts"; this puts it in the order.
  - **Works today:** a transcript started by hand records the microphone and everything the Mac plays, so a huddle can be recorded. No panel, no name and no mute state; the note has no `app:` line.
  - **The app needs:** a `CallApp` case (its raw value is the `app:` line, the `callModes` key and the stored app; Settings, Statistics and the Calls section list `CallApp.allCases`, so they follow); a case in `CallSource.init(bundleID:)`; the app's name in `MeetingApps.callApps` so its windows are scanned; a title reading in `MeetingTitle.detect` (a huddle may have no title of its own, then the call is "Slack call", as Zoom's is); mute labels, if Slack's button reads as one to `MeetingTitle.micMuted(byLabel:)`. A settings file written before has no Slack in `callModes`, and a missing app reads as Off (`Settings.callMode(for:)`); a new file defaults to Offer. To decide: which of the two an existing file gets.
  - **To find out** (`Shepit call-watch` during a huddle and a call): the bundle ID of the process that holds the microphone (a helper's, as for Teams) and whether it holds it while muted; whether a huddle's window has a title and a name, and whether Slack's accessibility tree is built (Electron: `AXManualAccessibility`); the label of its mute button; whether a huddle opened in a channel counts as a call, and a microphone test does not.
  - **Slack in a browser:** the microphone belongs to the browser's helper, and a browser counts only with a Meet tab (`CallSource.browser`, `.lookForMeet`). It needs a second kind of tab to look for, as Teams in a browser does. To find out: the tab title of a huddle. Related: "Google Meet in other browsers" below. The author, 2026-12-11: later, with Next item 10, not on branch `slack-calls`.
- **Telegram calls** (low priority, the author 2026-12-04; "Later" under Next, not in the numbered list). Wanted already in "Offer to record when a call starts" ("FaceTime and Telegram if possible").
  - **Works today:** a transcript started by hand records the call, as above. No panel, no name, no mute state, no `app:` line.
  - **The app needs:** the same as Slack, for the Telegram desktop app: a `CallApp` case, a `CallSource` match and, if its call window has a title, a name. A call with one person has no meeting name, so the panel would say "Telegram call".
  - **To find out** (`Shepit call-watch`): the bundle ID of the process that holds the microphone, whether it holds it while muted, whether a call's window can be told from the chat window (as Teams' pre-join screen), and the mute button's label. A group call (voice chat) may differ from a one-to-one call.
- **Hints on hover, one kind across Shepit, with a better look** (the author, 2026-12-04, after the Join lines hint showed: "the hovers across the whole program need redoing, made all of one kind, and their design improved").
  - **Today:** macOS's own tooltip, shown after 0.25 s (`NSInitialToolTipDelay` in `AppDelegate`). It comes two ways: SwiftUI's `.help` on buttons and icons, and `HintedCheckbox` (`Controls.swift`), an AppKit checkbox with its own tooltip, because `.help` never shows on a `Toggle`'s checkbox. Settings also have hints written under a control (`Hinted`), which aren't hovers.
  - **To think through:** one look for every hover hint (macOS's tooltip, or a small popover of Shepit's own); which controls need one and which don't; whether hints under settings stay as they are; that a hint stays readable by VoiceOver, as a tooltip is today.

From the author, 2026-12-08 (dictated):

- **Google Meet in other browsers** (Next item 10). A Meet call in a Chromium browser other than Google Chrome, with Chrome running too, brings no offer; Safari and Firefox likely bring none either. A transcript started by hand records the call today.
  - **Which browsers** (the author, 2026-12-08): Chrome Canary, Safari, Firefox and Opera; not Chrome Beta. Edge, Brave, Arc and Chromium, already in both lists, stay as they are. Canary's helper already matches `com.google.Chrome`, so for Canary only its name is missing from the second list.
  - **Why, from the code** (not yet seen on a call): a browser's call is found in two steps, each with its own fixed list.
    - The process that holds the microphone must start with one of `CallSource.browsers`' bundle IDs: Chrome (its Beta and Canary too), Edge, Brave, Arc, Chromium. Any other browser's microphone (Safari, Firefox, Opera, Vivaldi, newer Chromium browsers) is not a call at all.
    - The Meet tab is looked for only in apps whose name is exactly one of `MeetingTitle.browsers`: `MeetingApps.scan` reads tab titles only for them, and `.lookForMeet` and the name lookup keep only their windows. "Google Chrome Beta" or "Google Chrome Canary" pass the prefix match in `MeetingApps.apps()` but not this one, so their tabs are never read.
    - With two browsers open, a Meet tab in either counts for the microphone of any: the look for Meet doesn't ask which browser holds it.
  - **To find out** (`Shepit call-watch` during a Meet call in Canary, Safari, Firefox and Opera): the bundle ID of the process that holds the microphone (in Safari it may be a WebKit process rather than Safari itself) and whether it keeps it while muted; whether the tab titles and the Meet page's name are in the browser's accessibility tree (Safari's and Firefox's trees differ from Chromium's, and `AXManualAccessibility` is Chromium's and Electron's).
  - **Then:** one list of browsers, each with its bundle ID and name, in place of the two (which also settles "there are still two browser lists" under "Call offer: left open"); the browser that holds the microphone is the one searched for a Meet tab.
  - **Browsers in Settings** (the author, 2026-12-11). The browsers Shepit supports are on by default; other browsers can be switched on or off in Settings → Meetings → Calls, beside the call apps.
    - To think through: whether the list shows only the browsers Shepit knows, or every browser installed on this Mac; whether a browser on by default can be switched off too; how a browser Shepit has no bundle ID or name for is matched, given the one list of bundle ID and name above; Chrome Beta, not supported by default, as one of the browsers to switch on.
  - **One rules file per call app** (the author, 2026-12-11). What Shepit knows about each call app is spread over several places today: `CallApp`, the bundle IDs in `CallSource`, a loop per app in `MeetingTitle.detect`, the window list and Zoom's menu in `MeetingApps`, and the mute labels shared by all. Adding Slack touched each of them. Instead: one protocol with one struct per app, holding its bundle IDs, its window or app names, whether its microphone needs a check (as Meet's and Slack's do), how its name is read from a window title, and which control is its mute. A new app is then one new file.
    - To think through: the order between apps (Teams' call window wins over a Meet tab, a Slack huddle over a Teams chat) is a rule over all the apps, not one app's; a browser is app × browser, since Meet, and later Slack and Teams in a browser, live in one browser process; the one accessibility walk stays shared.
    - Why with this item and not on branch `slack-calls`: this item rewrites the browser lists anyway, and the Teams, Zoom and Meet code, checked on real calls, stays as it is until then.
  - Takes in "Arc, Edge and Brave" under "Call offer: left open", and Meet in Safari and Firefox from the probes still to do under "Offer to record when a call starts".
- ~~**Giving a line to a new person keeps the transcript in place**~~ (done on branch `meeting-page`, 2026-12-10: the line acted on keeps its place, for Give, Delete line and changes from People). In a meeting, Give this line to → New person moves the transcript up or down, so the line just given is out of sight.
  - **Likely why, from the code** (not yet confirmed on screen): People is above the transcript in the same `ScrollView` (`FinishedMeeting` in `MeetingsView.swift`), so a new person adds a row above the lines and pushes them all down by its height while the scroll offset stays. With Join lines on, the paragraphs are rebuilt as well (a run's id is its first row), and the `LazyVStack` may measure again rows it had only estimated. A re-read keeps the old page, so it isn't a flicker of the whole page.
  - **To settle:** keep the given line where it was on screen (a scroll position by row, `scrollPosition(id:)` on macOS 14), or keep People from pushing the lines. The given line stays where it was whether its person is new or already in the meeting (the author, 2026-12-08). Check the same for Delete line and naming a person, which change the page too.
- ~~**A person just given a line is highlighted**~~ (done on branch `meeting-page`, 2026-12-10). After Give this line to → New person, the new person is highlighted, as a click on them in People does, so their line stands out; each new person is added to those highlighted, so two new people are two highlighted.
  - **Today:** the highlighted people are a set (`highlighted` in `FinishedMeeting`), so several can be highlighted already; it lasts while the meeting is open. `giveToNewPerson` doesn't return the new person's key (`MeetingStore.newPerson` makes it).
  - **Decided** (the author, 2026-12-08): only a new person is highlighted. Giving a line to someone already in the meeting changes no highlight; the line only stays where it was (item 3).
- **Start from the 🎙 menu without the window** (Next item 9). Start meeting transcript in the 🎙 menu brings Shepit to the front and asks the meeting name, which takes the author away from the call. Wanted: Start from the menu starts at once, takes the name by itself and leaves the author where they were; Start in the window (Home's Start transcript) asks the name in the window, as now.
  - **Today:** the menu's Start meeting transcript, Home's Start transcript while no call is seen, and the meeting hotkey all run `startMeeting()` (`AppHost+Meetings.swift`). With `meetingAskTitle` on (the default) and `{title}` in the file name, it calls `NSApp.activate()` and asks in an `NSAlert` ("Meeting name", with the name found or last time's name filled in and recent names under ▾), then gives the front back to the app that had it. Home's Start for a call it sees (`.startCall`) already starts without asking, through the call offer.
  - **The name by itself:** as the call offer's `.lookForName` does it: last time's name of a repeating meeting at once, then the name the app shows, looked for up to 5 times a second apart. With `meetingAskTitle` off, Start today takes only the name its first look finds: no repeating meeting's name, no later look.
  - **To settle:** whether the meeting hotkey works as the menu (no window) or as the window; whether the window asks in the same dialog or a sheet on the window; what becomes of `meetingAskTitle`; how a name found after the start reaches the note and its file name; what the menu's Start does when no call is seen and nothing names it.

From the author, 2026-12-09 (dictated):

- ~~**Recognise voices again in a past meeting**~~ (done on branch `meeting-page`, 2026-12-10, for one meeting; the rest of "what else a past meeting can be redone with" is in the items after this one). The author named a voice in their latest meeting and wants it found in the meetings before it. The idea: a meeting's ⋯ menu gets Recognise voices again, which runs recognition on that meeting with every print there is now and says how many people it named.
  - **Can it be done:** yes, and it is small. `MeetingStore.recognise(_:prints:)` already names a meeting's unnamed people by the prints of the other meetings; `AppHost.recognisePeople` runs it when a transcript is ready. The menu item would run the same for the meeting that is open.
  - **Its limits:** only a meeting recorded with Remember voices on has samples; an unnamed Person N's samples are forgotten after 30 days (`forgetUnnamedVoices`), so an older meeting's unnamed people can't be recognised; a voice and a print each need 3 samples; recognition names only unnamed people and never changes a name set by hand.
  - **Already there, from the person's side:** People → a person → "May also be in N meetings", Show… lists the recent meetings whose Person N this person's print would name, and Name them names the checked ones. That covers the author's case today; the menu item is the other way round: every print, for one meeting.
  - **To think through: what else a past meeting can be redone with.** The call's audio is deleted once the transcript is ready (`MeetingSession.cleanUpAudio`), so only what works from the note and `meetings.sqlite` can be redone.
    - From what is kept: recognise voices again, in one meeting or in every recent one at once; the dictionary's Replace rules on an old note (Terms are a prompt to recognition, so they can't be applied afterwards); dropping whisper's inventions on near-silence from an old note once the filler list grows ("Whisper's inventions on near-silence" above); Import names, which already works on any past meeting.
    - Only with the audio, which is not kept: recognising the speech again with another model or language, detecting speakers again, and voice samples for a meeting recorded with Remember voices off. That would mean keeping a call's audio for some days, against "audio is deleted on purpose" ("Finishing an interrupted session" under "Set aside"); the author's call.
- **Recognise voices again in every recent meeting at once** (from the meeting page design §2, 2026-12-09). Recognise voices again works on one meeting; one step for every meeting of the last 30 days (whose unnamed voices are still kept) would name everyone a new print now matches, and say how many in which meetings.
- **The dictionary's Replace rules on an old note** (from the meeting page design §2). A rule added today could be applied to a past meeting's note, as the transcript would have it now. Terms can't: they are a prompt to recognition, which is over.
- **Whisper's inventions dropped from an old note** (from the meeting page design §2), once the filler list of "Whisper's inventions on near-silence" grows: the same lines dropped from a past note, with a count first.
- **A past meeting redone from its audio** (from the meeting page design §2; the author's call, for later). Speech recognised again with another model or language, speakers detected again, voice samples for a meeting recorded with Remember voices off. All need the call's audio, which Shepit deletes once the transcript is ready, so it would mean keeping it for some days, against "audio is deleted on purpose" ("Finishing an interrupted session" under "Set aside").
- **Recognising people better: a print per call app, then other voice models** (Next item 14). Three steps, each decided by the one before.
  1. **Check.** Once a few weeks of Meet calls have samples, run `Shepit voices-check` (counts only): is a person who was in Teams calls and in Meet calls recognised in one app and missed in the other? The mean, 0.7 and 0.1 were settled on Teams calls only. Takes in "Check again with `voices-check`" under "Voices: left open".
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

From the author, 2026-12-14, on their backlog page:

- **Recognition as good as SuperWhisper's** (Next item 4). SuperWhisper gets better text out of simpler models than Shepit does: why?
  - **First, compare:** the same recordings through both, and what differs: the decoding settings, the prompt, voice activity detection, how the audio is cut and prepared, and the model's variant.
  - **Then:** raise the quality of Shepit's transcripts by what the comparison finds.
  - To think through: which recordings (a call's audio is deleted once its transcript is ready, so the comparison needs recordings kept for it); SuperWhisper on its local models only, since call content is confidential.
  - Related, kept apart: "Whisper's inventions on near-silence" above (Next item 3), "Cleaner meeting transcripts" (Next item 8: "Entries cut mid-sentence" above) and "Investigate: the meeting language Auto mixes Ukrainian and English" above.
- **Faster code throughout Shepit** (Next item 5). Go through the code and make Shepit run better and faster.
  - **Measure first:** start-up, model loading, a dictation from the hotkey to the paste, a meeting's Stop, opening the window's sections, and memory. Then fix what costs the most.
  - Slow points already noted elsewhere, which stay where they are: Dictations' search ("Search" and "A search's read holds the file" under "Dictations look: left open", in Next item 13); the live draft that transcribes the last 20 s every 2 s ("Cheaper live preview" under "Set aside"); the two speaker detections run one after the other at Stop ("Voices: left open"); a main-thread write that waits for a long read ("Query plans: left open").

From the author, 2026-12-15, on their backlog page:

- **Hide sensitive data on screen** (Next item 22). So that Shepit can be shown while sharing a screen or in a screenshot.
  - **What:** a setting; when it is on, a "Sensitive data" switch appears in Shepit, in the window's toolbar or the 🎙 menu (still to settle). With the switch on, meeting names, people's names and dictations are hidden in the window, the menu and the panels.
  - To settle: what else counts (transcript lines, voice names, note paths); how hidden text looks; whether the switch stays on after a restart.
- **Russian on mixed calls** (Next item 23). When one person on a call speaks Russian and the others Ukrainian, the Russian is recognised very badly.
  - **First, find out why** on real recordings: the meeting language set to Ukrainian, Auto keeping one language for a whole stretch, or the model.
  - **Then, what helps:** Russian among the meeting languages; a language of its own for the call's stream and for the microphone's; the language found for each phrase.
  - Related, kept apart: "Recognition as good as SuperWhisper's" (Next item 4) and "Investigate: the meeting language Auto mixes Ukrainian and English" above. The meeting languages are also being changed on branch `claude/next-meeting-language-e74e64`.
- **Ask for the microphone again** (Next item 3). Sometimes Shepit has asked for the microphone but isn't listed in System Settings → Privacy & Security → Microphone, so there is nothing to switch on.
  - **What:** when access is missing, Shepit shows a button that asks again, or says how to get Shepit back on the list.
  - **First, find out why it goes missing:** a changed signature, or a request that was never shown. macOS shows its prompt only while the answer is undetermined.
  - To weigh: resetting the entry with `tccutil` against the rule that security settings are changed by the user.
  - Related: the permissions in "A first-run wizard" above (Next item 6).
- **When each person spoke** (Next item 24). A meeting's page shows only each person's share in People, so the meeting's course can't be seen.
  - **What:** a timeline with a line per person in their avatar's colour, marking the stretches when they spoke. At a glance: who opened, who answered whom, the long monologues.
  - The percentage in People gets a hover hint that says what it is: today, the person's words out of all the meeting's words (`MeetingPage.PersonRow.share`).
  - **Before the spec:** an initiative of its own with much drawing, so several looks are drawn and chosen with the author first: a line per person or one shared strip, a scale in minutes, a click on a stretch that jumps to that place in the transcript.
  - Related: "Hints on hover, one kind across Shepit" above (Next item 16).

From the author, 2026-12-16:

- **Known bugs, fixed together** (Next item 3; the author, 2026-12-16: every known bug in one task, right after the three tasks already in work: Slack, Shepit's language, the next meeting's language). The plan splits it into tasks. The bugs stay described where they were found, each marked "Next item 3" there; this lists them by area. The three newest were seen on v0.10.0 (`main`), not on a branch in work, and are described here.
  - **Meetings:**
    - **A transcript started by hand didn't stop when the meeting ended** (new, v0.10.0). By design, one started by hand during a call Shepit watches stops with that call. One started before the call was seen becomes the call's once it is (`CallOffer.Session.ours` and `awaitsCall`).
      - **To find:** which case missed it. Candidates:
        - the app set to Off, or not watched at all: a Slack huddle in a build without Slack, or Meet in a browser other than Chrome;
        - the call never confirmed;
        - Not this call pressed earlier;
        - a transcript started before the app took the microphone at all: `awaitsCall` is set only when a holder is already there at Start.
    - **A meeting not split into people** (new, v0.10.0). Every other person's line stayed [Співрозмовники]. The transcript wasn't interrupted (no "⚠ Запис перервано" line), and the author saw no warning.
      - Speaker detection runs once, at Stop, over `call.wav`, and `cleanUpAudio` deletes the audio right after (`MeetingSession.swift`), so it can't be run again on that meeting.
      - **To find** from the meeting's row in `stats.sqlite` (`speakers`, `diarization_seconds`) which it was:
        - detection never ran: no speaker model, the call audio couldn't be kept, or no call lines;
        - it failed: the "Speakers not detected" notice on the panel, easy to miss;
        - it found no turns at all, for example from samples that aren't sound. On `slack-calls` (10faa62) such samples become silence before `call.wav`; 0.10.0 doesn't have that.
      - When detection places nobody, `CallOffer.readyDetail` just leaves out "N people", so nothing tells the author. Such a meeting must say so.
      - Not "Lines speaker detection could not place" (Next item 14): there detection ran and left some lines out.
      - **To settle with the author:** keeping call audio for a while, so speakers can be detected again. Call audio is confidential, so this is a privacy decision.
    - **«Увага на екран» at the end of two Ukrainian meetings** (new, v0.10.0), which nobody said. Most likely Whisper inventing words on the near-silence at the end. To find on the end of a recording, then drop there: the filler list, the silent tail, or the model's no-speech probability.
    - "Whisper's inventions on near-silence" above, moved here from "Cleaner meeting transcripts".
    - "Call offer: left open": speech in the first seconds after Start on a pre-join screen; the Teams pre-join title ignored in English only; the "Transcript ready" and "Call ended" panels shown with offers off; an empty transcript leaving its folder.
    - "Meetings: left open": notes edited by other tools; Locate note… comparing paths as written; `INSERT OR IGNORE` in `MeetingStore.add`.
    - "Query plans: left open": a failed `COMMIT` that doesn't put the notes back; the write lock taken on every open of a connection.
  - **Voices and People** ("Voices: left open"): Merge and rename not refusing You, and a failed change showing the note's path twice ("Store and structure"); the two label bugs ("Notes and labels"; no longer under "Later"); long names cut at the narrowest window ("Narrow window").
  - **Import names** ("Import names: left open"): a meeting recorded in another time zone; a meeting under a minute accepting any file.
  - **Dictations:** AppKit's reentrant table warning, Clear history at the moment a search starts, an app's missing icon remembered until restart, a closed window keeping the search ("Dictations look: left open"; no longer part of Next item 13); the old `history.log` left on disk ("Dictations and Dictionary: left open").
  - **Dictionary:** what was its own Next item, "Dictionary rule fixes" (a rule that takes away a sentence's capital letter, a refused rule's error that stays, a long phrase cut with no hint, «Foo» and «foo», a line break in a hand-edited replace value), and a rule refused by a hand edit of the last 2 s ("Dictionary look: left open"); a term twice in a hand-edited file, and text dragged in that equals a term ("Dictionary section" under "Dictations and Dictionary: left open").
  - **Window:** a minimized window's old Home ("Window shell: left open"); an arrow that names a step a click then skips ("Back and forward: left open").
  - **Microphone:** the whole of "Ask for the microphone again" above, no longer a Next item of its own.
  - **Tests:** the `UserDefaults` files the tests leave in `~/Library/Preferences` ("Back and forward: left open").
  - **Left out on purpose** (not bugs, or set aside by the author): checks that wait for calls, structure leftovers, performance points (they belong to Next item 5), "Set aside", Auto mixing Ukrainian and English, one voice split into two `Person N` (stays in Next item 14), entries cut mid-sentence (stays in Next item 8).

### The main window (decided 2026-11-11)

2026-10-27: the author reviewed the phase 3 screens (Settings → Meetings, Rename speakers prompts, Statistics). They work, but everything is a menu item followed by a small dialog. Shepit should be a program you can work in; the menu stays for quick actions only.

- **One window, not several.** The current Settings window grows into the main window: meetings, the call running now, dictation history, dictionary, statistics, settings.
- **The menu keeps quick actions:** copy the last dictation again, start and stop a meeting transcript, engine, mode and language. Add word, edit dictionary, reload settings and reload model also live in the window, where many things can be changed without reopening the menu each time.
- **The call running now** is shown in the window, with Start and Stop there too.
- **Meetings list:** which transcripts were made and when. Open one to read it.
- **Rename people in the window.** Opening a meeting shows its people (Person 1, Person 2, Person 3); each gets a name field.
- **A local database of meetings** next to the Markdown notes. The note stays the transcript itself (for Obsidian or Notion). The database keeps a link to the file, the name, the app (Zoom, Teams, Meet), the start time and the duration.
- **No search across transcripts.** Obsidian does that.
- **Voice prints, optional.** A setting to keep voice prints of named people so they are recognised in later meetings. The author can see the saved people and delete any of them, or all.
- **Import the same meeting's transcript** to take the participants' names from it. Files the author has: Teams `.vtt` and `.docx`, Zoom `.vtt`, Google Meet `.txt` written by a browser plugin.

Decided later the same day:
- A single line can be given to another person, and two people can be merged into one.
- The transcript is read only in the window; editing happens in Obsidian.
- Import takes names only. The Meet `.txt` format is done last, from a sample the author sends.
- Voice prints are off by default.
- A meeting whose note was moved or renamed stays in the list, marked "note not found", with a way to point at the file.
- The look is restrained, like macOS System Settings, plus an Appearance section in Settings with a colour choice.

The screens are in `docs/features/specs/2026-11-11-visual-style/`.

### Offer to record when a call starts (decided 2026-11-11)

2026-10-29: Shepit should notice a call in a meeting app, the way Zoom does, and offer a transcript already named after that call.

- **A floating panel**, not a macOS notification.
- **A call is detected by the microphone only** (decided 2026-11-12): a meeting app holding the microphone is a call, as other note takers do it. So the panel may already appear on the pre-join screen (Teams turns the microphone on there).
- **With a name found:** the panel shows the name and a Start button; one click starts, with no name dialog. **Without a name** (Zoom): the panel says "Zoom call" and has the same Start button.
- **Automatic start is a setting.** When on, the same panel shows a countdown bar and the transcript starts unless the author presses the stop button. When off, nothing is recorded without a click. This changes the earlier rule "it never starts on its own": it now starts on its own only when the author turned the setting on.
- **End of the call:** a panel says the transcript stops in a few seconds, with a countdown bar and a "Continue" button.
- **The offer hides after a number of seconds** set in Settings (default 15; 0 keeps it until a button is pressed).
- **Dismiss** applies to this call only.
- **Apps:** Teams, Zoom, Google Meet, Teams in a browser, Slack. FaceTime and Telegram if possible.
- **Calendar names** (EventKit) are not part of this; see below.

Design: `docs/features/specs/2026-11-12-call-offer-design.md`. Plan: `docs/features/plans/2026-11-12-call-offer.md`.

Built 2026-11-12 for Teams, Zoom and Meet in Chromium browsers. The microphone is watched by a once-a-second check: Core Audio's listeners reported nothing on a real call. Checked on real calls: the watch in all three apps, and the whole path (offer, stop countdown, empty transcript removed) in Zoom.

Still to probe with `Shepit call-watch` (it prints every app that takes or releases the microphone): Zoom and Meet joined by a link (pre-join screen), Slack, Teams in a browser, FaceTime, Telegram, Meet in Safari and Firefox. A browser's microphone belongs to one helper process for all its pages, so any page using it while a Meet tab is open counts as the call.

Already there from phase 3 (`MeetingApps.scan`, `MeetingTitle`, `MeetingNames`):
- Teams: the call window title.
- Google Meet (Chrome): the tab title `Meet: "name" – …`, or the name after the clock in the page's bottom bar ("17:09 | name"). A quick meeting shows only a code (`abc-defg-hij`), which is not a name.
- Zoom (`us.zoom.xos`): shows no meeting topic anywhere. The name comes from `meeting-names.json`: the name used last time at this weekday and time (±15 min, last 36 days), or a daily repeat; otherwise the recent names list.
- The mute state is read from each app (Teams and Zoom buttons, Zoom's Meeting menu, Meet's microphone button), so "is a call running" can use the same scan.

Everything stays local: no network, no calendar sign-in.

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

- **Real names read from the Teams or Meet window, or through the Graph API.** *Why not now:* fragile or needs company sign-in. Names from an imported transcript are planned above.
- **Meeting names from calendars.** *Why not now:* window titles, the Meet page, remembered names and the name dialog are enough so far. Option (2026-11-06): read macOS Calendar (EventKit) after the author adds their Google or Microsoft account in System Settings → Internet Accounts. Local only, no sign-in inside Shepit; the event that runs now gives the name. It would give Zoom calls a name the first time. To be discussed again after the offer panel works. On 2026-11-23 the author saw a Zoom call with no name and put the fix off (see "Call offer: left open"); this would be the fix.
- **Speaker labels live during the call.** *Why not now:* diarization needs the whole call to be accurate; labels come right after Stop.
- **On-screen live captions, meeting summaries.** *Why not now:* not needed for the notes; summaries would need a local LLM. Summaries are asked for again: see the last item of this list.
- **Only the meeting app's audio** instead of all system audio. *Why not now:* the app has to be picked per call; headphones and muting other sound work for now. Worth another look once Shepit knows which app the call is in.
- **Echo cancellation**, so speakers (not headphones) give clean attribution. *Why not now:* headphones solve it, and mic phrases that repeat the call within 5 s are dropped by their words (Test4: 17 of 19 repeats).
- **Names from a screenshot of Teams' speaker timeline** (the author, 2026-11-20). *Why not:* Shepit has no vision model, only speech models; it would need Apple's Vision text recognition for the names plus its own reading of the coloured bars by pixel, which breaks with any change of Teams' layout, zoom, theme or scroll, and a `.vtt` gives the same names with exact times. The author doubted it would work; set aside in the import names spec (`docs/features/specs/2026-11-20-import-names-design.md` §2). Worth another look only for meetings with the timeline and no transcript.
- **Paragraphs in the note file** (the author, 2026-12-03). *Why not:* the author chose to join lines only in the window: "We don't touch the notes; they stay, so that the link stays." Joining in the file would need the store to keep every line under a paragraph so that one could still be split (the transcript format spec §2, round 3); Obsidian keeps showing the note as short lines.
- **Finishing an interrupted session** after a quit or crash. *Why not now:* audio is deleted on purpose; the note keeps what was written.
- **Meeting summaries with a local model** (colleagues asked, 2026-11-27). *Why not now:* the lowest priority (the author, 2026-11-30). A paid cloud model is out: it costs money and sends the call away. A local model the user downloads, as the speech models are, would keep everything on the Mac. To discuss when it comes up.

### The name

- **A new name for Shepit** (2026-11-26). "Shepit" is taken by another Mac dictation app (icon and name spec §4). *Why not now:* none of three looks pleased the author: mythology, Ukrainian and Celtic; a second look; folklore, tales and Kyivan Rus'. SPT, the author's own idea, is weak as a name. Amergin stays the interim choice, and nothing is renamed until the name is final. A candidate from a colleague, and the author's own thought too (2026-11-27): iShepit.

### Statistics

- **A leaderboard among colleagues** (a colleague, 2026-11-27): who speaks with the richest vocabulary, as a game. *Why not:* it needs a server that keeps and shares people's numbers, against "Everything stays local" and the compliance it gives.

### Security and housekeeping

From the audit of 2026-10-06. The items about the old Lua tool (whisper-server, sox, curl, `killStale`, `serverPort`) went away with the native app.

- **Tighter file permissions** *(declined for now)*. Config and history are `0644` and their folders `0755`. The home folder is already closed to other users, so this is defence in depth. The data folder and its files are the owner's only since branch `meeting-page` (2026-12-10); `~/.config/dictation` stays as it is.
- **Recent menu reads the last 64 KB of history** (`History.tailBytes`); one huge transcript can push older ones out of the menu.
- **Pre-commit guard** against force-adding `tools/accuracy/recordings/`.
- **Checking GitHub for a new version** (the author, 2026-11-22; kept here on 2026-11-30). *Why not now:* it would be the first network call that isn't a model download the user asked for ("Everything stays local" in `CLAUDE.md`). Colleagues install Shepit from GitHub too since 2026-11-27, so the first reason (only the author installs) no longer holds, but the author keeps everything local. Perhaps later in another way, for example through the App Store, which checks for updates itself; before that, at most a Check for updates… button that reads `https://api.github.com/repos/ibatura/shepit/releases/latest` only when clicked.
- **Integration tests** for the running app (capture, engines, a long soak run): covered by unit tests and manual checks only.
- **Running the tests on GitHub** (the author, 2026-11-24). *Why not:* runners cost minutes, and `make test` runs everything on the author's Mac after every task. The one workflow makes the release.

## Minor ideas

Small things to come back to; none blocks the next part.

- **Clearer colours for the call panels' buttons** (the author, 2026-11-18). The panels shown when a transcript starts or ends (Start transcript, Not this call, Start now, Don't record, Keep recording, Stop now) could colour their buttons so the right one is quicker to find and press. To think over with the author.
- ~~**Highlight a person's lines in a meeting**~~ (the author, 2026-11-18): done on branch `voices` (2026-11-19), manual check L15.
- ~~**Delete a line, or all of a person's lines, from a meeting**~~: done on branch `voices` (2026-11-19), manual check L16. The author decided the window may delete lines (not edit them): Delete line at once, Delete all their lines… after a question. As asked (the author, 2026-11-19): Speaker detection sometimes makes a person of a single stray word (one "end", 0.01% of the words): the author wants to delete that line from the note, or at least delete every line of a person from the person's row in Meetings. This changes the transcript itself, which so far is read only in the window (decided 2026-11-11: editing happens in Obsidian), so it needs that decision first; the store's lines, words and samples would go with the note's entries.
- ~~**A better look for the Dictations section**~~ Done on branch `dictations-look` (2026-12-03): see "Next", item 3. (with the new look for dictation in "Next", 2026-11-30). The author has design remarks after trying it on 2026-11-16 (Task 4 of the Dictations and Dictionary plan) and wants the section to look better. To go through with the author; the section works as it is. Its spec was started on 2026-12-03; the remarks of 2026-11-16 were not remembered.
