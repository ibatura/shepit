#!/usr/bin/env bash
# How scripts/guarded-tests.sh keeps the Swift tests off the author's data, against a temporary HOME and a made-up `swift`.
set -euo pipefail
REPO="$(cd "$(dirname "$0")/.." && pwd)"
T="$(mktemp -d)"
trap 'rm -rf "$T"' EXIT
export HOME="$T/home" TESTS="$T/tests"
data="$HOME/.local/share/dictation"
mkdir -p "$data/models" "$HOME/.config/dictation" "$T/bin"
echo model > "$data/models/a.bin"; echo mine > "$data/meeting-names.json"
printf '#!/bin/sh\n[ "$1" = build ] || . "$TESTS"\n' > "$T/bin/swift"
chmod +x "$T/bin/swift"; export PATH="$T/bin:$PATH"
fail() { echo "FAIL: $*" >&2; cat "$T/out" >&2; exit 1; }
run() { cat > "$TESTS"; "$REPO/scripts/guarded-tests.sh" > "$T/out" 2>&1; }
says() { grep -qF -- "$1" "$T/out" || fail "it doesn't say: $1"; }

# The tests see the models and a running transcript, and nothing else of the author's.
touch "$data/active-meeting"
run <<< 'cd "$DICTATION_HOME/.local/share/dictation" && [ -e models/a.bin ] && [ -e active-meeting ] && [ ! -e meeting-names.json ]' ||
  fail "good tests didn't pass"
rm "$data/active-meeting"
run <<< '[ ! -e "$DICTATION_HOME/.local/share/dictation/active-meeting" ]' || fail "a transcript is running, by the tests"
for end in "Test run with 2 tests failed" "error: Exited with unexpected signal code 5"; do
  run <<< "echo 'Test Suite started'; echo '$end'; exit 3" && fail "failed tests passed"
  grep -q "FAIL" "$T/out" && fail "taken for a write into the author's data: $end"
done

# The tests go on after a write, as code that ignores its error does.
run <<< 'echo x > "$DICTATION_HOME/.config/dictation/new file.json"; exit 0' && fail "a write through Paths passed"
says ".config/dictation/new file.json"
# The models are on another disk.
mv "$data/models" "$T/disk"; ln -s "$T/disk" "$data/models"
for file in '$HOME/.local/share/dictation/meeting-names.json' '$HOME/.config/dictation/new.json' '$DICTATION_HOME/.local/share/dictation/models/b.bin'; do
  run <<< "echo 'Test Suite started'; echo x > \"$file\"; exit 0" && fail "a write to $file passed"
  says "the guard on the author's own data kills them"
done
[[ "$(cd "$HOME" && find . -type f | sort | tr '\n' ' ')" == "./.local/share/dictation/meeting-names.json " && "$(ls "$T/disk")" == a.bin &&
  "$(cat "$data/meeting-names.json")" == mine ]] || fail "the author's data changed"
echo "guard tests passed"
