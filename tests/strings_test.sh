#!/usr/bin/env bash
# The string catalogs (interface language design §5.5): scripts/build-strings.sh and scripts/strings.py on made-up
# catalogs in a temporary folder, then the real catalogs against the debug build `swift test` just made.
set -euo pipefail
REPO="$(cd "$(dirname "$0")/.." && pwd)"
T="$(mktemp -d)"
trap 'rm -rf "$T"' EXIT
strings() { python3 -I "$REPO/scripts/strings.py" "$@"; }
fail() { echo "FAIL: $*" >&2; [[ ! -f "$T/out" ]] || cat "$T/out" >&2; exit 1; }

# A made-up app: one source file per target, the strings the debug build would write for them, and their catalogs.
python3 -I - "$T/good" <<'EOF'
import json, sys
from pathlib import Path
app = Path(sys.argv[1])
unit = lambda text: {"stringUnit": {"state": "translated", "value": text}}
plural = lambda one, few, many: {"variations": {"plural": {
    "one": unit(one), "few": unit(few), "many": unit(many), "other": unit(few)}}}
files = {
    "ShepitCore/Pages.swift": ["Start transcript", "1 meeting", "%lld meetings"],
    "ShepitEngines/Engine.swift": ["%@ said %lld words"],
    "Shepit/About.swift": ["Version %lld"],
}
for name, keys in files.items():
    source = app / "Sources" / name
    source.parent.mkdir(parents=True, exist_ok=True)
    source.write_text("")
    data = app / ".build/strings" / source.parent.name / (source.stem + ".stringsdata")
    data.parent.mkdir(parents=True, exist_ok=True)
    data.write_text(json.dumps({"source": str(source), "version": 1, "tables": {"Localizable": [
        {"key": key, "comment": "", "location": {"startingLine": 1, "startingColumn": 1}} for key in keys]}}))
strings = {
    "Start transcript": {"localizations": {"uk": unit("Почати транскрипт")}},
    "1 meeting": {"localizations": {"uk": unit("1 зустріч")}},
    "%lld meetings": {"localizations": {"uk": plural("%lld зустріч", "%lld зустрічі", "%lld зустрічей")}},
    # Ukrainian puts the arguments in another order, by their numbers.
    "%@ said %lld words": {"localizations": {"uk": plural("%2$lld слово сказав %1$@", "%2$lld слова сказав %1$@",
                                                          "%2$lld слів сказав %1$@")}},
    "Version %lld": {"comment": "not a count", "localizations": {"uk": unit("Версія %lld")}},
}
resources = app / "Resources"
resources.mkdir()
(resources / "Localizable.xcstrings").write_text(json.dumps({"sourceLanguage": "en", "version": "1.0", "strings": strings}))
(resources / "InfoPlist.xcstrings").write_text(json.dumps({"sourceLanguage": "en", "version": "1.0", "strings": {
    "NSMicrophoneUsageDescription": {"extractionState": "manual", "localizations": {
        "en": unit("Shepit records your voice."), "uk": unit("Shepit записує ваш голос.")}}}}))
(resources / "Info.plist").write_text('<?xml version="1.0" encoding="UTF-8"?><plist version="1.0"><dict>'
    '<key>CFBundleName</key><string>Shepit</string>'
    '<key>NSMicrophoneUsageDescription</key><string>Shepit records your voice.</string></dict></plist>')
EOF

# Runs Python on a copy of the good app: `c` is its Localizable catalog, `p` its InfoPlist one, `app` its folder.
made() {
    rm -rf "$T/app"
    cp -R "$T/good" "$T/app"
    python3 -I - "$T/app" "$1" <<'EOF'
import json, sys
from pathlib import Path
app = Path(sys.argv[1])
res = app / "Resources"
c, p = (json.loads((res / name).read_text()) for name in ("Localizable.xcstrings", "InfoPlist.xcstrings"))
uk = lambda key: c["strings"][key]["localizations"]["uk"]
exec(sys.argv[2])
for name, catalog in (("Localizable.xcstrings", c), ("InfoPlist.xcstrings", p)):
    (res / name).write_text(json.dumps(catalog, ensure_ascii=False))
EOF
}
passes() { made "$2"; strings --app "$T/app" check >"$T/out" 2>&1 || fail "check refused $1"; }
refuses() {
    made "$2"
    if strings --app "$T/app" check >"$T/out" 2>&1; then fail "check passed $1"; fi
    grep -qF "$3" "$T/out" || fail "check didn't say \"$3\" for $1"
}

passes "the good catalog" ''
passes "a string the author marks for review" 'uk("Start transcript")["stringUnit"]["state"] = "needs_review"'
refuses "a key the code uses that the catalog lacks" 'del c["strings"]["Start transcript"]' \
    "in the code, not in the catalog (run make strings): 'Start transcript'"
refuses "a key the code doesn't use" 'c["strings"]["Old"] = {}' "in the catalog, not in the code (run make strings): 'Old'"
refuses "a stale key" 'c["strings"]["Start transcript"]["extractionState"] = "stale"' "marked stale (run make strings): 'Start transcript'"
refuses "a key without Ukrainian" 'del c["strings"]["Start transcript"]["localizations"]' "no Ukrainian: 'Start transcript'"
refuses "an empty Ukrainian" 'uk("1 meeting")["stringUnit"]["value"] = ""' "no Ukrainian: '1 meeting'"
refuses "%@ for %lld" 'uk("Version %lld")["stringUnit"]["value"] = "Версія %@"' "'Version %lld': the Ukrainian 'Версія %@' has other placeholders"
refuses "arguments swapped without their numbers" \
    'uk("%@ said %lld words")["variations"]["plural"]["many"]["stringUnit"]["value"] = "%lld слів сказав %@"' \
    "'%@ said %lld words': the Ukrainian '%lld слів сказав %@' has other placeholders"
refuses "a count without plural forms" 'c["strings"]["%lld meetings"]["localizations"]["uk"] = {"stringUnit": {"value": "%lld зустрічей"}}' \
    "'%lld meetings': a count needs Ukrainian plural forms"
refuses "a plural without few" 'del uk("%lld meetings")["variations"]["plural"]["few"]' "'%lld meetings': its Ukrainian plural lacks 'few'"
refuses "a source file without its strings" '(app / ".build/strings/Shepit/About.stringsdata").unlink()' \
    "no .stringsdata for Sources/Shepit/About.swift: run make strings"
refuses "a prompt whose English differs from Info.plist" \
    'p["strings"]["NSMicrophoneUsageDescription"]["localizations"]["en"]["stringUnit"]["value"] = "Old words."' \
    "InfoPlist.xcstrings: the English of NSMicrophoneUsageDescription differs from Info.plist's"
refuses "a prompt Info.plist has and the catalog lacks" 'del p["strings"]["NSMicrophoneUsageDescription"]' \
    "InfoPlist.xcstrings lacks NSMicrophoneUsageDescription"
refuses "a prompt the catalog has and Info.plist doesn't" 'p["strings"]["NSCameraUsageDescription"] = p["strings"]["NSMicrophoneUsageDescription"]' \
    "InfoPlist.xcstrings has NSCameraUsageDescription, which Info.plist doesn't"
refuses "a prompt without Ukrainian" 'del p["strings"]["NSMicrophoneUsageDescription"]["localizations"]["uk"]' \
    "InfoPlist.xcstrings: NSMicrophoneUsageDescription has no Ukrainian"
made 'del c["strings"]["Start transcript"]["localizations"]'
strings --app "$T/app" check --allow-untranslated >"$T/out" 2>&1 || fail "--allow-untranslated refused a key without Ukrainian"
grep -qF "1 of 5 strings without Ukrainian yet" "$T/out" || fail "--allow-untranslated didn't count it"

# todo: the keys without Ukrainian, where the code has them.
made 'del c["strings"]["Start transcript"]["localizations"]'
strings --app "$T/app" todo >"$T/out" 2>&1
grep -qF "Sources/ShepitCore/Pages.swift:1	\"Start transcript\"" "$T/out" || fail "todo didn't list the key without Ukrainian"
grep -qF "1 without Ukrainian" "$T/out" || fail "todo didn't count it"

# literals: what no lookup reaches, by the UTF-8 column the compiler gives (a non-ASCII letter before it).
made '(app / "Sources/Shepit/About.swift").write_text("let a = \"Привіт\"; Text(\"Version \\(n)\")\nlog(\"Second line\") // \"Comment words\"\n")
import json; d = app / ".build/strings/Shepit/About.stringsdata"; j = json.loads(d.read_text())
j["tables"]["Localizable"][0]["location"] = {"startingLine": 1, "startingColumn": 30}; d.write_text(json.dumps(j))'
strings --app "$T/app" literals "$T/app/Sources/Shepit/About.swift" >"$T/out" 2>&1
grep -qF 'About.swift:1: "Привіт"' "$T/out" || fail "literals missed a literal no lookup reaches"
grep -qF 'About.swift:2: "Second line"' "$T/out" || fail "literals missed a literal on a line of its own"
if grep -qE 'Version|Comment words' "$T/out"; then fail "literals listed a looked-up literal or a comment"; fi

# fill: a flat map into the catalog; a value with other placeholders is refused, and nothing of it written.
made 'del c["strings"]["Start transcript"]["localizations"]; del c["strings"]["%lld meetings"]["localizations"]'
echo '{"Start transcript": "Почати", "%lld meetings": {"one": "%lld зустріч", "few": "%lld зустрічі", "many": "%lld зустрічей", "other": "%lld зустрічі"}}' >"$T/map.json"
strings --app "$T/app" fill "$T/map.json" >"$T/out" 2>&1 || fail "fill refused a good map"
strings --app "$T/app" check >"$T/out" 2>&1 || fail "check refused what fill wrote"
echo '{"1 meeting": "1 зустріч!", "Version %lld": "Версія %@", "Start transcript": 5}' >"$T/map.json"
if strings --app "$T/app" fill "$T/map.json" >"$T/out" 2>&1; then fail "fill took other placeholders"; fi
grep -qF "'Start transcript': the Ukrainian must be text" "$T/out" || fail "fill didn't refuse a number"
if grep -qE "Версія %@|зустріч!" "$T/app/Resources/Localizable.xcstrings"; then fail "fill wrote part of a map it refused"; fi

if xcrun --find xcstringstool >/dev/null 2>&1; then
    # sync: a translated key the code no longer uses is printed with its Ukrainian and removed.
    made 'c["strings"]["Gone"] = {"localizations": {"uk": {"stringUnit": {"state": "translated", "value": "Зникло"}}}}'
    strings --app "$T/app" sync >"$T/out" 2>&1 || fail "sync failed"
    grep -qF "removed, no longer in the code: 'Gone' = {'': 'Зникло'}" "$T/out" || fail "sync didn't print the stale key"
    strings --app "$T/app" check >"$T/out" 2>&1 || fail "check refused what sync left"

    # The real catalogs compile into en.lproj and uk.lproj, over what an older build left.
    mkdir -p "$T/res/uk.lproj" && touch "$T/res/uk.lproj/Old.strings"
    "$REPO/scripts/build-strings.sh" "$T/res" >"$T/out" 2>&1 || fail "the real catalogs didn't compile"
    for f in en.lproj/InfoPlist.strings uk.lproj/InfoPlist.strings; do [[ -s "$T/res/$f" ]] || fail "no $f"; done
    [[ ! -e "$T/res/uk.lproj/Old.strings" ]] || fail "an older build's strings stayed"
    if grep -q '"uk" : {' "$REPO/app/Resources/Localizable.xcstrings"; then
        [[ -s "$T/res/uk.lproj/Localizable.strings" ]] || fail "no uk.lproj/Localizable.strings"
    fi

    # A catalog that doesn't compile stops the build.
    mkdir -p "$T/broken" && echo '{' >"$T/broken/Localizable.xcstrings" && cp "$REPO/app/Resources/InfoPlist.xcstrings" "$T/broken/"
    if "$REPO/scripts/build-strings.sh" "$T/res" "$T/broken" >"$T/out" 2>&1; then fail "a broken catalog didn't stop the build"; fi
    grep -q "Localizable.xcstrings doesn't compile" "$T/out" || fail "a broken catalog didn't say so"
else
    echo "strings tests: no xcstringstool, skipped sync and the compiles"
fi

if [[ -d /Library/Developer/CommandLineTools ]]; then
    mkdir -p "$T/clt/uk.lproj"
    DEVELOPER_DIR=/Library/Developer/CommandLineTools "$REPO/scripts/build-strings.sh" "$T/clt" >"$T/out" 2>&1 \
        || fail "without xcstringstool the build stopped"
    grep -q "built in English only" "$T/out" || fail "without xcstringstool it didn't say so"
    [[ ! -e "$T/clt/uk.lproj" ]] || fail "without xcstringstool an old uk.lproj stayed"
else
    echo "strings tests: no Command Line Tools folder, skipped the one without xcstringstool"
fi

# The real catalogs against the code. --allow-untranslated until every string has its Ukrainian (plan Task 8).
strings check --allow-untranslated >"$T/out" 2>&1 || fail "the real catalog isn't in step with the code"
cat "$T/out"
echo "strings tests passed"
