"""Private, offline speech service. One JSON request per line on stdin."""
import os
os.environ.update(HF_HUB_OFFLINE="1", TRANSFORMERS_OFFLINE="1", HF_HUB_DISABLE_TELEMETRY="1")
import json
from pathlib import Path
import re
import sys
import threading
from concurrent.futures import ThreadPoolExecutor
import wave
import queue

import mlx.core as mx
import numpy as np
from mlx_audio.tts.utils import load_model

ROOT = Path(os.environ.get("RAGE_VOICE_ROOT", Path.home() / "Library/Application Support/Rage Prompt"))
STYLE = (
    "An original male gamer in his late twenties, live on a close headset mic. "
    "Bright, slightly nasal raspy tenor, breathless and very fast. Sharp clipped "
    "consonants. His pitch jumps up in disbelief, then drops into a sarcastic growl. "
    "Rapid bursts of words and short sudden pauses, always clear. "
)
def load_voice(profile):
    if profile == "streamer":
        return load_model(str(ROOT / "voice")), None
    if profile not in ("xqc", "custom"):
        raise ValueError("Unknown profile")
    folder = ROOT / "profiles" / profile
    return load_model(str(ROOT / "base")), {
        "ref_audio": str(folder / "voice.wav"),
        "ref_text": (folder / "transcript.txt").read_text(encoding="utf-8").strip(),
    }


def render(voice, request):
    model, reference = voice
    text = request["text"].strip()
    chinese = request["zh"]
    mx.random.seed(42)
    # Keep each generation short, even when the user's request contains code.
    while text:
        limit = 76 if chinese else 290
        end = min(len(text), limit)
        if len(text) > limit:
            cuts = [m.end() for m in re.finditer(r'[。！？\n]|[.!?]\s', text[:limit])]
            split = cuts[-1] if cuts else text.rfind(" ", 0, limit)
            if split > 0:
                end = split
        part, text = text[:end].strip(), text[end:].lstrip()
        if not part:
            continue
        settings = reference or {"instruct": STYLE + "Match the emotion of the words. Shout the punchlines."}
        for chunk in model.generate(
            text=part, **settings,
            lang_code="chinese" if chinese else "english",
            temperature=0.75, max_tokens=min(420, len(part) * (6 if chinese else 2) + 55),
            stream=True, streaming_interval=0.8,
        ):
            samples = np.array(chunk.audio, dtype=np.float32).flatten()
            if len(samples):
                yield np.clip(samples, -1, 1), chunk.sample_rate
        mx.clear_cache()


def play_chunks(chunks, inbox, abort, key):
    import sounddevice as sd
    output = None
    try:
        while not abort.is_set() and inbox.empty():
            try:
                item = chunks.get(timeout=0.08)
            except queue.Empty:
                continue
            if item is None:
                if output is None:
                    raise ValueError("No speech frames")
                output.stop()
                print("done", key, flush=True)
                break
            pcm, rate = item
            if output is None:
                output = sd.OutputStream(samplerate=rate, channels=1, dtype="float32")
                output.start()
                print("playing", key, flush=True)
            for start in range(0, len(pcm), 1024):
                if not inbox.empty() or abort.is_set():
                    return
                output.write(pcm[start:start + 1024])
    finally:
        if output is not None:
            output.close()


def play(voice, message, inbox):
    # Synthesize ahead of the speaker. Blocking on every audio write used
    # to leave a gap while the next MLX chunk was being generated.
    chunks = queue.Queue(maxsize=4)
    abort = threading.Event()
    with ThreadPoolExecutor(max_workers=1) as executor:
        player = executor.submit(play_chunks, chunks, inbox, abort, message["id"])
        try:
            def enqueue(item):
                while not player.done() and inbox.empty():
                    try:
                        chunks.put(item, timeout=0.08)
                        return True
                    except queue.Full:
                        continue
                return False

            for item in render(voice, message):
                if not enqueue(item):
                    break
            enqueue(None)
            player.result()
        finally:
            abort.set()


def serve(profile):
    inbox = queue.Queue()
    def read_requests():
        for line in sys.stdin:
            inbox.put(json.loads(line))
        inbox.put(None)

    threading.Thread(target=read_requests, daemon=True).start()
    voice = load_voice(profile)
    print("ready", flush=True)
    while True:
        message = inbox.get()
        if message is None:
            return
        if not message.get("text") or not inbox.empty():
            continue
        try:
            play(voice, message, inbox)
        except Exception:
            print("failed", message["id"], flush=True)


if __name__ == "__main__":
    import argparse
    parser = argparse.ArgumentParser()
    parser.add_argument("--profile", choices=["streamer", "xqc", "custom"], default="streamer")
    parser.add_argument("--sample")
    args = parser.parse_args()
    if args.sample:
        voice = load_voice(args.profile)
        request = json.loads(sys.stdin.readline())
        with wave.open(args.sample, "wb") as f:
            f.setnchannels(1)
            f.setsampwidth(2)
            for samples, rate in render(voice, request):
                if not f.getnframes():
                    f.setframerate(rate)
                f.writeframes((samples * 32767).astype("<i2").tobytes())
    else:
        serve(args.profile)
