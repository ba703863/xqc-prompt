#!/bin/bash
# Create a disposable build identity on a hosted runner. Never pass a
# maintainer's signing credentials to a pull request.
set -euo pipefail
cd "$(dirname "$0")/.."
source ./signing.sh
umask 077
dir="$(mktemp -d "${TMPDIR:-/tmp}/rage-ci.XXXXXXXX")"
chain="$dir/ci.keychain-db"
cleanup() {
    if [[ -f "$chain" ]]; then security delete-keychain "$chain"; fi
    rm -r -- "$dir"
}
trap cleanup EXIT
password="$(/usr/bin/openssl rand -hex 24)"
security create-keychain -p "$password" "$chain"
security unlock-keychain -p "$password" "$chain"
create_local_signer "$chain"
security set-key-partition-list -S apple-tool:,apple: -s -k "$password" "$chain" >/dev/null
unset password
identity="$(local_fingerprint "$chain")"
[[ "$identity" =~ ^[[:xdigit:]]{40}$ ]]
echo "Building with the ephemeral CI signer"
SIGN_KEYCHAIN="$chain" SIGN_IDENTITY="$identity" UNIVERSAL=1 ./build.sh
