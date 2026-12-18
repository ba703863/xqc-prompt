#!/bin/bash
# Package the existing universal, certificate-signed build. This script
# preserves the app signature and requires no tools on the end user's Mac.
set -euo pipefail
cd "$(dirname "$0")"
source ./signing.sh
app="${1:-$PWD/.build/Rage Prompt.app}"
verify_stable_build "$app"
version="$(plutil -extract CFBundleShortVersionString raw -o - Info.plist)"
[[ "$(plutil -extract CFBundleShortVersionString raw -o - "$app/Contents/Info.plist")" == "$version" ]]
arches="$(xcrun lipo -archs "$app/Contents/MacOS/RagePrompt")"
[[ " $arches " == *" arm64 "* && " $arches " == *" x86_64 "* ]] || { echo "Build with UNIVERSAL=1 first." >&2; exit 1; }
if [[ -d "$HOME/Applications/Rage Prompt.app" ]]; then
    verify_update "$HOME/Applications/Rage Prompt.app" "$app"
fi
mkdir -p .build
work="$(mktemp -d "$PWD/.build/dmg.XXXXXXXX")"
mounted=0
cleanup() {
    if [[ $mounted == 1 ]]; then diskutil eject "$mount" >/dev/null || return 1; fi
    rm -r -- "$work"
}
trap cleanup EXIT
swift Packaging/Background.swift "$work"
uv run --no-project --python 3.12 --with dmgbuild==2.0.0 python -m dmgbuild \
    -s Packaging/dmg.py -D "app=$app" -D "background=$work/background.png" \
    "Rage Prompt $version" "$work/Rage-Prompt.dmg"
hdiutil verify "$work/Rage-Prompt.dmg" >/dev/null
diskutil image attach --readOnly --nobrowse --plist "$work/Rage-Prompt.dmg" > "$work/mounted.plist"
mount="$(/usr/bin/plutil -extract system-entities.0.mount-point raw -o - "$work/mounted.plist")"
[[ "$mount" == /Volumes/* ]]
mounted=1
image="$mount/Rage Prompt.app"
verify_update "$app" "$image"
codesign --verify --strict --all-architectures "$image"
[[ "$(readlink "$mount/Applications")" == /Applications ]]
diff -rq "$app" "$image"
diskutil eject "$mount" >/dev/null
mounted=0
mv "$work/Rage-Prompt.dmg" .build/Rage-Prompt.dmg
(cd .build; shasum -a 256 Rage-Prompt.dmg > Rage-Prompt.dmg.sha256)
echo "$PWD/.build/Rage-Prompt.dmg"
