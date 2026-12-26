#!/usr/bin/env bash
# The settings and data scripts/try.sh gives a tried build, against a temporary HOME. No build, nothing is opened.
set -euo pipefail
REPO="$(cd "$(dirname "$0")/.." && pwd)"
T="$(mktemp -d)"
trap 'rm -rf "$T"' EXIT
export DICTATION_HOME="$T/home" DICTATION_SKIP_DEPS=1
# No app is looked for, built, signed or opened; `open` writes down what it got.
mkdir -p "$T/bin"
for name in codesign sleep defaults; do printf '#!/bin/sh\n' > "$T/bin/$name"; done
printf '#!/bin/sh\nexit 1\n' > "$T/bin/pgrep"
printf '#!/bin/sh\necho "$@" >> "%s/opened"\n' "$T" > "$T/bin/open"
chmod +x "$T/bin/"*; export PATH="$T/bin:$PATH"
fail() { echo "FAIL: $*" >&2; exit 1; }

# A copy of the checkout, so a build/home in use isn't touched.
mkdir -p "$T/repo/scripts" "$T/home/.config/dictation" "$T/home/.local/share/dictation/models" "$T/home/Applications/Shepit.app"
cp "$REPO/scripts/try.sh" "$T/repo/scripts/"; cp -R "$REPO/examples" "$T/repo/"
mine="$T/home/.config/dictation/settings.json"
tried="$T/repo/build/home/.config/dictation/settings.json"
echo '{"launchAtLogin":false,"accentColor":"red","theme":"dark","meetingsFolder":"/vault","callModes":{"Teams":"auto"},"callRules":[{"app":"Teams","match":"contains","text":"x","then":"auto"}]}' > "$mine"
before="$(cat "$mine")"
echo model > "$T/home/.local/share/dictation/models/a.bin"
is() { python3 -I -c 'import json,sys; s=json.load(open(sys.argv[1])); sys.exit(not eval(sys.argv[2]))' "$tried" "$1" || fail "$1"; }

"$T/repo/scripts/try.sh"
is 's["launchAtLogin"] is False and s["accentColor"] == "red" and s["theme"] == "dark"' # shared by every copy, or just the look
is 's["meetingsFolder"].startswith("~/.local/share/dictation") and s["databasesFolder"] == "~/.local/share/dictation"'
is 's["callRules"] == [] and set(s["callModes"].values()) == {"off"}'
is 'all("cmd" in s[k]["mods"] for k in ("hotkey", "addWordHotkey", "meetingHotkey"))'

"$T/repo/scripts/try.sh" --calls
is 's["callModes"]["Teams"] == "offer" and not any("cmd" in s[k]["mods"] for k in ("hotkey", "addWordHotkey", "meetingHotkey"))'

rm "$T/repo/build/home/.local/share/dictation/models/a.bin"
[[ -f "$T/home/.local/share/dictation/models/a.bin" ]] || fail "deleting a tried model deleted the installed one"
[[ "$(cat "$mine")" == "$before" ]] || fail "the installed Shepit's settings changed"

# Claude's copy gets nothing of the installed Shepit's: not the look, not the models.
tried="$T/repo/build/check/home/.config/dictation/settings.json"
"$T/repo/scripts/try.sh" --check
is 's["launchAtLogin"] is False and s["accentColor"] == "system" and s["theme"] != "dark"'
is 's["callRules"] == [] and set(s["callModes"].values()) == {"off"} and "cmd" in s["hotkey"]["mods"]'
[[ ! -e "$T/repo/build/check/home/.local/share/dictation/models" ]] || fail "Claude's copy has the installed one's models"
"$T/repo/scripts/try.sh" --check --calls 2>/dev/null && fail "--check with --calls was accepted"

# The copy's own app id, data and temporary folder are in the copy itself, and none is opened while a transcript records.
printf '#!/bin/sh\nmkdir -p "%s/repo/build/Shepit.app/Contents"; cp "%s/app/Resources/Info.plist" "%s/repo/build/Shepit.app/Contents/"\n' "$T" "$REPO" "$T" > "$T/repo/scripts/build-app.sh"
chmod +x "$T/repo/scripts/build-app.sh"
touch "$T/home/.local/share/dictation/active-meeting"
DICTATION_SKIP_DEPS=0 "$T/repo/scripts/try.sh" --check 2>/dev/null && fail "a copy was opened while a transcript records"
[[ ! -e "$T/opened" ]] || fail "open ran while a transcript records"
rm "$T/home/.local/share/dictation/active-meeting"
DICTATION_SKIP_DEPS=0 "$T/repo/scripts/try.sh" --check >/dev/null 2>&1 || fail "--check didn't open the copy"
value() { plutil -extract "$1" raw "$T/repo/build/check/Shepit Check.app/Contents/Info.plist"; }
[[ "$(value CFBundleIdentifier)" == dev.shepit.ShepitCheck && "$(value CFBundleName)" == "Shepit Check" ]] || fail "the copy's id or name"
[[ "$(value LSEnvironment.DICTATION_HOME)" == "$T/repo/build/check/home" ]] || fail "the copy's data folder"
[[ "$(value LSEnvironment.DIRHELPER_USER_DIR_SUFFIX)" == dev.shepit.ShepitCheck ]] || fail "the copy's temporary folder"
[[ "$(value ShepitModelServer)" == http://127.0.0.1:* ]] || fail "the copy would download from the internet"
grep -q "ShepitModelServer\|NSAppTransportSecurity" "$T/repo/build/Shepit.app/Contents/Info.plist" && fail "the key is in the app itself"
[[ "$(grep -c "Shepit Check.app" "$T/opened")" == 2 ]] || fail "the copy is opened twice, to show its window"

# A new person's start: none of the installed one's models or dictionary, also at the next start, and few settings.
"$T/repo/scripts/try.sh" --check --first
is 'set(s) == {"hotkey", "addWordHotkey", "meetingHotkey", "callModes"} and "cmd" in s["hotkey"]["mods"]'
tried="$T/repo/build/home/.config/dictation/settings.json"
"$T/repo/scripts/try.sh" --first
is 'set(s) == {"hotkey", "addWordHotkey", "meetingHotkey", "callModes", "launchAtLogin", "accentColor"} and s["launchAtLogin"] is False and s["accentColor"] == "red"'
[[ ! -e "$T/repo/build/home/.config/dictation/dictionary.json" ]] || fail "a new person has a dictionary"
"$T/repo/scripts/try.sh"
[[ -z "$(ls "$T/repo/build/home/.local/share/dictation/models")" ]] || fail "a new person has models"

# The models' server gives out the models and nothing else of this Mac's.
mkdir "$T/served"; echo model > "$T/served/ggml-silero.bin"; echo secret > "$T/secret"
port=$((20000 + RANDOM % 20000)) # another checkout's test may run at the same time
python3 -I "$REPO/tests/model-server.py" --models "$T/served" --port $port 2>/dev/null & server=$!
trap 'kill $server 2>/dev/null || true; rm -rf "$T"' EXIT
from="http://127.0.0.1:$port/ggml-org/whisper-vad/resolve/main"
[[ "$(curl -sL --retry 20 --retry-delay 0 --retry-max-time 10 --retry-connrefused "$from/ggml-silero.bin")" == model ]] || fail "the server didn't give a model"
for path in "/$T/secret" "../secret" "%2e%2e/secret"; do
  [[ "$(curl -sL --path-as-is -o /dev/null -w '%{http_code}' "$from/$path")" == 404 ]] || fail "the server gave out $path"
done

# With no Shepit installed there is no login item to keep, and none is made.
rmdir "$T/home/Applications/Shepit.app"; rm "$mine"
"$T/repo/scripts/try.sh" --new
is 's["launchAtLogin"] is False and s["accentColor"] == "system"'

echo "try tests passed"
