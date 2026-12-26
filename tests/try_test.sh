#!/usr/bin/env bash
# The settings and data scripts/try.sh gives a tried build, against a temporary HOME. No build, nothing is opened.
set -euo pipefail
REPO="$(cd "$(dirname "$0")/.." && pwd)"
T="$(mktemp -d)"
trap 'rm -rf "$T"' EXIT
export DICTATION_HOME="$T/home" DICTATION_SKIP_DEPS=1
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
tried="$T/repo/build/home/.config/dictation/settings.json"

# With no Shepit installed there is no login item to keep, and none is made.
rmdir "$T/home/Applications/Shepit.app"; rm "$mine"
"$T/repo/scripts/try.sh" --new
is 's["launchAtLogin"] is False and s["accentColor"] == "system"'

echo "try tests passed"
