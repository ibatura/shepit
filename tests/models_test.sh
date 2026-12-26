#!/usr/bin/env bash
# scripts/download-models.sh goes on where Shepit's own download was stopped (first-run wizard design §5), with a HOME
# and a curl of its own: nothing is downloaded, and no real model is touched.
set -euo pipefail
REPO="$(cd "$(dirname "$0")/.." && pwd)"
T="$(mktemp -d)"
trap 'rm -rf "$T"' EXIT
fail() { echo "FAIL: $*" >&2; exit 1; }

# The script with manifests of invented files, and a curl that "downloads" a file's own name.
mkdir -p "$T/repo/scripts/models" "$T/bin" "$T/home/.local/share/dictation/models"
cp "$REPO/scripts/download-models.sh" "$T/repo/scripts/"
line() { printf '%s  %s\n' "$(printf '%s' "$(basename "$1")" | shasum -a 256 | cut -d' ' -f1)" "$1"; }
line ggml-silero-v6.2.0.bin > "$T/repo/scripts/models/ggml.sha256"
line a/weights.bin > "$T/repo/scripts/models/silero-vad.sha256"
line b/weights.bin > "$T/repo/scripts/models/diarization.sha256"
cat > "$T/bin/curl" <<'EOF'
#!/bin/sh
while [ "$1" != -o ]; do shift; done
printf '%s' "$(basename "$3")" > "$2"
EOF
chmod +x "$T/bin/curl"

models="$T/home/.local/share/dictation/models"
mkdir -p "$models/silero-vad.part/a" # what a broken download of Shepit's leaves
echo half > "$models/silero-vad.part/a/weights.bin"
HOME="$T/home" PATH="$T/bin:$PATH" "$T/repo/scripts/download-models.sh" --skip-large --with-meetings > /dev/null \
  || fail "a broken download of Shepit's stops the script"
[[ "$(cat "$models/silero-vad/a/weights.bin")" == weights.bin && -f "$models/silero-vad/.complete" ]] || fail "the model isn't whole"
[[ ! -e "$models/silero-vad.part" && -f "$models/diarization/.complete" ]] || fail "something is left, or missing"
echo "models tests passed"
