# Synthetic xQc fan reference

The [v2.3.0 reference](https://github.com/ba703863/xqc-prompt/releases/download/v2.3.0/xqc-ai-reference.wav) is machine-generated audio from the [enlyth/baj-tts fan model](https://huggingface.co/enlyth/baj-tts), created with [make_profile.py](../make_profile.py) and the fixed transcript next to it. It is an unofficial AI impression and contains no personal recording. The source model card is labeled OpenRAIL. No endorsement is implied.

The reference lets the first-run installer fetch just the Qwen base model and prebuilt runtime. No training, PyTorch checkpoint loading, or compiler is needed on the listener's Mac.

The public synthetic WAV is hosted on GitHub Releases, separate from the source tree and app. The first-run installer checks its length and SHA-256 against [model.json](../model.json). Keep the asset available when publishing future versions. A new reference needs a new versioned URL, transcript and hash.
