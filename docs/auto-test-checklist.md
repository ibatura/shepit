# Auto test checklist: Shepit

Claude's checks on a running build (`scripts/try.sh --check`), done before the author is asked to look: what needs no call, no voice and no judgement of the look. The author's checks are in `docs/manual-test-checklist.md`. How both fit in the work is in `docs/process.md` (§8).

- **Sections:** one per part, with the part's letter; a number is used once across both lists.
- **Result:** ✅ or ❌ with the date, the commit and what showed it (a screenshot, a file, a log line). Empty means not checked yet. Reading the code is not a check.
- **Can't be done by Claude:** the check moves to the manual list, with why.

No part has auto checks yet: the first are written with the next part's spec.
