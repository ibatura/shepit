# Auto test checklist: Shepit

Claude's checks on a running build (`scripts/try.sh --check`), done before the author is asked to look: what needs no call, no voice and no judgement of the look. The author's checks are in `docs/manual-test-checklist.md`. How both fit in the work is in `docs/process.md` (§8).

- **Sections:** one per part, with the part's letter; a number is used once across both lists.
- **Result:** ✅ or ❌ with the date, the commit and what showed it (a screenshot, a file, a log line). Empty means not checked yet. Reading the code is not a check.
- **Can't be done by Claude:** the check moves to the manual list, with why.

## Known bugs

What was fixed in 0.14.1, after the part.

| # | Scenario | Expected | Result |
|---|---|---|---|
| J23 | Settings → Meetings, "Rules by meeting name": a rule of an app that is Off and one of an app that isn't, the window at its narrowest and at its default size, in English and in Ukrainian, Language for each meeting on and off; type a name | The whole name shows and can be typed, with Save beside it; no menu or button is cut off, nor in the apps' rows above; "then" is on one line | ✅ 2026-12-26, 2429f3b, invented rules, all eight cases. Before (0.14.0): ❌, the name had no width left even at 1076 pt |
| J24 | The call panel with Language for each meeting on (`Shepit panel-test`), in English and in Ukrainian, also with Auto-detect picked on the menu | Both buttons show their whole names beside the language menu | ✅ 2026-12-26, b02f2ea (the panel hasn't changed since) |
| J25 | Two rules; type a name in the second without saving; ↑; ↓; then remove the first | The typed name goes with its rule, still with Save, and isn't written to settings.json | ✅ 2026-12-26, 2429f3b; also: Add rule while typing leaves the cursor in the field |
| J26 | Add rule, type a name, Enter, remove the rule, Add rule | The new rule's name is empty, with no Save | ✅ 2026-12-26, 2429f3b |
