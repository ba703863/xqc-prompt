"""Drive the real worker through pipes, replacing only the output device."""
import json
from pathlib import Path
import subprocess
import sys
import time

app = Path(sys.argv[1]) if len(sys.argv) > 1 else Path.home() / "Applications/Rage Prompt.app/Contents/Resources/streamer.py"
child = """
import runpy, sys
import sounddevice as sd
class Capture:
    def __init__(self, samplerate, **kw):
        assert samplerate == 24000
        self.peak = 0
        self.count = 0
    def start(self): pass
    def write(self, samples):
        self.count += len(samples)
        self.peak = max(self.peak, abs(samples).max())
    def stop(self):
        assert self.peak > .02 and self.count > 12000
    def close(self): pass
sd.OutputStream = Capture
runpy.run_path(sys.argv.pop(1), run_name="__main__")
"""
with subprocess.Popen([sys.executable, "-IB", "-u", "-c", child, str(app), "--profile", "xqc"],
                      text=True, stdin=subprocess.PIPE, stdout=subprocess.PIPE) as worker:
    def expect(label):
        while True:
            line = worker.stdout.readline()
            assert line and not line.startswith("failed"), line
            if line.strip() == label:
                return
    expect("ready")
    for i, text in enumerate(["Check the jump. Keep the height the same.", "帮我测试一下这个跳跃。"]):
        start = time.monotonic()
        print(json.dumps({"id": i, "text": text, "zh": i == 1}), file=worker.stdin, flush=True)
        expect(f"playing {i}")
        print("First audio", i, round(time.monotonic() - start, 2), "s")
        expect(f"done {i}")
    print(json.dumps({"id": 7, "text": "Make the splash screen slower. " * 20, "zh": False}), file=worker.stdin, flush=True)
    expect("playing 7")
    print("{}", file=worker.stdin, flush=True)
    print(json.dumps({"id": 8, "text": "New prompt after cancellation.", "zh": False}), file=worker.stdin, flush=True)
    expect("playing 8")
    expect("done 8")
    worker.stdin.close()
    assert worker.wait(timeout=15) == 0
print("English and Chinese worker playback passed using a silent test device.")
