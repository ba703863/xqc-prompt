#!/bin/bash
# The launch edits require the actual installed fan preset. No substitute voice.
set -euo pipefail
cd "$(dirname "$0")"
mkdir -p public
root="$HOME/Library/Application Support/Rage Prompt"
test -r "$root/profiles/xqc/voice.wav" || { echo 'Install the optional fan voice first.' >&2; exit 1; }
"$root/venv/bin/python" -I - <<'PY'
import sys
from pathlib import Path
import numpy as np
from scipy.io.wavfile import write
sys.path.insert(0,str(Path('../macOS/Voice').resolve()))
from streamer import load_voice, render
voice=load_voice('xqc')
takes={
 'winner': 'Of course I won. I made the damn chart!',
 'hype': 'MEGA COOK! SWARM, SWARM!',
 'hive': "MEGA COOK! SWARM! An arena for the bees? This bot's about to give the whole damn hive home-field advantage!",
 'xqc': "I hit pause and I'm still taking damage! What the hell, bot, did you put the enemies on a different clock?"
}
for name,words in takes.items():
    chunks=list(render(voice,{'zh':False,'text':words}))
    samples=np.concatenate([chunk for chunk,rate in chunks])
    write(f'public/{name}.wav',chunks[0][1],(samples*32767).astype('<i2'))
PY
