#!/bin/bash
# Simulate another user without adding a signing key to the login keychain.
set -euo pipefail
cd "$(dirname "$0")"
source ./signing.sh

product="$PWD/.build/Rage Prompt.app"
verify_stable_build "$product"
umask 077
work="$(mktemp -d "${TMPDIR:-/tmp}/rageprompt-test.XXXXXXXX")"
fixture="$work/fixture.keychain-db"
cleanup_fixture() {
    if [[ -f "$fixture" ]]; then /usr/bin/security delete-keychain "$fixture"; fi
    rm -r -- "$work"
}
trap cleanup_fixture EXIT
before="$(/usr/bin/security list-keychains -d user)"
password="$(/usr/bin/openssl rand -hex 24)"
/usr/bin/security create-keychain -p "$password" "$fixture"
if [[ "${GITHUB_ACTIONS:-}" == true && "${RUNNER_ENVIRONMENT:-}" == github-hosted ]]; then
    # On ephemeral hosted runners, codesign can require a complete search
    # path even when its --keychain option is supplied explicitly.
    saved=()
    while IFS= read -r item; do saved+=("$item"); done < <(security list-keychains -d user | sed -E 's/^[[:space:]]*"//;s/"$//')
    security list-keychains -d user -s "$fixture" "${saved[@]}"
fi
security set-keychain-settings -lut 7200 "$fixture"
/usr/bin/security unlock-keychain -p "$password" "$fixture"
unset SIGN_IDENTITY

# Only substitute the location of the keychain and fingerprint for this test.
# The certificate creation and signing paths are the production functions.
user_signing_keychain() { echo "$fixture"; }
signing_state_path() { echo "$work/test user/Library/Application Support/Rage Prompt/Signing"; }
local_sign() ( sign_companion "$1" build; )

# Provision only this disposable Keychain for non-interactive codesign.
( select_local_signer )
/usr/bin/security set-key-partition-list -S apple-tool:,apple: -s -k "$password" "$fixture" >/dev/null
unset password
first="$work/first.app"
second="$work/second.app"
legacy="$work/legacy.app"
ditto "$product" "$first"
ditto "$product" "$second"
ditto "$product" "$legacy"
plutil -replace CFBundleVersion -string 999 "$second/Contents/Info.plist"
echo "Signing both builds in the fixture Keychain"
local_sign "$first"
local_sign "$second"
verify_update "$work/no previous app" "$first"
verify_update "$first" "$second"
test "$(designated_requirement "$first")" = "$(designated_requirement "$second")"
hash_of() { /usr/bin/codesign -dvvv "$1" 2>&1 | sed -n 's/^CDHash=//p'; }
test -n "$(hash_of "$first")"
test "$(hash_of "$first")" != "$(hash_of "$second")"
echo "PASS fresh signing identity, reuse and mutual compatibility across distinct builds"

/usr/bin/codesign --force --sign - "$legacy"
verify_update "$legacy" "$first"
if verify_update "$first" "$legacy" 2>/dev/null; then echo "Accepted ad hoc downgrade"; exit 1; fi
if verify_update "$product" "$first" 2>/dev/null; then echo "Accepted a different signing key"; exit 1; fi
echo "PASS legacy migration, rejected ad hoc downgrade and different publisher"

# Install in an isolated home, independent of any app running in the real account.
test_home="$work/test user"
target="$test_home/Applications/Rage Prompt.app"
HOME="$test_home" ./install.sh "$first" >/dev/null
test "$(hash_of "$target")" = "$(hash_of "$first")"
HOME="$test_home" ./install.sh "$second" >/dev/null
test "$(hash_of "$target")" = "$(hash_of "$second")"
if HOME="$test_home" ./install.sh "$product" 2>/dev/null; then echo "Installed a foreign signer"; exit 1; fi
test "$(hash_of "$target")" = "$(hash_of "$second")"
echo "PASS installed twice in a fresh home and kept the working app on signer mismatch"

echo "mismatched-pin" > "$work/test user/Library/Application Support/Rage Prompt/Signing/identity.sha1"
if local_sign "$first" 2>/dev/null; then echo "Ignored changed key"; exit 1; fi
if SIGN_IDENTITY=- ./build.sh >/dev/null 2>&1; then echo "Accepted ad hoc override"; exit 1; fi
if ./build.sh --release >/dev/null 2>&1; then echo "Accepted missing Developer ID"; exit 1; fi
echo 'modified after signing' >> "$second/Contents/Resources/streamer.py"
if verify_update "$first" "$second" 2>/dev/null; then echo "Accepted damaged bundle"; exit 1; fi
echo "PASS missing identity, release and integrity checks"
/usr/bin/security delete-keychain "$fixture"
test "$before" = "$(/usr/bin/security list-keychains -d user)"
echo "PASS temporary keychain removed and search list unchanged"
