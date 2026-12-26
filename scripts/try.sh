#!/usr/bin/env bash
# Run this checkout's Shepit without installing it, with settings and data of its own in build/home.
# It is signed as the installed one, so macOS gives it the permissions Shepit already has.
# Usage: scripts/try.sh [--calls | --check] [--new | --first]
#   (none)   beside the installed Shepit: hotkeys ⌃⌥⌘Space, ⌃⌥⌘D, ⌃⌥⌘M; calls aren't watched
#   --calls  in place of the installed Shepit (quit it first): the usual hotkeys, and calls are offered
#   --check  for Claude's own checks: a copy named "Shepit Check" with its own app id, which reads nothing of the
#            installed Shepit's and has none of its permissions; its data is in build/check, and it downloads models
#            only from this Mac (tests/model-server.py)
#   --new    start over with empty data
#   --first  start over as a new person: no models, no dictionary, no settings but what a copy needs
set -euo pipefail

REPO="$(cd "$(dirname "$0")/.." && pwd)"
H="${DICTATION_HOME:-$HOME}" INSTALLED="${DICTATION_HOME:-$HOME}" # the installed Shepit's: only read here
TRY="$REPO/build/home"
CHECK="$REPO/build/check" CHECK_APP="$REPO/build/check/Shepit Check.app"
DATA=".local/share/dictation"
calls=0 check=0 new=0 first=0
usage() { echo "Usage: scripts/try.sh [--calls | --check] [--new | --first]" >&2; exit 2; }
for arg in "$@"; do
  case "$arg" in
    --calls) calls=1 ;;
    --check) check=1 ;;
    --new) new=1 ;;
    --first) new=1 first=1 ;;
    *) usage ;;
  esac
done
[[ $calls$check != 11 ]] || usage
# The installed one's settings and models are looked for in the copy's own folder, so none are found.
[[ $check == 0 ]] || H="$CHECK/home" TRY="$CHECK/home"

if pgrep -f "^$REPO/build/Shepit.app/Contents/MacOS/Shepit" >/dev/null; then
  echo "The last try of this checkout still runs: quit it first (its menu → Quit)." >&2; exit 1
fi
if [[ $check == 1 ]] && pgrep -fl "/build/check/Shepit Check.app/Contents/MacOS/Shepit" >&2; then
  echo "Shepit Check runs already, from this checkout or another: they share the app id, so only one at a time." >&2; exit 1
fi
if [[ $calls == 1 ]] && pgrep -f "^$H/Applications/Shepit.app/Contents/MacOS/Shepit" >/dev/null; then
  echo "Quit the installed Shepit first: both would offer the same call." >&2; exit 1
fi

[[ $new == 0 ]] || rm -rf "$TRY"
mkdir -p "$TRY/.config/dictation" "$TRY/$DATA"
[[ $first == 0 ]] || mkdir "$TRY/$DATA/models" # an empty one: the next start without --first doesn't fill it
[[ $first == 1 || -f "$TRY/.config/dictation/dictionary.json" ]] || cp "$REPO/examples/dictionary.json" "$TRY/.config/dictation/"
# Clones: they take no space, and deleting a model in the tried Shepit leaves the installed one's alone.
[[ -d "$TRY/$DATA/models" || ! -d "$H/$DATA/models" ]] || cp -Rc "$H/$DATA/models" "$TRY/$DATA/models"
python3 -I - "$REPO/examples/settings.json" "$H/.config/dictation/settings.json" "$TRY/.config/dictation/settings.json" "$calls" "$H/Applications/Shepit.app" "$first" "$check" <<'PY'
import json, os, sys
example, real, tried, calls, app, new_person, check = sys.argv[1:]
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
if new_person == "1":
    # Shepit Check is an app of its own: there the two shared ones are a new person's as well.
    needed = [*mods, "callModes"] + ([] if check == "1" else ["launchAtLogin", "accentColor"])
    settings = {key: settings[key] for key in needed}
json.dump(settings, open(tried, "w"), ensure_ascii=False, indent=2)
PY
[[ "${DICTATION_SKIP_DEPS:-}" == "1" ]] && exit 0

SHEPIT_NO_INSTALL=1 "$REPO/scripts/build-app.sh"

# A starting Shepit deletes the audio left in the temporary folder, which every copy shares.
if [[ -e "$INSTALLED/$DATA/active-meeting" ]]; then
  echo "The installed Shepit is making a transcript: try again when it has finished." >&2; exit 1
fi
if [[ $check == 1 ]]; then
  rm -rf "$CHECK_APP"
  [[ $new == 0 ]] || defaults delete dev.shepit.ShepitCheck 2>/dev/null || true # the window's place and last page
  cp -Rc "$REPO/build/Shepit.app" "$CHECK_APP"
  plist="$CHECK_APP/Contents/Info.plist"
  plutil -replace CFBundleIdentifier -string dev.shepit.ShepitCheck "$plist"
  plutil -replace CFBundleName -string "Shepit Check" "$plist"
  plutil -replace CFBundleDisplayName -string "Shepit Check" "$plist"
  # In the app itself: however the copy is opened again, it never gets the installed one's data, nor its temporary
  # folder, where a starting Shepit deletes audio. macOS takes that folder from this variable, not from TMPDIR.
  plutil -replace LSEnvironment -json "$(python3 -I -c 'import json, sys; print(json.dumps({"DICTATION_HOME": sys.argv[1], "DIRHELPER_USER_DIR_SUFFIX": "dev.shepit.ShepitCheck"}))' "$TRY")" "$plist"
  plutil -replace ShepitModelServer -string "http://127.0.0.1:8750" "$plist"
  plutil -replace NSAppTransportSecurity -json '{"NSAllowsLocalNetworking": true}' "$plist"
  codesign --force --sign - "$CHECK_APP"
  open -n -g "$CHECK_APP"; sleep 5
  open -g "$CHECK_APP" # the second open shows its window; computer use sees the copy only while the window is open
  echo "Running Shepit Check ($(git -C "$REPO" rev-parse --short HEAD)), app id dev.shepit.ShepitCheck, data in build/check/home."
  echo "Quit it when the checks are done: kill $(pgrep -f "^$CHECK_APP/Contents/MacOS/Shepit")"
  exit 0
fi

open -n --env DICTATION_HOME="$TRY" "$REPO/build/Shepit.app"
echo "Running build/Shepit.app ($(git -C "$REPO" rev-parse --short HEAD)), data in build/home."
echo "In it, leave alone: Restart Shepit (opens it with the installed one's data), Launch at login and Accent colour (shared by both)."
