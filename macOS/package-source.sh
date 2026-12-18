#!/bin/bash
# Package a local-build installer for another Mac. Never include the local
# signed bundle, development output, a Keychain, or generated voice files.
set -euo pipefail
cd "$(dirname "$0")/.."
version="$(plutil -extract CFBundleShortVersionString raw -o - macOS/Info.plist)"
name="Rage Prompt $version"
mkdir -p macOS/.build
stage="$(mktemp -d "$PWD/macOS/.build/source.XXXXXXXX")"
trap 'rm -r -- "$stage"' EXIT
root="$stage/$name"
mkdir -p "$root/macOS/"{Sources,Tests,Voice}
cp LICENSE README.md Rage-Prompt-Research.md index.html test.cjs "$root/"
cp macOS/{Icon.swift,Info.plist,Install.command,README.md,TESTING.md,*.sh} "$root/macOS/"
cp macOS/Sources/*.swift "$root/macOS/Sources/"
cp macOS/Tests/*.{swift,py,sh} "$root/macOS/Tests/"
cp macOS/Voice/{install.sh,make_profile.py,streamer.py} "$root/macOS/Voice/"
target="$PWD/macOS/.build/$name Source.zip"
(cd "$stage"; /usr/bin/zip -qr -X source.zip "$name")
mv "$stage/source.zip" "$target"
echo "$target"
