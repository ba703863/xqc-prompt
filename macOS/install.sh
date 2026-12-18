#!/bin/bash
# Install an already signed bundle. Used by local builds and by prebuilt
# upgrades. Never re-sign on the recipient's Mac.
set -euo pipefail
source "$(dirname "$0")/signing.sh"
source_app="${1:?Usage: install.sh /path/to/Rage Prompt.app}"
destination="$HOME/Applications/Rage Prompt.app"
mkdir -p "$HOME/Applications"
if [[ ! -d "$source_app" || -L "$source_app" ]]; then
    fail_signing "Missing signed application bundle."
fi
if /bin/ps -U "$(id -u)" -o comm= | grep -Fx "$destination/Contents/MacOS/RagePrompt" >/dev/null; then
    fail_signing "Quit the running copy of Rage Prompt, then repeat the installation."
fi

# Work on the destination volume. Keep the original until the staged copy
# passes validation, and put it back on a failed move.
stage="$(mktemp -d "$HOME/Applications/.rageprompt-install.XXXXXXXX")"
candidate="$stage/Rage Prompt.app"
previous="$stage/previous.app"
cleanup_install() {
    if [[ -d "$previous" && ! -e "$destination" ]]; then
        mv "$previous" "$destination" || { echo "Previous app is at $previous" >&2; return 1; }
    fi
    rm -r -- "$stage"
}
trap cleanup_install EXIT
ditto "$source_app" "$candidate"
verify_update "$destination" "$candidate"
if [[ -d "$destination" ]]; then mv "$destination" "$previous"; fi
mv "$candidate" "$destination"
if ! verify_stable_build "$destination"; then
    mv "$destination" "$candidate"
    fail_signing "Installed signature failed verification."
fi
echo "$destination"
