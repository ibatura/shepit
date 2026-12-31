# Google Meet in Canary, Safari, Firefox and Opera: design

- **Date:** 2026-12-27
- **Status:** first draft. The author's questions are answered (§2). Open: what only a real Meet call shows (§11.2), marked "unknown" where it matters.
- **Place in the build order:** "Google Meet in Canary, Safari, Firefox and Opera" in `docs/future-ideas.md`, "Next"; the author took it out of the order on 2026-12-27.
- **Builds on:**
  - the call offer design, `2026-11-12-call-offer-design.md` §4–§5: who holds the microphone, and the look for a Meet tab;
  - the Slack calls design, `2026-12-11-slack-calls-design.md` §4.2: a holder that is checked before it counts;
  - the known bugs design, `2026-12-18-known-bugs-design.md` §4.1: several holders at once, looked at one at a time;
  - the settings review design, `2026-11-23-settings-review-design.md` §7: Settings → Meetings → Calls.

## 1. Intent

A Google Meet call in Chrome brings the call panel. The same call in Chrome Canary, Safari, Firefox or Opera brings nothing: Shepit doesn't take those browsers' microphone for a call, or never reads their tabs (§13). A transcript has to be started by hand, and it doesn't end with the call.

This part makes a Meet call in those four work as in Chrome: the offer, the name, the mute state and the end. It also lets the author choose the browsers, and stops Shepit from looking for Meet again and again in a browser that uses the microphone for something else.

## 2. Decided by the author

Before the spec:

- **Which browsers** (2026-12-08): Chrome Canary, Safari, Firefox and Opera; not Chrome Beta. Edge, Brave, Arc and Chromium stay as they are.
- **Browsers in Settings** (2026-12-11): the supported ones are on by default; others can be switched on or off in Settings → Meetings → Calls.
- **One rules file per call app** (2026-12-11), and **Slack in a browser** (2026-12-11): written down with this task.

Asked one at a time:

1. **What goes into this branch** (2026-12-28, recommended): only the browsers, with their settings and the looks (§4). The rules files and Slack in a browser are two tasks after it.
2. **Which browsers Settings shows** (2026-12-28, recommended): the supported ones that are installed on this Mac, and Add browser… for another one (§8). Not every app macOS lists for web pages.
3. **Whether a supported browser can be switched off** (2026-12-28, recommended): yes, and Shepit then never reads its windows (§8).
4. **The look** (2026-12-28, the author's own): Google Meet's row opens, and the browsers are tiles in it across the whole width, pressed or not pressed, as Auto, Offer and Off are. None of the first three drawings (a section with switches, checkboxes, a menu). Drawings: `2026-12-27-meet-browsers-drawings.html`.
5. **How a pressed tile looks** (2026-12-28, recommended): grey, as the pressed one of Auto, Offer and Off beside it, not in the accent colour (round 2 of the drawings, "Tiles 2").

## 3. Goals, non-goals, anti-goals

- **Goals:**
  - a Meet call in Canary, Safari, Firefox or Opera gets the offer (Auto, Offer, Off and the rules, as Meet's choice says), the meeting's name, the mute state and the end, as in Chrome;
  - the browser that holds the microphone is the one searched for a Meet tab;
  - the author chooses in Settings which browsers count;
  - a browser that holds the microphone without a Meet tab costs next to nothing.
- **Non-goals:**
  - Chrome Beta and Dev, Vivaldi, Comet and others as supported browsers: they can be switched on (§8), but nobody has checked them on a call;
  - Meet installed as an app of its own (Chrome's "Install page as app", Safari's "Add to Dock"): its window belongs to another app than the browser. It goes to the backlog if the author uses it;
  - telling which page of a browser holds the microphone: macOS says only which process does;
  - what §4 leaves for later.
- **Anti-goals:**
  - Teams, Zoom, Slack and Meet in Chrome don't change: they were checked on real calls;
  - no offer for another page's microphone in a browser with no Meet tab;
  - nothing is read from a browser that is switched off;
  - no network, no browser extension.

## 4. What goes into this branch

The backlog's section had five pieces. The author's choice (2026-12-28):

| Piece | Where | Why |
|---|---|---|
| Meet in the four browsers, one list of browsers | here | the task |
| Browsers in Settings | here | it is the same list; without it a browser that misbehaves can't be switched off |
| A browser without Meet isn't looked at every 10 s | here | more browsers mean more such looks; a small change |
| One rules file per call app | a task of its own, right after | it moves the Teams, Zoom and Slack code and adds nothing to see. Alone, its review has one question (is everything as before?), and its calls are checked once. After this branch it is also known what a browser needs of such a file |
| Slack in a browser | a task of its own, after the rules files | it needs a probe of its own, and then it is one new file; Teams in a browser is the same work |

## 5. One list of browsers

- `CallSource.browsers` (bundle IDs of microphone holders) and `MeetingTitle.browsers` (app names) become one list. Each browser has the bundle ID of its app, its name on screen, and what holds its microphone.
- **On by default:** Google Chrome, Google Chrome Canary, Safari, Firefox, Opera, Microsoft Edge, Brave, Arc, Chromium.
- **A browser's windows** are those of the running app with that bundle ID, no longer of an app whose name starts with the browser's. By name, "Arc" also takes in macOS's own Archive Utility.
- **Bundle IDs,** read from the apps on this Mac: `com.google.Chrome`, `com.google.Chrome.canary`, `com.apple.Safari`, `org.mozilla.firefox`, `com.operasoftware.Opera`. Edge, Brave, Arc and Chromium keep the ones they have.

## 6. Whose microphone it is

- **By the app its program is in,** not by the holder's own bundle ID. Canary's helper has Chrome's ID, `com.google.Chrome.helper` (seen on a call, 2026-12-31), so the ID can't tell the two apart. Its program lies inside `Google Chrome Canary.app`, though, and that app's bundle ID is the browser's. The outermost app in the program's path counts.
  - Seen on calls in Canary and Opera (`com.operasoftware.Opera.helper`, in `Opera.app`); the helpers of Chrome and Comet lie in their apps the same way. Edge, Brave and Arc aren't installed here; Chromium keeps its helpers inside the app.
  - An added browser needs nothing more: its app is known.
- **Firefox:** unknown (§11.2); expected to be a program inside `Firefox.app`.
- **Safari:** unknown (§11.2). It may be Safari itself or WebKit's process, `com.apple.WebKit.GPU`. macOS starts one of those for every app that shows web pages (five ran on this Mac on 2026-12-27) and is the parent of each, so neither the ID nor the parent says whose it is. If it is that one, it is taken for Safari's while Safari runs, and Safari's Meet tab decides, as for every browser. Another WebKit app that uses the microphone while Safari has a Meet tab open would then bring an offer: the limit another page in Chrome has today.
- **The look goes to that browser alone.** Today a Meet tab in any browser counts for the microphone of any. The browser is kept with the call, so the name and the mute control are read there too, also by a start by hand during a call Shepit follows.
- **Two browsers at once** are two holders, each looked at by itself. The rest is as for any two calls (known bugs design §4.1).

## 7. What is read in a browser

- **The tabs.** Chrome's and Canary's are radio buttons in a tab group, at depth 8. Opera's are at depth 15, and those in a tab island at 17, in a plain group: today's look stops before both. Safari's are radio buttons too (`AXTabButton`), but at depth 2 and in no tab group: its only tab group holds the page. So today's look finds none of Safari's tabs. The look is changed to take tab buttons wherever the window has them, and still not to go into the page.
  - In Safari only some tabs have a title (40 of 176 in one window). Unknown: whether a Meet tab behind another one has it (§11.2).
  - A Meet tab behind another one keeps its title in Canary and Opera.
  - Firefox's tabs: unknown (§11.2).
- **The title.** `MeetingTitle.meet` cuts the browser's name off a window title, any browser's name and wherever it stands. A meeting called "Design - Architecture review" loses its end already in Chrome: " - Arc" is found in it, and the call is named "Design" (tried on the code, 2026-12-27; "Operations" goes the same way with Opera). Only the name of the window's own browser is cut, and only as a whole word after the page's title.
  - Safari and Opera add nothing to the page's title. Canary adds " – Google Chrome Canary", after Chrome's own marks ("– Microphone recording"). What Firefox adds: unknown (§11.2).
- **"Google Meet" alone** counts as a Meet tab with no name, but Meet's home page has that title too: two such tabs were open in the author's Chrome on 2026-12-27, so any page using the microphone there would bring an offer. In Canary and Opera the call's page never had that title: it was "Meet" while loading, then "Meet - <name>", before the microphone was taken. If Safari and Firefox are the same (§11.2), it stops counting.
- **The name on the page and the mute control** are read in the page, as in Chrome. In Canary and Opera both are there, with Chrome's words ("Turn off microphone"). Unknown for Safari and Firefox (§11.2).
- **No Meet tab.** After the three quick looks 3 s apart, the pause grows: 10, 20, 40, then 60 s, for as long as the browser holds the microphone. A look reads titles only. Not zero, as a Meet call can start in a browser whose other page already holds the microphone, and macOS then reports no change: that offer comes up to a minute late instead of never. The same rule goes for Slack, which holds the microphone without a huddle for 12 s at most.

## 8. Settings → Meetings → Calls

- **Google Meet's row** has an arrow after its name; a press on the name opens and closes it. Closed, its hint names the browsers that are on ("· in Google Chrome, Safari and Firefox"), where today's says "in Chrome, Edge, Brave or Arc". It is closed when the page opens.
- **The tiles** are as wide as the row lets them be, three beside each other, two in the narrowest window; the last line is filled to the edge. A press switches the browser on or off; a pressed one is grey, as in Auto, Offer and Off. Add browser… is the last tile.
- **The browsers shown** are the supported ones (§5) that are installed, and those the author added. One that isn't installed isn't shown.
- **Add browser…** is a menu of the other installed apps that open web pages, by macOS's own list. On this Mac that is Comet, but also Hammerspoon, iTerm and two test copies of Chrome, which is why the list isn't shown as rows.
- **An added browser** is a tile as the others, and × in it takes it off the list. A line under the tiles says that Shepit wasn't tried with it.
- **A browser the author adds** is matched by its app's bundle ID and name, which its `Info.plist` has, by the same rule as the others (§6). Another browser built on WebKit can't be told from Safari and isn't offered.
- **In the file:** `callBrowsers`, an object from bundle ID to `true` or `false`, with a supported browser only when it is off, and every added one: `{ "com.apple.Safari": false, "com.google.Chrome.beta": true }`. A browser supported later is then on without a change to the file, and builds before this one ignore the key. It is no path and no data of a call.
- **Off** means off everywhere: its windows aren't read by a start by hand either, and it isn't asked to keep its accessibility tree built. A transcript started by hand still records the call, without its name.
- **With Google Meet set to Off** the row still opens: a start by hand looks for the call's name whatever the choice is, and only in the browsers that are on.

## 9. Structure

- **ShepitCore** (tests first): the list of browsers with the rule for holders; `CallSource` with the browser of a checked Meet holder; `CallOffer` passing it to its looks, and the growing pause; `MeetingTitle.meet` with the window's browser; `callBrowsers` in `Settings`.
- **The app:** `MeetingApps` takes browsers by bundle ID, reads tab buttons wherever they are, and looks only in the browser asked for; `CallsSection` gets the browsers.
- Notes, databases and statistics don't change: the app stays `Meet`, and the browser isn't stored.

## 10. Tests and checks

**Tests:** the program paths seen (§11), Canary's helper with Chrome's ID among them, and those that must not match (Chrome Beta, a helper of an app that is no browser); titles of each browser, with invented names, "Architecture" and "Operations" among them; two browsers at once, one with Meet and one without; the growing pause; `callBrowsers` read, wrong and missing; a browser switched off.

**Auto checks** (Claude's, letter Z, in Shepit Check):

- the browsers in Settings: in English and Ukrainian, light and dark, the narrowest and the default window; what is installed is listed;
- a tile writes only its own browser to `settings.json`, and a supported one switched on again leaves the file;
- Add browser… lists the others, and an added one can be removed;
- the row closed: its hint names what is on, also with one browser and with none; the keyboard and VoiceOver reach the row and the tiles;
- Google Meet set to Off, and no Accessibility: what the screen says.

**Manual checks** (the author's, the same letter):

- a Meet call in each of Canary, Safari, Firefox and Opera: the offer with the name, muted for 30 s, the end;
- the same call with the Meet tab behind another tab;
- Meet in Chrome, Teams, Zoom and Slack: one call each, as before;
- a Meet tab open in Chrome while another browser uses the microphone for another page: no panel;
- a browser switched off: no panel, and a start by hand records.

## 11. Probes

### 11.1 Done without a call (2026-12-27, macOS 26.4)

Only counts, roles and depths were printed, no title.

- **Installed:** Chrome 159, Safari 27, Firefox 162, Comet 141; Chrome Canary and Opera since 2026-12-31. **Missing:** Edge, Brave, Arc and Chromium (not needed: they stay as they are).
- **Safari's window:** its title is the front tab's, without "Safari"; the tabs as in §7. No setting is needed for its tree: `AXManualAccessibility` isn't supported, and the page was in the tree all the same.
- **Chrome's:** the tabs at depth 8 in a tab group, all but a few with a title; the window's title ends with "Google Chrome" and the profile.

### 11.2 On real calls: with the author

**Canary and Opera, 2026-12-31** (Canary 162, Opera 142; one call each, nobody else in it; words masked):

| | Canary | Opera |
|---|---|---|
| Holds the microphone | `com.google.Chrome.helper`, in `Google Chrome Canary.app` | `com.operasoftware.Opera.helper`, in `Opera.app` |
| Shepit 0.15.0 takes it for | Meet's (Chrome's) | no call |
| Before joining | holds it, some 16 s before the call | holds it, up to 16 s before the call |
| Muted | keeps it (46 s) | keeps it (some 25 s) |
| After leaving | lets go within 2 s | lets go within 3 s |
| Window title in the call | "Meet - <name> – Microphone recording – Google Chrome Canary" | "Meet - <name>" |
| Tab behind another one | keeps its title | keeps its title |
| Mute button, clock with the name | both in the page | both in the page, each twice |
| A look at the whole window | 0.1 s | 0.1–0.2 s |

- With Meet's tab behind, both show a small window of Meet's with the mute button in it. Canary's has the call's title; Opera's has another one.
- The event's name had no " - " in it, so that case is known from the code only.

**Safari and Firefox:** not done yet.

**Unknown until then,** for each browser:

1. the process that holds the microphone, and whether it holds it on the screen before joining;
2. whether it keeps it while muted, and lets go of it at the end;
3. the title of the window and the tab before joining and in the call, and what the browser adds to it;
4. whether the Meet tab still has its title behind another tab;
5. whether the mute button and the meeting's name are in the page's tree, how deep, and how long the look takes.

**What runs:** `Shepit call-watch` (process IDs, bundle IDs and times; it reads no audio and no title), with `DICTATION_HOME` set to an empty folder, and a probe that prints the shape of the window with every word that isn't the interface's masked. The author's Shepit keeps running and is left alone.

**Before:** the author signs in to Google in each browser, and makes one calendar event with a Meet link and an invented name with " - " in it. Nobody else joins.

**In each browser, one after another,** with no other call running:

1. open the event's Meet link, allow the microphone, and wait 15 s on the screen before joining;
2. join; 20 s;
3. mute with Meet's button; 40 s; unmute;
4. open an empty tab in front of Meet; 15 s; go back;
5. leave the call; 10 s; close the tab.

The same in Comet, if the author has time: it shows whether an added browser works by the general rule (§8).

## 12. My calls (not confirmed one by one)

- The growing pause up to 60 s for a browser without Meet (§7), rather than no more looks at all.
- A holder belongs to the app its program is in (§6), rather than to the one its bundle ID names.
- WebKit's process counts as Safari's (§6), rather than asking macOS whose it is: the only call for that is private, and the App Store build ("Next") couldn't use it.
- `callBrowsers` keeps the supported browsers that are off and the added ones (§8).
- Vivaldi, named in today's list of window names but not among the microphone's, isn't supported by default: it never brought an offer.
- The checks get the letter Z.

## 13. The state today

Read in the code of 0.15.0; not seen on a call in the four browsers.

- **The microphone:** `CallSource(bundleID:)` takes a browser's by a case-sensitive prefix: Chrome (so Canary, Beta and Dev too), Edge, Brave, Arc, Chromium. Safari's, Firefox's and Opera's are no call.
- **The windows:** `MeetingApps.apps()` takes a running app whose name starts with one of nine names; `scan` then reads tabs only when the name is exactly one of them. "Google Chrome Canary" passes the first and not the second: its tabs aren't read, and its windows are walked whole, as a Teams window is.
- **Any browser's Meet tab** counts for any browser's microphone: `.lookFor(.meet)` doesn't say which browser asks.
- **A start by hand** already names a Meet call in Safari, Firefox or Opera when its tab is in front, if the window's title reads as Meet's.
- **No Meet tab:** four looks in the first 12 s, then one every 10 s with no end (`CallOffer.lookRetry`). Each has up to 2 s and visits up to 600 elements a window.
- **Settings:** Meet has one row; its hint names Chrome, Edge, Brave and Arc.
