# Slack huddles and calls: design

- **Date:** 2026-12-11
- **Status:** first draft. Round 1 (§2) is asked; §4–§6 wait for the probes on a real huddle and call (§11).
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

Round 1 (asked 2026-12-11; answers to be written here):

1. **A settings file written before this version** has no Slack in `callModes`, and a missing app reads as Off (`Settings.callMode(for:)`), while a new file gives every app Offer.
   - **A. Offer, as a new file** (recommended): Slack huddles bring the panel right after the update, and Settings shows Slack as Offer. An app the file doesn't name reads as Offer; Off only when the file says Off. A file from before 0.4.0 that lists its apps in `callApps` keeps the rest Off, as today.
   - B. Off: nothing changes until the author sets Slack in Settings → Meetings → Calls.
2. **Slack in a browser** (app.slack.com in Chrome and the others).
   - **A. Later, with Next item 7** (recommended): item 7 makes one list of browsers and changes how tabs are looked at; Slack's tab is one more kind of tab there. This branch stays with the Slack app.
   - B. In this branch: a second kind of tab to look for, as Meet's, on today's two browser lists.
3. **What counts as a call.**
   - **A. A huddle, in a channel or a DM, once Slack shows its huddle controls** (recommended): Slack holding the microphone for 3 s is checked for the huddle's mute button, as a browser is checked for a Meet tab. A microphone test in Slack's settings and a recorded voice or video clip hold the microphone too, and bring nothing.
   - B. Slack holding the microphone for 3 s, as Teams and Zoom: simpler, but a clip or a microphone test brings an offer (with Auto, a transcript that is removed as empty).
4. **Version:** **0.11.0** (recommended): a new call app is more than a fix.

## 3. Goals, non-goals, anti-goals

- **Goals:**
  - a huddle in the Slack app (in a channel or a DM) brings the panel as Slack's choice in Settings → Meetings → Calls says, and rules by meeting name work for Slack;
  - the huddle's name, when Slack shows one; else "Slack call", or last time's name of a repeating huddle (`meeting-names.json`), as Zoom;
  - the mute state of the huddle's microphone, as for Teams;
  - `app: Slack` in the note, Slack in Statistics' meetings by app; Start in the 🎙 menu and on Home picks up a running huddle.
- **Non-goals:**
  - Slack in a browser, if round 1 says later (§2.2);
  - Telegram calls ("Later" under Next);
  - names from calendars ("Set aside");
  - Slack's own huddle notes or recordings.
- **Anti-goals:**
  - no change to how Teams, Zoom and Meet calls are found, named or muted;
  - a control that only reads as a mute button (Slack's "Mute conversation") is never taken for the microphone's, for Slack or for any other call (§6);
  - no network: everything is read from the Slack app on this Mac, through Accessibility, as for Teams.

## 4. What a Slack call is

### 4.1 The microphone

Which process holds the microphone, as `CallWatch` sees it, is the first probe (§11). Slack 4.52 (Electron) has the bundle ID `com.tinyspeck.slackmacgap` and one helper ID, `com.tinyspeck.slackmacgap.helper`, for all its helpers; one of them is Chromium's audio service, which likely holds it. `CallSource(bundleID:)` matches the prefix `com.tinyspeck.slackmacgap`, as Teams' does.

### 4.2 A huddle, not a clip

With round 1's A (§2.3), Slack is checked as a browser is for Meet: after 3 s of holding the microphone, a look for Slack's huddle mute button; found, it is a Slack call; not found, the look is repeated every 10 s while Slack holds the microphone (`CallOffer`'s `checkingMeet`, made general: the look is for the source's kind of call).

### 4.3 The end of a call

As for every app, Slack releasing the microphone for 3 s. That holds only if Slack keeps the microphone while muted (probe, §11); Teams, Zoom and Meet in Chrome do. If Slack lets it go while muted, a muted author would get "Call ended" mid-huddle; then the end is the huddle's controls gone instead, decided after the probe.

## 5. The name

The window title is the channel or DM on screen, which need not be the huddle's: the author can read another channel during a huddle (2026-12-11: `<name> (DM) - <workspace> - 8 new items - Slack`). So the name comes from the huddle's own controls, as Meet's comes from the page's bottom bar: the channel's or the DM's name next to the huddle's mute button, or a huddle window's title if Slack opens one (probe, §11). Not found: "Slack call", and last time's name of a repeating huddle at this time, as Zoom.

## 6. The mute state

- The huddle's microphone button's label (probe, §11), read by `MeetingTitle.micMuted(byLabel:)` with the others.
- Slack's main window has a checkbox "Mute conversation" (2026-12-11, at depth 16). Today it reads as "the microphone is on": `micMuted` takes any label that starts with "mute". With Slack's windows in the scan, a Teams call could watch that checkbox instead of its own button. So "conversation", "channel" and "thread" join the words that make a label not the microphone's ("tab", "site", "notifications", …).
- The scan takes the first mute button of any call app's window; with Slack running beside a Teams call that is a race. The mute button is taken from the call's own app when it is known.

## 7. Settings

- `CallApp.slack`, raw value and title "Slack": the `callModes` key, the rules' app, the `app:` line and the stored app. Settings → Meetings → Calls, the rule editor, Home's hint and Statistics list `CallApp.allCases`, so they follow.
- A file without Slack: round 1 (§2.1).
- `callApps` (before 0.4.0) accepts "Slack" with the others.

## 8. Slack in a browser

Round 1 (§2.2). If later, it goes to "Google Meet in other browsers" (Next item 7) as one more kind of tab, with its probe: a huddle's tab title, and which helper holds the microphone.

## 9. Structure

- **ShepitCore** (tests first): `CallApp.slack`; the `CallSource` prefix; the reading of a missing app in `callModes` (§2.1); `MeetingTitle`: the huddle's name from the texts around its controls, the words that are not a microphone's (§6); `CallOffer`: the huddle check (§4.2).
- **The app:** `MeetingApps.callApps` gets "Slack" (its windows are scanned and its accessibility tree kept built, `AXManualAccessibility`); the look for a huddle; the mute button from the call's own app.

## 10. Tests and manual checks

- **Tests:** `CallSource` for Slack's IDs; `micMuted` for Slack's labels and "Mute conversation"; the huddle's name from the texts found by the probe; `CallOffer` for a Slack hold with and without a huddle; a settings file without Slack (§2.1); Settings' list of apps.
- **Manual checks** (letter H, in `docs/manual-test-checklist.md`): a huddle in a DM and in a channel brings the offer with its name; Auto and a rule by name for Slack; muted for 30 s, no "Call ended", and the note leaves out the muted time; a microphone test and a clip bring nothing (with §2.3 A); a Teams call with Slack running reads Teams' own mute button; the note says `app: Slack`, Statistics count it under Slack.

## 11. Probes

Found on 2026-12-11, outside a huddle (Slack 4.52.171, with `AXManualAccessibility` set): one window; Slack's tree is built and small (697 elements, depth 25, 59 buttons, one web area); the window title reads `<name> (DM) - <workspace> - 8 new items - Slack`; a "Start huddle with <name>" button and a "Mute conversation" checkbox.

With the author, during a real huddle and a real call (`Shepit call-watch`, and a probe of the tree that prints only its shape, the labels with every other word masked):

- which process takes the microphone, and whether it keeps it while muted for 30 s;
- the huddle's controls: the mute button's label muted and not, its depth, the texts around it (is the channel or DM named), and whether a huddle window opens and what its title is;
- a huddle in a channel and in a DM; a Slack call, if Slack still has calls apart from huddles;
- a microphone test in Slack's settings and a voice clip: does Slack take the microphone, and for how long.

## 12. My calls (not confirmed one by one)

- The prefix `com.tinyspeck.slackmacgap` (the app's and the helpers' bundle IDs), if the probe shows a helper holding the microphone.
- "Conversation", "channel" and "thread" make a label not a microphone's, in every app.
- Manual checks get the letter H (huddle).

## 13. The state today

- `CallApp` has Teams, Zoom and Meet; `CallSource(bundleID:)` knows Teams' and Zoom's prefixes and the Chromium browsers; any other app holding the microphone is ignored.
- `MeetingApps.callApps` is Teams and Zoom (plus the browsers); Slack's windows are never looked at.
- `Settings.callMode(for:)` reads a missing app as Off; a new file gives every app Offer.
