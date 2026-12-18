"""Verify that the exported films use the installed xQc fan preset takes."""
import subprocess
import wave
from pathlib import Path

import numpy as np
from scipy.signal import resample_poly

base = Path(__file__).resolve().parent
for cut, duration, takes in [
    ("rage-prompt", 15, [("hype", 0.1), ("xqc", 2.6), ("winner", 9.14)]),
    ("mega-cook-swarm", 19, [("hive", 0.4), ("xqc", 8.1), ("winner", 13.24)]),
]:
    path=base/'out'/(cut+'.mp4')
    sound=np.frombuffer(subprocess.check_output(['ffmpeg','-loglevel','error','-i',str(path),'-vn','-ac','1','-ar','24000','-f','f32le','-']),dtype='<f4')
    assert abs(len(sound)/24000-duration)<0.08
    for name,offset in takes:
        with wave.open(str(base/'public'/(name+'.wav')),'rb') as wav:
            reference=resample_poly(np.frombuffer(wav.readframes(wav.getnframes()),'<i2')/32768.,24000,wav.getframerate())
        start=round(offset*24000)
        decoded=sound[start:start+len(reference)]
        corr=np.corrcoef(reference,decoded)[0,1]
        print(f"{cut}  {name}  {offset:.2f}s  voice correlation {corr:.3f}")
        assert corr > 0.84, "Export does not match the expected local voice or timing"
