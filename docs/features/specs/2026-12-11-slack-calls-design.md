# Slack huddles and calls: design

- **Date:** 2026-12-11
- **Status:** approved by the author on 2026-12-11, with the calls in §12; §4.1, §5 and §6 sharpened by the plan review the same day. Round 1 (§2) answered on 2026-12-11; the probes (§11) run with the author on two real DM huddles the same day. A huddle in a channel and the huddle window closed during a huddle are left for the manual checks (§10).
- **Place in the build order:** "Next" item 1 in `docs/future-ideas.md` ("Slack calls" under "New ideas"; the author, 2026-12-04: medium priority; 2026-12-09: item 1).
- **Builds on:**
  - the call offer design, `2026-11-12-call-offer-design.md` §4–§5: the microphone watch, `CallOffer`, the panel, the end of a call;
  - the settings review design, `2026-11-23-settings-review-design.md` §7: Auto · Offer · Off per call app, rules by meeting name;
  - the meetings design, `2026-11-14-meetings-design.md`: the call app as a `CallApp` from window detection to the note's `app:` line and `stats.sqlite`.

## 1. Intent

A Slack huddle can be recorded today only by hand: Start in the 🎙 menu or on Home records the microphone and everything the Mac plays. Nothing else knows it is a call:

- no panel offers a transcript when a huddle starts, and Settings → Meetings → Calls has no Slack row and no rules for it;
- the note has no name but the one typed, and no `app:` line; Statistics count the meeting under no app;
- the mute state is not read, so the author's speech while muted is not left out.

This part makes Slack a call app like Teams: the panel (Auto · Offer · Off and rules by meeting name), the huddle's name, the mute state, and `app: Slack` in the note.

## 2. Decided by the author

Before the spec:

- **Slack calls, medium priority** (2026-12-04), Next item 1 (2026-12-09).
- What the app needs and what to find out is in "Slack calls" under "New ideas" (2026-12-04).

Round 1 (2026-12-11), every answer the one recommended:

1. **A settings file written before this version gets Offer for Slack, as a new file** (recommended). Today such a file has no Slack in `callModes`, and a missing app reads as Off (`Settings.callMode(for:)`). So Slack huddles bring the panel right after the update, and Settings shows Slack as Offer: an app the file doesn't name reads as Offer, and Off only when the file says Off. A file from before 0.4.0 that lists its apps in `callApps` keeps the rest Off, as today.
2. **Slack in a browser comes later, with Next item 7** (recommended): item 7 makes one list of browsers and changes how tabs are looked at, and Slack's tab is one more kind of tab there. This branch stays with the Slack app.
3. **A call is a huddle, in a channel or a DM, once Slack shows its huddle controls** (recommended): Slack holding the microphone for 3 s is checked for the huddle's mute button, as a browser is checked for a Meet tab. A microphone test in Slack's settings and a recorded voice or video clip hold the microphone too, and bring nothing. The author: try this first; if it turns out hard, fall back to Slack holding the microphone for 3 s, as Teams and Zoom (a clip or a microphone test then brings an offer, and with Auto a transcript that is removed as empty).
4. **Version 0.11.0** (recommended): a new call app is more than a fix.

## 3. Goals, non-goals, anti-goals

- **Goals:**
  - a huddle in the Slack app (in a channel or a DM) brings the panel as Slack's choice in Settings → Meetings → Calls says, and rules by meeting name work for Slack;
  - the huddle's name, when Slack shows one; else "Slack call", or last time's name of a repeating huddle (`meeting-names.json`), as Zoom;
  - the mute state of the huddle's microphone, as for Teams;
  - `app: Slack` in the note, Slack in Statistics' meetings by app; Start in the 🎙 menu and on Home picks up a running huddle.
- **Non-goals:**
  - Slack in a browser: later, with Next item 7 (§2.2);
  - Telegram calls ("Later" under Next);
  - names from calendars ("Set aside");
  - Slack's own huddle notes or recordings.
- **Anti-goals:**
  - no change to how Teams, Zoom and Meet calls are found, named or muted;
  - a control that only reads as a mute button (Slack's "Mute conversation" and "Mute my microphone" checkboxes) is never taken for the microphone's, for Slack or for any other call (§6);
  - no network: everything is read from the Slack app on this Mac, through Accessibility, as for Teams.

## 4. What a Slack call is

### 4.1 The microphone

- Slack's audio helper holds the microphone: `com.tinyspeck.slackmacgap.helper`, Chromium's audio service, one process for the whole app (§11). Slack 4.52's app and all its helpers have IDs that start with `com.tinyspeck.slackmacgap`, so `CallSource(bundleID:)` matches that prefix, as Teams' does.
- On joining, Slack takes the microphone, lets it go after about 3 s and takes it again a second later (both huddles, §11). `CallOffer` counts unbroken seconds, so the offer may come about 4 s after joining instead of 3. While the microphone is released the call is not the current one, so a name lookup already running stops and one asked then does nothing: a call taken again with no name yet is asked its name again (the plan review, 2026-12-11).
- The same helper holds the microphone for a recorded voice clip (8 s in §11) and while Settings → Audio & video is open (12 s): reason enough for §4.2.

### 4.2 A huddle, not a clip

As the author chose (§2.3), Slack is checked as a browser is for Meet. After 3 s of holding the microphone, Shepit looks for the huddle's mute button in Slack's windows (a look as Start's, `MeetingApps.scan` down to the mute button). Found, it is a Slack call; not found, the look is repeated every 10 s while Slack holds the microphone. `CallOffer`'s check (`checkingMeet`, `.lookForMeet`, `.meetFound`) is made general: a source that is checked before it counts (a browser, Slack) asks for the look of its kind and is answered found or not.

A clip and the settings page show no huddle window and no huddle mute button (§11), so they bring nothing. If this turns out hard, Slack holding the microphone for 3 s is the call, as for Teams (§2.3).

### 4.3 The end of a call

As for every app, Slack releasing the microphone for 3 s. Slack keeps it while muted (40 s and 16 s muted, no release, §11), and lets it go at once when the author leaves the huddle; then the huddle window and its controls are gone too.

## 5. The name

- Slack opens a window of its own for a huddle, titled `<name> - <workspace> - Slack`. In both DM huddles of §11 the name was the other person's, as the DM is named; for a huddle in a channel it is likely the channel's (a manual check, §10). The huddle's name is that title's first part, before " - ".
- The huddle window is the Slack window that has the huddle's mute button (`MeetingTitle.Window.inCall`, as Teams' call window). It stays in Accessibility's list of windows when it is minimized, with its title and buttons (§11).
- Slack's main window is never the name: its title is the channel or DM on screen, which need not be the huddle's (`<name> (DM) - <workspace> - 13 new items - Slack`, with ` [Main]` at the end while a huddle window is open).
- No huddle window, an empty first part or a title with no " - ": "Slack call", and last time's name of a repeating huddle at this time, as Zoom.

## 6. The mute state

- The huddle window has a button "Mute microphone", which reads "Unmute microphone" while muted (depth 12, §11). `MeetingTitle.micMuted(byLabel:)` reads both already.
- Slack has two checkboxes that read as mute buttons today: "Mute conversation" in the main window, always there (depth 16), and "Mute my microphone" (when joining a huddle) on Settings → Audio & video, shown in the main window. `micMuted` takes any label that starts with "mute" as "the microphone is on". With Slack's windows scanned, a Teams call could watch one of them instead of its own button, and a Slack huddle could too.
- So in Slack's windows only a button counts as the mute control, not a checkbox: Slack's own mute control is a button, and both false ones are checkboxes.
- The walk over the call apps' windows is one breadth-first pass that stops at the first mute control, so Slack's windows would slow down the look for Teams' button, and Teams' tree the look for Slack's. A look for a call whose app is known (the check before a call counts, the name lookup, a transcript's mute watch) walks only that app's windows; Start by hand, which doesn't know the app, walks them all as before (the plan review, 2026-12-11).
## 7. Settings

- `CallApp.slack`, raw value and title "Slack": the `callModes` key, the rules' app, the `app:` line and the stored app. Settings → Meetings → Calls, the rule editor, Home's hint and Statistics list `CallApp.allCases`, so they follow.
- A file without Slack in `callModes` reads Slack as Offer (§2.1).
- `callApps` (before 0.4.0) accepts "Slack" with the others.

## 8. Slack in a browser

Later (§2.2): it goes to "Google Meet in other browsers" (Next item 7) as one more kind of tab, with its probe: a huddle's tab title, and which helper holds the microphone.

## 9. Structure

- **ShepitCore** (tests first): `CallApp.slack`; the `CallSource` prefix and the check before Slack counts (§4.2); the reading of a missing app in `callModes` (§2.1); `MeetingTitle.detect`: a Slack window with the mute button is a Slack call, named by its title's first part (§5).
- **The app:** `MeetingApps.callApps` gets "Slack" (its windows are scanned and its accessibility tree kept built, `AXManualAccessibility`); in Slack's windows only a button is a mute control (§6); the look for a huddle answers the check (§4.2).

## 10. Tests and manual checks

- **Tests:** `CallSource` for Slack's IDs; `MeetingTitle.detect` for a huddle window, a minimized one among others, the main window alone, an empty name; `CallOffer` for a Slack hold with and without a huddle, with the release and take again of §4.1, and Slack beside a Teams call; a settings file without Slack in `callModes` (§2.1); Settings' list of apps.
- **Manual checks** (letter H, in `docs/manual-test-checklist.md`):
  - a huddle in a DM brings the offer with the person's name; one in a channel, with the channel's name (not probed, §11);
  - Auto, and a rule by name, for Slack;
  - muted for 30 s: no "Call ended", and the note leaves out the muted time; the panel and the note with the huddle window minimized;
  - the huddle window closed (not left) during a huddle: whether the huddle goes on, and whether the offer and the mute state still work (not probed, §11);
  - a voice clip and Settings → Audio & video bring nothing;
  - a Teams call with Slack open reads Teams' own mute button;
  - Start by hand during a huddle, with Teams open: the huddle's name and `app: Slack`;
  - the note says `app: Slack`; Statistics count it under Slack; an old settings file shows Slack as Offer.

## 11. Probes

On 2026-12-11, Slack 4.52.171 (English), with `AXManualAccessibility` set, by `Shepit call-watch` and a probe of the tree that printed only its shape and the labels, every word outside a short list of interface words masked. No call content was read.

- **Outside a huddle:** one window, a small tree (about 700 elements, depth 25–28, one web area); a "Start huddle with <name>" button and a "Mute conversation" checkbox.
- **Two DM huddles with the author:**
  - the microphone: `com.tinyspeck.slackmacgap.helper` took it, let it go after about 3 s and took it again a second later (both times); it kept it through 40 s and 16 s muted, and let it go when the author left;
  - a second window opened, titled `<name> - <workspace> - Slack`, its first part the same as the DM's name; about 150 elements; "Leave Huddle" (depth 11), "Mute microphone" (depth 12) beside "Turn on camera", "Share your screen" and others; minimized, it stayed in the list of windows with all of these;
  - the main window had the huddle's bar ("Huddle with …", "Leave Huddle") but no mute button;
  - after leaving: one window again, and "Start huddle with <name>" back.
- **A voice clip:** the microphone for 8 s; no huddle window, no huddle button.
- **Settings → Audio & video:** the microphone for 12 s while it was open; shown in the main window, with a "Mute my microphone" checkbox (when joining a huddle).
- **Not probed:** a huddle in a channel; the huddle window closed rather than minimized (the author, 2026-12-11: later, as manual checks).

## 12. My calls (not confirmed one by one)

- The prefix `com.tinyspeck.slackmacgap` for Slack's app and helpers.
- The huddle is checked by its mute button, the same look as Start's, and not by "Leave Huddle", which the main window has too: one look instead of two. If the huddle window turns out to close during a huddle (§10), "Leave Huddle" in the main window is the fallback.
- The name is the huddle window's title before the first " - ": a name with " - " in it is cut there.
- In Slack's windows only a button is a mute control (§6), rather than more words that make a label not a microphone's ("conversation", "my"): the role tells them apart without a list of words to keep, in whatever language Slack shows (the author's is English).
- Manual checks get the letter H (huddle).

## 13. The state today

- `CallApp` has Teams, Zoom and Meet; `CallSource(bundleID:)` knows Teams' and Zoom's prefixes and the Chromium browsers; any other app holding the microphone is ignored.
- `MeetingApps.callApps` is Teams and Zoom (plus the browsers); Slack's windows are never looked at.
- `Settings.callMode(for:)` reads a missing app as Off; a new file gives every app Offer.
