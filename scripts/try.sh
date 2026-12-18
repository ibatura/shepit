#!/usr/bin/env bash
# Run this checkout's Shepit without installing it, with settings and data of its own in build/home.
# It is signed as the installed one, so macOS gives it the permissions Shepit already has.
# Usage: scripts/try.sh [--calls] [--new]
#   (none)   beside the installed Shepit: hotkeys ⌃⌥⌘Space, ⌃⌥⌘D, ⌃⌥⌘M; calls aren't watched
#   --calls  in place of the installed Shepit (quit it first): the usual hotkeys, and calls are offered
#   --new    start over with an empty build/home
set -euo pipefail

REPO="$(cd "$(dirname "$0")/.." && pwd)"
H="${DICTATION_HOME:-$HOME}" # the installed Shepit's: only read here
TRY="$REPO/build/home"
DATA=".local/share/dictation"
calls=0 new=0
for arg in "$@"; do
  case "$arg" in
    --calls) calls=1 ;;
    --new) new=1 ;;
    *) echo "Usage: scripts/try.sh [--calls] [--new]" >&2; exit 2 ;;
  esac
done

if pgrep -f "^$REPO/build/Shepit.app/Contents/MacOS/Shepit" >/dev/null; then
  echo "The last try of this checkout still runs: quit it first (its menu → Quit)." >&2; exit 1
fi
if [[ $calls == 1 ]] && pgrep -f "^$H/Applications/Shepit.app/Contents/MacOS/Shepit" >/dev/null; then
  echo "Quit the installed Shepit first: both would offer the same call." >&2; exit 1
fi

[[ $new == 0 ]] || rm -rf "$TRY"
mkdir -p "$TRY/.config/dictation" "$TRY/$DATA"
[[ -f "$TRY/.config/dictation/dictionary.json" ]] || cp "$REPO/examples/dictionary.json" "$TRY/.config/dictation/"
# Clones: they take no space, and deleting a model in the tried Shepit leaves the installed one's alone.
[[ -d "$TRY/$DATA/models" || ! -d "$H/$DATA/models" ]] || cp -Rc "$H/$DATA/models" "$TRY/$DATA/models"
python3 -I - "$REPO/examples/settings.json" "$H/.config/dictation/settings.json" "$TRY/.config/dictation/settings.json" "$calls" "$H/Applications/Shepit.app" <<'PY'
import json, os, sys
example, real, tried, calls, app = sys.argv[1:]
first = not os.path.exists(tried)
settings = json.load(open(example if first else tried))
mine = json.load(open(real)) if os.path.exists(real) else {}
if first:
    settings["callRules"] = []
    for key in ("theme", "interfaceLanguage", "microphone", "engines"):
        if key in mine: settings[key] = mine[key]
# macOS keeps these two for every copy of Shepit: another value here would change the installed one's.
settings["launchAtLogin"] = os.path.isdir(app) and mine.get("launchAtLogin", True)
settings["accentColor"] = mine.get("accentColor", "system")
mods = {"hotkey": ["alt"], "addWordHotkey": ["ctrl", "alt"], "meetingHotkey": ["ctrl", "alt"]}
for key, usual in mods.items():
    settings[key]["mods"] = usual if calls == "1" else ["ctrl", "alt", "cmd"]
modes = settings["callModes"]
if calls == "0" or set(modes.values()) == {"off"}:
    settings["callModes"] = dict.fromkeys(modes, "offer" if calls == "1" else "off")
json.dump(settings, open(tried, "w"), ensure_ascii=False, indent=2)
PY
[[ "${DICTATION_SKIP_DEPS:-}" == "1" ]] && exit 0

SHEPIT_NO_INSTALL=1 "$REPO/scripts/build-app.sh"

# A starting Shepit deletes the audio left in the temporary folder, which every copy shares.
if [[ -e "$H/$DATA/active-meeting" ]]; then
  echo "The installed Shepit is making a transcript: try again when it has finished." >&2; exit 1
fi
open -n --env DICTATION_HOME="$TRY" "$REPO/build/Shepit.app"
echo "Running build/Shepit.app ($(git -C "$REPO" rev-parse --short HEAD)), data in build/home."
echo "In it, leave alone: Restart Shepit (opens it with the installed one's data), Launch at login and Accent colour (shared by both)."
