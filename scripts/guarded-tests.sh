#!/usr/bin/env bash
# The Swift tests, kept off the author's own data (docs/process.md §8). `make test` runs them through this; arguments go
# to `swift test`. Shepit finds its data through `Paths`, which here is a home of the tests' own: what they leave in it
# fails the run. A write that goes round `Paths` is stopped by macOS's sandbox, which kills the tests.
set -euo pipefail
REPO="$(cd "$(dirname "$0")/.." && pwd)"
T="$(mktemp -d)"
trap 'rm -rf "$T"' EXIT
fail() { echo "FAIL: $*" >&2; exit 1; }
# The sandbox knows a folder by its real path only; one that isn't there yet has one too.
real() { python3 -I -c 'import os, sys; print(os.path.realpath(sys.argv[1]))' "$1"; }
data="$(real "$HOME/.local/share/dictation")"
config="$(real "$HOME/.config/dictation")"

# Of the author's, the tests see the downloaded models and whether a transcript is running.
mkdir -p "$T/home/.local/share/dictation" "$T/home/.config/dictation"
ln -s "$data/models" "$data/active-meeting" "$T/home/.local/share/dictation/"

# SwiftPM has a sandbox of its own, and one can't start inside another: it builds outside this one, in its own, and
# inside does without.
swift build --build-tests --package-path "$REPO/app"
status=0
DICTATION_HOME="$T/home" sandbox-exec -D DATA="$data" -D CONFIG="$config" -p '(version 1) (allow default)
  (deny file-write* (subpath (param "DATA")) (subpath (param "CONFIG")) (with send-signal SIGKILL))' \
  swift test --skip-build --disable-sandbox --package-path "$REPO/app" "$@" 2>&1 | tee "$T/out" || status=$?

left="$(cd "$T/home" && find .local/share/dictation .config/dictation -mindepth 1 ! -type l)"
[[ -z "$left" ]] || fail "a test wrote where Shepit keeps the author's own data. This run had a home of its own, so nothing of theirs changed.
Give the test a temporary folder (docs/process.md §8). What it wrote, in the home folder:
$left"
[[ "$status" == 0 ]] || grep -q "Test run with" "$T/out" || fail "the tests broke off. If nothing above says why, the guard on the author's own data killed them:
a test tried to write into ~/.local/share/dictation or ~/.config/dictation without Paths (docs/process.md §8). Nothing there changed."
exit "$status"
