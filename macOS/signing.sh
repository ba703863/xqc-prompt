#!/bin/bash
# Sourced by the build and install scripts. Never edit the user's TCC database, trust settings or
# keychain search list. Apple signing identities use codesign's default DR.
bundle_id="local.rageprompt.companion"
local_label="Rage Prompt Local App Signing"

fail_signing() {
    printf 'Rage Prompt: %s\n' "$*" >&2
    return 1
}

create_local_signer() (
    set -euo pipefail
    umask 077
    local keychain="$1" scratch pass
    scratch="$(mktemp -d "${TMPDIR:-/tmp}/rageprompt-key.XXXXXXXX")" || exit 1
    trap 'rm -r -- "$scratch"' EXIT
    pass="$(/usr/bin/openssl rand -hex 32)" || exit 1
    # Use Apple's bundled openssl for PKCS#12 compatibility on macOS.
    # Only this short-lived transfer uses a random wrapping password.
    /usr/bin/openssl req -new -newkey rsa:3072 -x509 -sha256 -days 7300 -batch \
        -subj "/CN=$local_label" -addext 'basicConstraints=critical,CA:FALSE' \
        -addext 'keyUsage=critical,digitalSignature' -addext 'extendedKeyUsage=critical,codeSigning' \
        -keyout "$scratch/sign.key" -out "$scratch/sign.pem" -passout fd:3 3<<<"$pass" \
        2>"$scratch/openssl.log" || { cat "$scratch/openssl.log" >&2; exit 1; }
    /usr/bin/openssl pkcs12 -export -descert -inkey "$scratch/sign.key" -in "$scratch/sign.pem" \
        -name "$local_label" -out "$scratch/sign.p12" -passin fd:3 -passout fd:4 3<<<"$pass" 4<<<"$pass" || exit 1
    # -x makes the imported private key non-exportable. Only codesign gets
    # unattended access, and the certificate is never installed as a root.
    /usr/bin/security import "$scratch/sign.p12" -f pkcs12 -x -P "$pass" \
        -T /usr/bin/codesign -k "$keychain" >&2
)

local_fingerprint() {
    # Self-signed certificates are local identities, so do not filter the
    # query to certificates issued by a system-trusted authority.
    /usr/bin/security find-identity -p codesigning "$1" |
        /usr/bin/awk -v label="\"$local_label\"" 'index($0, label) {print $2}'
}

user_signing_keychain() {
    /usr/bin/security default-keychain -d user | sed -E 's/^[[:space:]]*"//; s/"$//'
}

signing_state_path() {
    printf '%s\n' "$HOME/Library/Application Support/Rage Prompt/Signing"
}

select_local_signer() {
    local keychain state pin found
    keychain="$(user_signing_keychain)" || return 1
    [[ -n "$keychain" && -f "$keychain" ]] || { fail_signing "No default user keychain. Unlock your login keychain and retry."; return 1; }
    state="$(signing_state_path)"
    pin="$state/identity.sha1"
    mkdir -p -m 700 "$state" || return 1
    found="$(local_fingerprint "$keychain")" || return 1
    if [[ -f "$pin" ]]; then
        if [[ ! "$found" =~ ^[[:xdigit:]]{40}$ || "$found" != "$(cat "$pin")" ]]; then
            fail_signing "The saved local identity is unavailable or ambiguous. Restore its keychain or select the original SIGN_IDENTITY. Refusing to rotate keys."
            return 1
        fi
    else
        if [[ -z "$found" ]]; then
            if /usr/bin/security find-certificate -c "$local_label" "$keychain" >/dev/null 2>&1; then
                fail_signing "The local certificate exists without a usable private key. Check your keychain."
                return 1
            fi
            echo "Creating a reusable Rage Prompt signing identity in your user keychain." >&2
            create_local_signer "$keychain" || return 1
            found="$(local_fingerprint "$keychain")" || return 1
        fi
        [[ "$found" =~ ^[[:xdigit:]]{40}$ ]] || { fail_signing "Expected a single local signing identity."; return 1; }
        # Pin only a public certificate fingerprint, never a private key.
        (umask 077; set -C; printf '%s\n' "$found" > "$pin") || return 1
    fi
    signing_identity="$found"
    signing_keychain="$keychain"
}

designated_requirement() {
    /usr/bin/codesign -d -r- "$1" 2>/dev/null | sed -nE 's/^(# )?designated => //p'
}

verify_companion() {
    local app="$1"
    [[ -d "$app" && ! -L "$app" ]] || { fail_signing "Expected an app directory at $app"; return 1; }
    [[ "$(plutil -extract CFBundleIdentifier raw -o - "$app/Contents/Info.plist")" == "$bundle_id" ]] ||
        { fail_signing "Unexpected app identifier at $app"; return 1; }
    /usr/bin/codesign --verify --strict -R="identifier \"$bundle_id\"" "$app" || return 1
}

verify_stable_build() {
    local app="$1" requirement
    verify_companion "$app" || return 1
    requirement="$(designated_requirement "$app")" || return 1
    if [[ "$requirement" != *"identifier \"$bundle_id\""* || "$requirement" == *cdhash* ||
          ( "$requirement" != *'certificate leaf = H"'* && "$requirement" != *'anchor apple'* ) ]]; then
        fail_signing "Build lacks a stable certificate-based identity. Installation refused."
        return 1
    fi
}

verify_update() {
    local old="$1" new="$2" previous next
    verify_stable_build "$new" || return 1
    if [[ ! -e "$old" && ! -L "$old" ]]; then return 0; fi
    verify_companion "$old" || return 1
    previous="$(designated_requirement "$old")" || return 1
    if [[ "$previous" == 'cdhash H"'* ]] && /usr/bin/codesign -dv "$old" 2>&1 | grep -Fx 'Signature=adhoc' >/dev/null; then
        echo "Migrating the old ad hoc build. macOS may request Accessibility approval once." >&2
        return 0
    fi
    verify_stable_build "$old" || return 1
    next="$(designated_requirement "$new")" || return 1
    # Verify in both directions. A weak requirement declared by a replacement
    # must not be enough to establish continuity with the existing app.
    if ! /usr/bin/codesign --verify --strict -R="$previous" "$new" ||
       ! /usr/bin/codesign --verify --strict -R="$next" "$old"; then
        fail_signing "This update would change the signing identity. The installed copy was left alone."
        return 1
    fi
}

sign_companion() {
    local app="$1" mode="$2" signing_identity="${SIGN_IDENTITY:-}" signing_keychain=""
    local args=(--force --timestamp=none)
    if [[ "$mode" == --release ]]; then
        [[ -n "$signing_identity" && "$signing_identity" != "-" ]] ||
            { fail_signing "For distribution, set SIGN_IDENTITY to your Developer ID Application identity."; return 1; }
        args=(--force --options runtime --timestamp)
    elif [[ -z "$signing_identity" ]]; then
        select_local_signer || return 1
        args+=(--keychain "$signing_keychain")
    elif [[ "$signing_identity" == "-" ]]; then
        fail_signing "Ad hoc signing would break Accessibility continuity. Unset SIGN_IDENTITY to use a local identity."
        return 1
    fi
    if [[ -n "${SIGN_IDENTITY:-}" && -n "${SIGN_KEYCHAIN:-}" ]]; then
        args+=(--keychain "$SIGN_KEYCHAIN")
    fi
    /usr/bin/codesign "${args[@]}" --sign "$signing_identity" "$app" || return 1
    verify_stable_build "$app" || return 1
    if [[ "$mode" == --release ]]; then
        /usr/bin/codesign --verify --strict -R='anchor apple generic and certificate leaf[field.1.2.840.113635.100.6.1.13] exists' "$app" ||
            { fail_signing "Distribution requires a Developer ID Application certificate."; return 1; }
    fi
}
