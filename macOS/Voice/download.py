"""Download only the pinned data files, retaining verified files across retries."""
from pathlib import Path
import hashlib
import json
import os
import shutil
import sys
import time

import requests

RESOURCES = Path(__file__).resolve().parent
BLOCK = 1024 * 1024


def digest(path):
    with path.open("rb") as stream:
        return hashlib.file_digest(stream, "sha256").hexdigest()


def fetch(item, url, destination, report, get=requests.get):
    destination.parent.mkdir(parents=True, exist_ok=True)
    size = item["bytes"]
    expected = item["sha256"]
    if destination.is_file() and destination.stat().st_size == size and digest(destination) == expected:
        report(size)
        return
    part = destination.with_suffix(destination.suffix + ".part")
    for attempt in range(4):
        if attempt:
            time.sleep(2 ** attempt)
        offset = part.stat().st_size if part.exists() else 0
        if offset >= size:
            part.unlink()
            offset = 0
        headers = {"Accept-Encoding": "identity"}
        if offset:
            headers["Range"] = f"bytes={offset}-"
        try:
            with get(url, headers=headers, timeout=(15, 60), stream=True) as response:
                response.raise_for_status()
                if response.status_code == 206:
                    if not response.headers.get("Content-Range", "").startswith(f"bytes {offset}-"):
                        part.unlink(missing_ok=True)
                        continue
                elif response.status_code == 200:
                    offset = 0  # Host ignored the Range header.
                else:
                    continue
                with part.open("ab" if offset else "wb") as file:
                    for chunk in response.iter_content(BLOCK):
                        offset += len(chunk)
                        if offset > size:
                            break
                        file.write(chunk)
                        report(offset)
        except requests.RequestException:
            continue
        if offset < size:
            continue
        if offset == size and digest(part) == expected:
            os.replace(part, destination)
            return
        part.unlink(missing_ok=True)
    raise RuntimeError("Model file unavailable or failed verification")


def install(root):
    manifest = json.loads((RESOURCES / "model.json").read_text())
    base_url = f"https://huggingface.co/{manifest['repo']}/resolve/{manifest['revision']}"
    total = sum(item["bytes"] for item in manifest["files"].values())
    completed, last = 0, -1

    def progress(count):
        nonlocal last
        percent = int(100 * (completed + count) / total)
        if percent != last:
            print(f"model {percent}", flush=True)
            last = percent

    for name, item in manifest["files"].items():
        fetch(item, f"{base_url}/{name}", root / "base" / name, progress)
        completed += item["bytes"]

    profile = root / "profiles" / "xqc"
    profile.mkdir(parents=True, exist_ok=True)
    reference = manifest["reference"]
    fetch(reference, reference["url"], profile / "voice.wav", lambda _: None)
    shutil.copyfile(RESOURCES / "Reference" / "transcript.txt", profile / "transcript.txt")
    print("checking", flush=True)
    # Run one short silent inference with networking disabled before enabling.
    import runpy
    worker = runpy.run_path(str(RESOURCES / "streamer.py"))
    voice = worker["load_voice"]("xqc")
    count = sum(len(a) for a, _ in worker["render"](voice, {"text": "Ready!", "zh": False}))
    if count < 1200:
        raise RuntimeError("Voice produced no audio")


if __name__ == "__main__":
    root = Path(sys.argv[1]).resolve()
    os.environ["RAGE_VOICE_ROOT"] = str(root)
    try:
        install(root)
    except OSError as error:
        sys.exit(28 if error.errno == 28 else 34)
    except Exception as error:
        print(type(error).__name__, file=sys.stderr)
        sys.exit(34)
