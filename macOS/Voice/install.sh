#!/bin/bash
set -euo pipefail
root="$HOME/Library/Application Support/Rage Prompt"
mkdir -p "$root"
if [[ "$(uname -m)" != arm64 ]]; then echo "The neural voice requires Apple silicon."; exit 1; fi
if ! command -v uv > /dev/null; then echo "Install uv to set up the neural voice."; exit 1; fi
if [[ ! -x "$root/venv/bin/python" ]]; then uv venv --python 3.12 "$root/venv"; fi
uv pip install --python "$root/venv/bin/python" "mlx-audio==0.6.12"
HF_HUB_DISABLE_TELEMETRY=1 "$root/venv/bin/python" - "$root/voice" <<'PY'
from huggingface_hub import snapshot_download
import sys
snapshot_download('mlx-community/Qwen3-TTS-12Hz-1.7B-VoiceDesign-4bit',
                  revision='5c390979e4b93af5f2932f90742ca99c7dd04687',
                  allow_patterns=['*.json', '*.txt', '*.safetensors'],
                  local_dir=sys.argv[1])
PY
if [[ "${1:-}" == "--reference" || "${1:-}" == "--fan" ]]; then
    HF_HUB_DISABLE_TELEMETRY=1 "$root/venv/bin/python" - "$root/base" <<'PY'
from huggingface_hub import snapshot_download
import sys
snapshot_download('mlx-community/Qwen3-TTS-12Hz-1.7B-Base-4bit',
                  revision='37e955a1deb861c088ae5f3a67043185f3d1a60c',
                  allow_patterns=['*.json', '*.txt', '*.safetensors'],
                  local_dir=sys.argv[1])
PY
fi
if [[ "${1:-}" == "--fan" ]]; then
    stage="$(mktemp -d)"
    trap 'rm -rf "$stage"' EXIT
    HF_HUB_DISABLE_TELEMETRY=1 "$root/venv/bin/python" - "$stage" <<'PY'
from huggingface_hub import snapshot_download
import sys
snapshot_download("enlyth/baj-tts", revision="4deb28f32af90de1bd173c024eba7aafd2ded98a",
                  allow_patterns=["models/config.json", "models/xqc.pth"], local_dir=sys.argv[1])
PY
    uv venv --python 3.11 "$stage/tools"
    uv pip install --python "$stage/tools/bin/python" coqui-tts==0.29.0 torch==2.16.0 torchaudio==2.11.1 torchcodec==1.0.0 transformers==4.57.6
    "$stage/tools/bin/python" "$(dirname "$0")/make_profile.py" "$stage/models" "$root/profiles/xqc"
fi
