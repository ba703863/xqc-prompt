#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")"
source ./signing.sh

mode="${1:-build}"
case "$mode" in
    build|--install) ;;
    --release)
        if [[ -z "${SIGN_IDENTITY:-}" || "$SIGN_IDENTITY" == "-" ]]; then
            fail_signing "Set SIGN_IDENTITY to a Developer ID Application identity to build for distribution."
        fi ;;
    *) echo "Usage: $0 [--install|--release]" >&2; exit 2 ;;
esac
if [[ "${SIGN_IDENTITY:-}" == "-" ]]; then
    fail_signing "Ad hoc signing is disabled. Unset SIGN_IDENTITY for the automatic local identity."
fi

mkdir -p .build
stage="$(mktemp -d "$PWD/.build/compile.XXXXXXXX")"
trap 'rm -r -- "$stage"' EXIT
app="$stage/Rage Prompt.app"
mkdir -p "$app/Contents/"{MacOS,Resources} "$stage/RagePrompt.iconset"
executable="$app/Contents/MacOS/RagePrompt"
if [[ "$mode" == --release || "${UNIVERSAL:-0}" == 1 ]]; then
    for architecture in arm64 x86_64; do
        swiftc -O -target "$architecture-apple-macosx14.0" Sources/*.swift -o "$stage/$architecture"
    done
    xcrun lipo -create "$stage/arm64" "$stage/x86_64" -output "$executable"
else
    swiftc -O -target "$(uname -m)-apple-macosx14.0" Sources/*.swift -o "$executable"
fi
swift Icon.swift "$stage/RagePrompt.iconset"
iconutil -c icns "$stage/RagePrompt.iconset" -o "$app/Contents/Resources/RagePrompt.icns"
cp Info.plist "$app/Contents/"
cp Voice/{streamer.py,download.py,first-run.sh,model.json,requirements-mac-arm64.txt} "$app/Contents/Resources/"
mkdir "$app/Contents/Resources/Reference"
cp Voice/Reference/{README.md,transcript.txt} "$app/Contents/Resources/Reference/"
sign_companion "$app" "$mode"

out="$PWD/.build/Rage Prompt.app"
if [[ "$mode" == --release ]]; then
    out="$PWD/.build/release/Rage Prompt.app"
    mkdir -p "$(dirname "$out")"
    if [[ -n "${PREVIOUS_RELEASE_APP:-}" ]]; then
        verify_update "$PREVIOUS_RELEASE_APP" "$app"
    fi
fi
# Replace the built product as a complete bundle. Never merge stale seals
# or resources into a new build.
if [[ -e "$out" ]]; then mv "$out" "$stage/previous.app"; fi
mv "$app" "$out"
if [[ "$mode" == --install ]]; then
    ./install.sh "$out"
else
    echo "$out"
fi
