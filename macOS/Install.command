#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")"
./build.sh --install
open "$HOME/Applications/Rage Prompt.app"
