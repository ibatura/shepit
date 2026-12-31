#!/usr/bin/env bash
# The Swift tests, kept off the author's own data (docs/process.md §8). `make test` runs them through this; `--filter`
# and `--skip` go to `swift test`. `--offline`, given first, shuts the network for the build and the tests (§7): packages
# come from this Mac's cache. Shepit finds its data through `Paths`, which here is a home of the tests' own: what
# they leave in it fails the run. A write into the author's folders is stopped by macOS's sandbox, which kills the
# process that writes. If that isn't the tests' own but one they started, the write is stopped and the run goes on.
set -euo pipefail
REPO="$(cd "$(dirname "$0")/.." && pwd)"
T="$(mktemp -d)"
trap 'rm -rf "$T"' EXIT
fail() { echo "FAIL: $*" >&2; exit 1; }
# The sandbox knows a folder by its real path only; one that isn't there yet has one too.
real() { python3 -I -c 'import os, sys; print(os.path.realpath(sys.argv[1]))' "$1"; }
data="$(real "$HOME/.local/share/dictation")"
config="$(real "$HOME/.config/dictation")"
models="$(real "$data/models")" # may be a link to another disk

# Of the author's, the tests see the downloaded models and whether a transcript is running.
mkdir -p "$T/home/.local/share/dictation" "$T/home/.config/dictation"
ln -s "$data/models" "$data/active-meeting" "$T/home/.local/share/dictation/"

# SwiftPM has a sandbox of its own, and one can't start inside another: it builds outside this one, in its own, and
# inside does without. With the network shut, the build is in a sandbox too, and does without its own.
network="" build=(swift build)
if [[ "${1:-}" == --offline ]]; then
  shift
  network="(deny network*)"
  build=(sandbox-exec -p "(version 1) (allow default) $network" swift build --disable-sandbox)
fi
"${build[@]}" --build-tests --package-path "$REPO/app"
status=0
DICTATION_HOME="$T/home" sandbox-exec -D DATA="$data" -D CONFIG="$config" -D MODELS="$models" -p "(version 1) (allow default) $network"'
  (deny file-write* (subpath (param "DATA")) (subpath (param "CONFIG")) (subpath (param "MODELS"))
    (with send-signal SIGKILL))' \
  swift test --skip-build --disable-sandbox --package-path "$REPO/app" "$@" 2>&1 | tee "$T/out" || status=$?

left="$(cd "$T/home" && find .local/share/dictation .config/dictation -mindepth 1 ! -type l)"
[[ -z "$left" ]] || fail "a test wrote where Shepit keeps the author's own data. This run had a home of its own, so nothing of theirs changed.
Give the test a temporary folder (docs/process.md §8). What it wrote, in the home folder:
$left"
# Killed, the tests stop without a word; a crash says its signal.
if grep -q "Test Suite" "$T/out" && ! grep -qE "Test run with|unexpected signal" "$T/out"; then
  fail "the tests broke off without a word, as they do when the guard on the author's own data kills them: a test tried to
write into the author's ~/.local/share/dictation or ~/.config/dictation, or among the downloaded models (docs/process.md §8). Nothing there changed."
fi
exit "$status"
