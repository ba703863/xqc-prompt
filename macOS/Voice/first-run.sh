#!/bin/bash
# Only system tools and prebuilt wheels are used on the destination Mac.
set -euo pipefail
umask 077
export PATH=/usr/bin:/bin:/usr/sbin:/sbin
export PIP_CONFIG_FILE=/dev/null
[[ "$(uname -m)" == arm64 ]] || exit 20
root="${1:?Missing voice directory}"
resources="$(cd "$(dirname "$0")" && pwd)"
mkdir -p "$root"
cd "$root"
if [[ -f ready-v1 && -x python/bin/python3 && -s base/model.safetensors && -s base/speech_tokenizer/model.safetensors && -s profiles/xqc/voice.wav && -s profiles/xqc/transcript.txt ]]; then
    exit 0
fi
if [[ ! -f .packages-v1 || ! -x python/bin/python3 ]]; then
    echo runtime
    url='https://github.com/astral-sh/python-build-standalone/releases/download/20261110/cpython-3.12.16%2B20261110-aarch64-apple-darwin-install_only_stripped.tar.gz'
    expected='2f11b8aa3726bdbd87dd9eb76568412faddf4f47e26913fa45d6a2e424972acd'
    curl -q --fail --silent --show-error --location --proto '=https' --proto-redir '=https' \
        --connect-timeout 15 --speed-time 45 --speed-limit 1000 --retry 3 -o runtime.tar.gz "$url" || exit 31
    test "$(openssl dgst -sha256 runtime.tar.gz | awk '{ print $NF }')" = "$expected" || exit 32
    tar -xzf runtime.tar.gz
    unlink runtime.tar.gz
    echo packages
    ./python/bin/python3 -IB -m pip --isolated --disable-pip-version-check install \
        --index-url https://pypi.org/simple --only-binary=:all: --no-compile --no-cache-dir \
        --ignore-installed --require-hashes -r "$resources/requirements-mac-arm64.txt" >/dev/null || exit 33
    touch .packages-v1
fi
echo 'model 0'
./python/bin/python3 -IB "$resources/download.py" "$root"
touch ready-v1
