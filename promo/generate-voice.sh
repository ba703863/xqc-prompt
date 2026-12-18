#!/bin/bash
# Render the reaction-only example with the installed, offline voice engine.
set -euo pipefail
cd "$(dirname "$0")"
mkdir -p public
python="$HOME/Library/Application Support/Rage Prompt/venv/bin/python"
"$python" -I ../macOS/Voice/streamer.py --profile "${1:-streamer}" --sample "public/${1:-streamer}.wav" <<'JSON'
{"zh":false,"text":"I hit pause and I'm still taking damage! What the hell, bot, did you put the enemies on a different clock?"}
JSON
"$python" -I ../macOS/Voice/streamer.py --profile streamer --sample public/callout.wav <<'JSON'
{"zh":false,"text":"Mega cook! SWARM!"}
JSON
