#!/usr/bin/env bash
# Compile the string catalogs (interface language design §5.1) into a bundle's Contents/Resources as en.lproj and
# uk.lproj. Without xcstringstool (it comes with Xcode) Shepit is built in English only; a catalog xcstringstool can't
# compile stops the build. `make test` compiles the real catalogs.
# Usage: build-strings.sh <a Contents/Resources folder> [<the folder with Localizable.xcstrings and InfoPlist.xcstrings>]
set -euo pipefail
REPO="$(cd "$(dirname "$0")/.." && pwd)"
resources="$1" catalogs="${2:-$REPO/app/Resources}"

mkdir -p "$resources"
# build/Shepit.app is never cleaned: strings an older build left must not pass for this one's.
rm -rf "$resources/en.lproj" "$resources/uk.lproj"
if ! xcrun --find xcstringstool >/dev/null 2>&1; then
    echo "No xcstringstool (it comes with Xcode): Shepit is built in English only" >&2
    exit 0
fi
for catalog in "$catalogs/Localizable.xcstrings" "$catalogs/InfoPlist.xcstrings"; do
    if ! out="$(xcrun xcstringstool compile "$catalog" --output-directory "$resources" 2>&1)"; then
        echo "$out" >&2
        echo "$catalog doesn't compile" >&2
        exit 1
    fi
done
