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
run <<< 'echo "Test run with 2 tests failed"; exit 3' && fail "failed tests passed"
grep -q "FAIL" "$T/out" && fail "failed tests were taken for a write into the author's data"

# The tests go on after a write, as code that ignores its error does.
run <<< 'echo x > "$DICTATION_HOME/.config/dictation/new file.json"; exit 0' && fail "a write through Paths passed"
says ".config/dictation/new file.json"
for file in .local/share/dictation/meeting-names.json .local/share/dictation/models/b.bin .config/dictation/new.json; do
  run <<< "echo x > \"\$HOME/$file\"; exit 0" && fail "a write to $file passed"
  says "the guard on the author's own data killed them"
done
[[ "$(cd "$HOME" && find . -type f | sort | tr '\n' ' ')" == "./.local/share/dictation/meeting-names.json ./.local/share/dictation/models/a.bin " &&
  "$(cat "$data/meeting-names.json")" == mine ]] || fail "the author's data changed"
echo "guard tests passed"
