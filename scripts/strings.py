#!/usr/bin/env python3
"""Keeps the string catalog in step with the code (interface language design §5.5).

The debug build writes each source file's localizable strings to app/.build/strings/<target>/<file>.stringsdata
(app/Package.swift). From them:

  strings.py touch-unbuilt         touches the sources that have no .stringsdata yet, so the next build writes it
  strings.py sync                  xcstringstool sync of Localizable.xcstrings; prints and removes the stale keys
  strings.py check [--allow-untranslated]
                                   fails when the catalog and the code differ or the Ukrainian is missing or wrong
  strings.py todo [file…]          the keys without Ukrainian, by file and line
  strings.py fill MAP.json         Ukrainian from a flat {key: text, or {one, few, many, other}} map
  strings.py literals [file…]      prose literals in the code that no lookup reaches

--app DIR (default: the repository's app/) is the folder with Sources/, .build/strings/ and Resources/.
"""
import argparse
import json
import plistlib
import re
import subprocess
import sys
from pathlib import Path

TARGETS = ["ShepitCore", "ShepitEngines", "Shepit"]
FORMS = ["one", "few", "many", "other"]
SPEC = re.compile(r"%(?:(\d+)\$)?[-+ 0#']*(?:\d+|\*)?(?:\.(?:\d+|\*))?(?:hh|h|ll|l|q|z|t|j|L)?([@dDiuUxXoOfFeEgGaAcCsSp%])")
KIND = {**dict.fromkeys("dDiuUxXoO", "integer"), **dict.fromkeys("fFeEgGaA", "float"), "@": "object",
        "c": "char", "C": "char", "s": "cstring", "S": "cstring", "p": "pointer"}


def placeholders(text):
    """Argument number → kind; unnumbered ones count in order, as String(format:) does."""
    found, n = {}, 0
    for m in SPEC.finditer(text):
        if m.group(2) == "%":
            continue
        n += 1
        found[int(m.group(1)) if m.group(1) else n] = KIND[m.group(2)]
    return found


def load(path):
    return json.loads(path.read_text(encoding="utf-8"))


def save(path, catalog):
    """As Xcode writes a catalog, so an edit there makes no whole-file diff."""
    text = json.dumps(catalog, ensure_ascii=False, indent=2, sort_keys=True, separators=(",", " : "))
    text = re.sub(r"^( *)(.*) \{\}(,?)$", r"\1\2 {\n\n\1}\3", text, flags=re.M)  # Xcode's empty object
    path.write_text(text, encoding="utf-8")


def english(key, entry):
    return entry.get("localizations", {}).get("en", {}).get("stringUnit", {}).get("value", key)


def ukrainian(entry):
    """The Ukrainian by plural form ("" for a plain string), or None."""
    uk = entry.get("localizations", {}).get("uk")
    if not uk:
        return None
    if "stringUnit" in uk:
        return {"": uk["stringUnit"].get("value", "")}
    plural = uk.get("variations", {}).get("plural", {})
    return {form: unit.get("stringUnit", {}).get("value", "") for form, unit in plural.items()}


def translated(texts):
    return bool(texts) and all(texts.values())


def faults(key, entry, texts):
    """What is wrong with a Ukrainian translation of `key`."""
    want = placeholders(english(key, entry))
    found = []
    if "" not in texts:
        found += [f"{key!r}: its Ukrainian plural lacks {form!r}" for form in FORMS if not texts.get(form)]
    elif "integer" in want.values() and "not a count" not in entry.get("comment", ""):
        found.append(f"{key!r}: a count needs Ukrainian plural forms (or comment: \"not a count\" in the code)")
    found += [f"{key!r}: the Ukrainian {text!r} has other placeholders than the English"
              for text in texts.values() if text and placeholders(text) != want]
    return found


class App:
    def __init__(self, root):
        self.root = root
        self.catalog = root / "Resources" / "Localizable.xcstrings"

    def sources(self):
        return [source for target in TARGETS for source in sorted((self.root / "Sources" / target).rglob("*.swift"))]

    def built(self):
        """The current sources' .stringsdata (one a deleted file left is skipped), and the sources without one.
        shortcut: these are the strings of the last debug build, so a source changed since is read as it was built; make
        test and make strings build first. The compiler rewrites a .stringsdata only when its strings change, so its
        time can't tell."""
        files, unbuilt = [], []
        for target in TARGETS:
            made = {p.stem.lower(): p for p in (self.root / ".build" / "strings" / target).glob("*.stringsdata")}
            for source in sorted((self.root / "Sources" / target).rglob("*.swift")):
                data = made.get(source.stem.lower())
                files.append((source, data)) if data else unbuilt.append(source)
        return files, unbuilt

    def code(self, files):
        """{key: [(source, line, column)]}: every string the code looks up, with where."""
        keys = {}
        for source, data in files:
            for string in load(data).get("tables", {}).get("Localizable", []):
                place = string.get("location", {})
                keys.setdefault(string["key"], []).append((source, place.get("startingLine", 0), place.get("startingColumn", 0)))
        return keys

    def info_plist_faults(self):
        resources = self.root / "Resources"
        info = plistlib.loads((resources / "Info.plist").read_bytes())
        prompts = {key: value for key, value in info.items() if key.endswith("UsageDescription")}
        entries = load(resources / "InfoPlist.xcstrings")["strings"]
        found = [f"InfoPlist.xcstrings lacks {key}" for key in sorted(prompts.keys() - entries.keys())]
        found += [f"InfoPlist.xcstrings has {key}, which Info.plist doesn't" for key in sorted(entries.keys() - prompts.keys())]
        for key in sorted(prompts.keys() & entries.keys()):
            if english(key, entries[key]) != prompts[key]:
                found.append(f"InfoPlist.xcstrings: the English of {key} differs from Info.plist's")
            if not translated(ukrainian(entries[key])):
                found.append(f"InfoPlist.xcstrings: {key} has no Ukrainian")
        return found


def touch_unbuilt(app, _):
    for source in app.built()[1]:
        source.touch()
    return 0


def sync(app, _):
    files, unbuilt = app.built()
    if unbuilt:
        return complain([f"no .stringsdata for {s.relative_to(app.root)}: run make strings" for s in unbuilt])
    if not app.catalog.exists():
        save(app.catalog, {"sourceLanguage": "en", "strings": {}, "version": "1.0"})
    subprocess.run(["xcrun", "xcstringstool", "sync", str(app.catalog), "--stringsdata", *[str(d) for _, d in files]], check=True)
    catalog = load(app.catalog)
    stale = sorted(key for key, entry in catalog["strings"].items() if entry.get("extractionState") == "stale")
    for key in stale:
        print(f"removed, no longer in the code: {key!r} = {ukrainian(catalog['strings'].pop(key))}")
    if stale:
        save(app.catalog, catalog)
    return 0


def check(app, args):
    files, unbuilt = app.built()
    if unbuilt:
        return complain([f"no .stringsdata for {s.relative_to(app.root)}: run make strings" for s in unbuilt])
    code, catalog = app.code(files), load(app.catalog)["strings"]
    found = [f"in the code, not in the catalog (run make strings): {key!r}" for key in sorted(code.keys() - catalog.keys())]
    found += [f"in the catalog, not in the code (run make strings): {key!r}" for key in sorted(catalog.keys() - code.keys())]
    found += [f"marked stale (run make strings): {key!r}" for key, entry in sorted(catalog.items())
              if entry.get("extractionState") == "stale" and key in code]
    untranslated = []
    for key, entry in sorted(catalog.items()):
        texts = ukrainian(entry)
        if not translated(texts):
            untranslated.append(key)
        else:
            found += faults(key, entry, texts)
    if untranslated and args.allow_untranslated:
        print(f"{len(untranslated)} of {len(catalog)} strings without Ukrainian yet")
    else:
        found += [f"no Ukrainian: {key!r}" for key in untranslated]
    return complain(found + app.info_plist_faults())


def todo(app, args):
    files, _ = app.built()
    code, catalog = app.code(files), load(app.catalog)["strings"]
    wanted = {Path(f).name for f in args.files}
    rows = sorted((source.relative_to(app.root), line, key)
                  for key, entry in catalog.items() if not translated(ukrainian(entry))
                  for source, line, _ in code.get(key, [])[:1] if not wanted or source.name in wanted)
    for source, line, key in rows:
        print(f"{source}:{line}\t{json.dumps(key, ensure_ascii=False)}")
    print(f"{len(rows)} without Ukrainian")
    return 0


def fill(app, args):
    """Writes nothing when any value is wrong."""
    catalog = load(app.catalog)
    found = []
    unit = lambda text: {"stringUnit": {"state": "translated", "value": text}}
    for key, value in json.loads(Path(args.map).read_text(encoding="utf-8")).items():
        entry = catalog["strings"].get(key)
        texts = value if isinstance(value, dict) else {"": value}
        if entry is None:
            found.append(f"not in the catalog: {key!r}")
        elif not all(isinstance(text, str) for text in texts.values()) or not translated(texts):
            found.append(f"{key!r}: the Ukrainian must be text, or text per plural form")
        elif problems := faults(key, entry, texts):
            found += problems
        else:
            entry.setdefault("localizations", {})["uk"] = (
                unit(value) if isinstance(value, str) else {"variations": {"plural": {form: unit(t) for form, t in value.items()}}})
    if not found:
        save(app.catalog, catalog)
    return complain(found)


LITERAL = re.compile(r'"((?:[^"\\\n]|\\.)*)"')
PROSE = re.compile(r"[A-Za-zА-Яа-яІіЇїЄєҐґ]{2,}")
# What a literal not shown starts with or stands after: a log, a test, a key, a path, SQL, an identifier.
NOT_SHOWN = re.compile(r'NSLog\(|print\(|fatalError\(|preconditionFailure\(|#expect|forKey: *$|UserDefaults|'
                       r'\.appending\(path: *$|Logger|os_log|hasPrefix\($|hasSuffix\($|systemImage: *$|systemName: *$|'
                       r'systemSymbolName: *$|identifier: *$|\.sqlite|SELECT|INSERT|UPDATE|DELETE FROM|CREATE|PRAGMA|'
                       r'bundleIdentifier|com\.|dev\.shepit')


def literals(app, args):
    files, _ = app.built()
    extracted = {(source.resolve(), line, column) for places in app.code(files).values() for source, line, column in places}
    paths = [Path(f).resolve() for f in args.files] or [s.resolve() for s in app.sources()]
    count = 0
    for path in paths:
        block = False
        for number, line in enumerate(path.read_text(encoding="utf-8").splitlines(), 1):
            if "/*" in line:
                block = True
            if block:
                block = "*/" not in line
                continue
            if line.lstrip().startswith(("//", "*")) or '"""' in line:
                continue
            code = line.split(" //")[0]
            for m in LITERAL.finditer(code):
                text, column = m.group(1), len(code[:m.start()].encode()) + 1  # the compiler counts UTF-8 bytes
                if not PROSE.search(text) or (path, number, column) in extracted:
                    continue
                if NOT_SHOWN.search(code[max(0, m.start() - 40):m.start()]) or NOT_SHOWN.search(text):
                    continue
                if re.fullmatch(r"[a-z][\w.]*|[\w./~{}-]+", text) and not text[0].isupper():
                    continue  # identifiers, keys, paths
                count += 1
                print(f"{path.relative_to(app.root.resolve()) if app.root.resolve() in path.parents else path}:{number}: \"{text}\"")
    print(f"{count} literals no lookup reaches")
    return 0


def complain(found):
    for line in found:
        print(line, file=sys.stderr)
    return 1 if found else 0


def main():
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("--app", type=Path, default=Path(__file__).resolve().parent.parent / "app")
    commands = parser.add_subparsers(dest="command", required=True)
    commands.add_parser("touch-unbuilt").set_defaults(run=touch_unbuilt)
    commands.add_parser("sync").set_defaults(run=sync)
    checking = commands.add_parser("check")
    checking.add_argument("--allow-untranslated", action="store_true")
    checking.set_defaults(run=check)
    listing = commands.add_parser("todo")
    listing.add_argument("files", nargs="*")
    listing.set_defaults(run=todo)
    filling = commands.add_parser("fill")
    filling.add_argument("map")
    filling.set_defaults(run=fill)
    scanning = commands.add_parser("literals")
    scanning.add_argument("files", nargs="*")
    scanning.set_defaults(run=literals)
    args = parser.parse_args()
    sys.exit(args.run(App(args.app), args))


if __name__ == "__main__":
    main()
