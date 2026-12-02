# Dictation's new look: design

- **Date:** 2026-12-01
- **Status:** approved by the author on 2026-12-01.
- **Place in the build order:** "Next" item 3 in `docs/future-ideas.md`, "A new look for dictation" (the author, 2026-11-30: as soon as possible). This part is the dictation panel. The Dictations section is the next part (§2).
- **Builds on:**
  - the visual style, `docs/features/specs/2026-11-11-visual-style/`: native first, system materials and fonts, SF Symbols, light and dark from the system, one accent colour, red kept for recording;
  - the call offer's panel (`CallPanel`), whose family the new panel joins;
  - the icon and name design, `2026-11-25-icon-and-name-design.md`, whose rhombus becomes the panel's meter;
  - the settings review, `2026-11-23-settings-review-design.md`, which put the panel's settings in Dictation's Panel, Panel look, and Panel texts and timing parts.
- **Drawings:** `2026-12-01-dictation-look-drawings.html` in this folder, rounds 1 and 2.

## 1. Intent

Dictation is Shepit's oldest part, and it looks it. The panel shown while dictating is a dark box drawn by hand. It covers Listening, Transcribing, Done and the notices, with emoji in its titles and red bars on the right. Next to the redesigned window and the call panel, it looks as if it came from another app. It also has 15 look settings, and most of them only make sense for a box drawn by hand.

This part redraws the panel in the style of the window and the call panel. It becomes a card in system material, light or dark with macOS, and the menu bar's rhombus is its live meter. A second style, Minimal, is a small capsule with only the meter and the time. The notices move to the new card, with SF Symbols in place of emoji. The look settings shrink to the ones that still mean something.

## 2. Decided by the author

- **A new look for dictation comes next, as soon as possible** (2026-11-30). The panel comes first. The Dictations section comes with it or after it, which this spec settles.
- **Direction A: a card like the call panel** (2026-12-01, recommended). It was one of the three directions in round 1:
  - A, the card;
  - B, a capsule with the draft above it;
  - C, today's layout restyled.

  The author: "very beautiful, great".
- **Round 1's other recommendations are taken as written** (2026-12-01). The author: "I also like everything you wrote in the points."
  - **The panel stays at the bottom centre, with the Position setting** (Bottom, Top, Center) (recommended). The top right belongs to the call panel, and both can be on screen during a meeting.
  - **The look settings go, except Show panel, Live draft, Position and Timer** (recommended). With a system material, colours and opacity no longer mean anything. An old `settings.json` that still has the removed keys loads with no error.
  - **The titles are in English, like the rest of the app** (recommended): Listening, Transcribing…, Done. The custom Ukrainian texts go.
  - **The notices go in the new card, with SF Symbols instead of emoji** (recommended).
  - **The Dictations section is a part of its own, right after the panel** (recommended), so the panel comes sooner.
- **A second style, Minimal, proposed by the author** (2026-12-01). It is chosen in the settings, and the card (A) stays the default. Minimal is round 1's B without text: a capsule with the rhombus meter and the running time. It shows no live draft. The author: "Option A will be our main one, and in the settings you can choose a minimalist display. That's option B, but without text: just the little icon with the equaliser, and the time running. No live draft." Its details were settled in round 2 (§5).
- **Minimal as drawn in round 2** (2026-12-01, all four recommended):
  - its states are the red rhombus with the time, then the grey wave with the time stopped, then a checkmark;
  - its notices show in the card;
  - Live draft is greyed out under Minimal, and its engine doesn't run;
  - Style (Card · Minimal) is chosen in Settings → Dictation → Panel, with Card as the default.

## 3. Goals, non-goals, anti-goals

**Goals**
- The dictation panel looks like part of Shepit: system material and font, light or dark with macOS, the rhombus as its meter, no emoji.
- Two styles, Card (the default) and Minimal, chosen in Settings → Dictation → Panel.
- Every notice Shepit shows through the panel uses the new card, each with its SF Symbol.
- Fewer settings: only the ones that still mean something with the system look.

**Non-goals**
- The Dictations section (the next part).
- What dictation does: the hotkeys, the engines, pasting, the sounds, and how the live draft is made.
- The call panel and the menu bar icon, which stay as they are.

**Anti-goals**
- No settings for colour, opacity, font or size. The system decides, including Reduce transparency and Increase contrast in Accessibility.
- The panel never takes the focus or the mouse, as today. A dictation must not move the focus away from the text it is pasted into.
- Nothing is drawn by hand where SwiftUI gives it.

## 4. The card

- **Layout.**
  - One header line: the meter on the left, then the title, then the time on the right (when Timer is on).
  - Below it, the live draft's tail in secondary text, two lines at most.
  - The card uses the call panel's material (`.regularMaterial`), corner radius (12) and padding (14).
- **States:**
  - **Recording:** the red rhombus moves with the voice; the title is "Listening"; the time runs.
  - **Transcribing:** the rhombus is a grey wave; the title is "Transcribing…"; the time stops at the recording's length; the draft stays.
  - **Done:** a checkmark in the accent colour replaces the rhombus; the title is "Done"; the body is the tail of the pasted text. The card hides after 1 s, as today.
  - **Notice:** the notice's symbol and its title on up to three lines, with its detail on up to two lines below and no time. The card hides after 2.5 s, or 5 s with a detail, as today.
- **The meter** is the menu bar's rhombus at 20 pt: 7 columns of bars, with the heart in the middle. The columns move in mirrored pairs, so the rhombus keeps its shape. Each pair follows one of four spectrum bands, from the middle out. Each pair's height scales around the middle from 45% to 100% with its band's level. It is the system red while recording and secondary grey while transcribing.

## 5. Minimal

As drawn in round 2:

- **A capsule** in the same material as the card. It holds the rhombus meter, and the time when Timer is on.
- **States:**
  - **Recording:** the red rhombus and the running time.
  - **Transcribing:** the grey wave; the time stops.
  - **Done:** a checkmark in place of the rhombus. The time stays, so the capsule doesn't change size. It hides after 1 s.
- **Notices** show in the card, as with Card, because they carry words.
- **The live draft counts as off everywhere under Minimal.**
  - Its engine doesn't run during a dictation, and its model isn't loaded when Shepit starts.
  - Home doesn't ask to download its model.
  - The Live draft switch is greyed out, with "Minimal shows no draft." Its value stays in the file, so going back to Card brings the draft back as it was.
- **The choice:** Style (Card · Minimal) in Settings → Dictation → Panel, with Card as the default. Preview shows the chosen style.

## 6. Notices

Every `panel.message` names its symbol, and the emoji leave the texts:

| Notice | Symbol |
|---|---|
| Copied | `doc.on.clipboard` |
| Config reloaded | `arrow.clockwise` |
| History cleared, Statistics cleared | `trash` |
| A word added to the dictionary (`wrong → right`) | `book` |
| Meeting transcript started | `record.circle` |
| Transcript ready | `checkmark.circle` |
| Transcript is finishing, Empty meeting transcript removed | `info.circle` |
| Meeting transcript not started, the last transcript interrupted, not added to the list, any error, and the dictation's and the meeting transcript's own notices (below) | `exclamationmark.triangle` |

The dictation's and the meeting transcript's own notices come from `ShepitCore` as text, and nearly all of them are problems:
- "Nothing recognized";
- "Recording failed: …";
- "Text copied — allow Accessibility for Shepit to paste it";
- "Meeting transcript stopped: …";
- "Speakers won't be detected: …".

With Show panel off, only the notices show, as today. A notice's text stays as it is, without its emoji. The plan lists each call site with its symbol.

**Over a dictation** (the end-of-branch review, 2026-12-02, the author's pick): a notice that comes during a recording or a transcription shows for a while, and the panel goes back to the dictation, which goes on ("Config reloaded", a meeting's notice, the microphone lost mid-dictation). The dictation's own notices that end it ("Nothing recognized", "Cancelled", "Transcription failed") take the panel's place and hide it. The failed audio's path is shown from home (`~/…`), not with the account's name.

## 7. Settings

- **Settings → Dictation → Panel:** Show panel, Style (Card · Minimal), Live draft, Position, Timer, and Preview. The Panel look part and the Panel texts and timing part go.
- **`overlayStyle` in `settings.json`:**
  - it keeps `position` and `showTimer`;
  - it gains `look`, `"card"` or `"minimal"`, with `"card"` as the default;
  - it drops 13 keys: `width`, `opacity`, `backgroundColor`, `textColor`, `fontSize`, `listeningText`, `transcribingText`, `doneText`, `showMeter`, `meterColor`, `bars`, `doneSeconds`, `messageSeconds`.

  A file that still has them loads with no error: validation reads only the keys it knows. `examples/settings.json` and `README.md` follow.

## 8. Structure

- **`ShepitCore`:**
  - `OverlayStyle` with three keys, and their validation;
  - `OverlayLayout`: the frame for each style and position, the meter's column heights from the bands, and the time's text;

  All of these are tested.
- **The app:** `OverlayPanel` keeps its `NSPanel`, which ignores the mouse and never becomes key. Its hand-drawn `OverlayView` is replaced by SwiftUI views: the card, the capsule and the rhombus meter.

## 9. Tests and manual checks

**Tests** (`ShepitCore`, written first):
- **Settings:**
  - a file with all 15 of today's `overlayStyle` keys loads with no error, and keeps `position` and `showTimer`;
  - `look` defaults to `card`; `"minimal"` is read; any other value is an error that names `overlayStyle.look`;
  - `examples/settings.json` still passes its test.
- **The live draft under Minimal:** Home's missing models leave out the live draft's model under Minimal, as they do when Live draft is off.
- **The meter:**
  - 7 column heights from the bands;
  - each mirrored pair is equal;
  - each height stays between 45% and 100% of its column, at silence and at the loudest level.
- **The layout:**
  - the frame for the card and the capsule at each position, on a screen whose origin isn't zero;
  - the time's text (0:05, 1:00, 12:34).
- **The notice symbols** (in the app's tests): each names an SF Symbol that exists.

**Manual checks** (numbered in `docs/manual-test-checklist.md` when the plan is written):
1. Card: recording with a draft, transcribing, done, in light and in dark.
2. Minimal: the same three states; with Timer off, only the rhombus.
3. The meter: it follows the voice, still when silent, full when loud; the wave while transcribing.
4. Minimal: no draft is made (the dictation's row in `stats.sqlite` has 0 preview requests), and switching back to Card brings it back.
5. The three positions, over a full-screen app and on a second screen.
6. Reduce transparency, Increase contrast and Reduce motion.
7. The notices: Copied, Config reloaded, a word added, a meeting started and an error, in both styles and with Show panel off.
8. The focus: a dictation into a text field still pastes there, and a click lands through the panel.
9. Preview in each style.
10. An old `settings.json` with every look key: Shepit starts, and Settings shows the new Panel part.

**A test command:** `Shepit overlay-test` shows each state in each style, the way `panel-test` shows the call panel's. It lets the author and Claude look without dictating.

## 10. My calls (not confirmed one by one)

- **The card's width is 420 pt** (today 560; the call panel 320), so that two lines of draft hold a sentence's tail. It is checked at the gate.
- **The fonts:** the title in `.headline` and the draft in `.body`, in secondary colour. The time uses monospaced digits, so it doesn't jitter.
- **Showing and hiding:** a 0.15 s fade-in, with no slide; the call panel slides because it comes from the screen's edge. The panel hides at once, as today (the plan review, 2026-12-01: a fade-out raced a new recording). With Reduce motion, there is no fade and the wave is a still grey rhombus.
- **The notice symbols live in the app, not in `ShepitCore`** (the plan review, 2026-12-01). The controller's notices all take the warning symbol (§6), so it needn't name one.
- **A notice's title may take three lines, and a notice shows no time** (the plan review, 2026-12-01): "Text copied — allow Accessibility for Shepit to paste it" was cut to one line at 420 pt.
- **A missing microphone** ("…not found — using the system default") was shown as the draft's first text. It is a notice like any other (the thermo-nuclear review, 2026-12-02, the author's pick): over the recording for a while in both styles, and alone with Show panel off.
- **Timer off in Minimal** leaves only the rhombus in the capsule.
- **The key's name** is `overlayStyle.look`, since `overlayStyle.style` would repeat itself.
- **Under Minimal, the live draft counts as off everywhere** (§5): its model isn't preloaded, and Home doesn't ask for it. The author asked only that no draft be shown. It follows that nothing should make one.
- **`Shepit overlay-test`** (§9), like `panel-test` and `menubar-test`.
- **Version 0.5.0.** Thirteen settings keys go, and dictation looks different, as with the settings review's 0.4.0. It is confirmed in the plan.

## 11. The state today

- **`OverlayPanel`** (AppKit, with a hand-drawn `OverlayView`):
  - the background is `#141414` at 0.88 opacity, with corner radius 14 and white text, always dark;
  - the titles use emoji: "🔴 Слухаю · 0:12", "⏳ Розпізнаю…", "✓ Готово";
  - the body is the tail of the live draft, on two lines;
  - on the right are 10 red bars, 6 pt wide, updated every 0.06 s from `Spectrum.bands`;
  - it is 560 pt wide, at the bottom, top or centre of the screen with the focused window, 80 pt from the edge;
  - its level is `.statusBar`, and it ignores the mouse;
  - Done stays for 1 s, and a notice for 2.5 s, or twice that with a detail.
- **`OverlayStyle`** has 15 keys, and the author's file has only the defaults.
- **The notices** go through the same panel, with emoji in their texts: 📋 Copied, 🗑 History cleared, 📖 wrong → right, ⚠ Meeting transcript not started, ⏺ Meeting transcript started.
- **Settings → Dictation** has three parts for the panel: Panel, Panel look, and Panel texts and timing.
