"""Original arcade score, interface sounds, and a local voice take."""
import wave
from pathlib import Path
import numpy as np
from scipy.signal import resample_poly

out=Path(__file__).parent/"public"
with wave.open(str(out/"streamer.wav")) as f:
    speech=resample_poly(np.frombuffer(f.readframes(f.getnframes()),'<i2')/32768.,48000,f.getframerate())
with wave.open(str(out/"callout.wav")) as f:
    callout=resample_poly(np.frombuffer(f.readframes(f.getnframes()),'<i2')/32768.,48000,f.getframerate())
sr=48000
mix=np.zeros((sr*15,2))
def add(at, ar, pan=0):
    i=int(at*sr)
    length=min(len(ar),len(mix)-i)
    if length>0:
        mix[i:i+length]+=ar[:length,None]*[1-max(0,pan),1+min(0,pan)]
def synth(at,hz,len_s,vol=0.08,shape='square',end=None,pan=0):
    t=np.arange(int(len_s*sr))/sr
    ph=2*np.pi*(t*hz+(0 if end is None else (end-hz)*t*t/(2*len_s)))
    if shape=='sin': val=np.sin(ph)
    if shape=='square': val=np.tanh(4*np.sin(ph))
    if shape=='saw': val=np.sin(ph)+.4*np.sin(2*ph)+.2*np.sin(3*ph)
    if shape=='noise': val=np.random.default_rng(int(at*900)).normal(size=len(t))*.42
    env=np.minimum(t/.004,1)*np.maximum(0,1-t/len_s)**1.45
    add(at,vol*val*env,pan)
def note(n):return 440*2**((n-69)/12)
for i in range(60):
    at=i*.25
    b=i%16
    gain=.35 if 2.65<at<8.9 else 1
    if i%2==0:
        synth(at,125,.17,.22*gain,'sin',36)
        synth(at+0.005,note([38,38,41,45,34,34,36,36][b//2]),.32,.13*gain,'saw')
    if i%4==2:
        synth(at,310,.14,.11*gain,'sin',130)
        synth(at,0,.14,.10*gain,'noise')
    synth(at+.125,0,.04,.044*gain,'noise',pan=(-.45 if b%2 else .45))
    if b in [0,3,6,7,10,11,13,15]:
        synth(at,note([74,72,77,69,81,79,76,77][[0,3,6,7,10,11,13,15].index(b)]),.19,.053*gain,'square',pan=.25)
        synth(at+.105,note(74+b%3),.1,.022*gain,'sin',pan=-.3)
for hit in [.93,2.6,4.27,5.93,7.6]:
    synth(hit,380,.18,.1 if hit<2.8 else .048,'square',83)
    synth(hit,0,.19,.075,'noise')
for i in range(12):synth(.45+.085*i,650+i%3*86,.05,.04,'sin',100)
for at in [1.96,2.48,8.95,11.73]:
    synth(at,280,.09,.13,'square',630)
    synth(at+.07,710,.21,.10,'saw',1090)
for i in range(10):synth(9.20+i*.078,310*1.16**i,.103,.063,'square')
for j,n in enumerate([74,77,81,86]):
    synth(10.08+j*.094,note(n),.5,.088,'saw')
for j,n in enumerate([62,69,74,77,81]):
    synth(12.04+j*.08,note(n),.58,.091,'saw')
speech=speech/np.max(abs(speech))*.83
mix[int(9.15*sr):int(11.35*sr)] *= .48
add(2.8,speech)
add(9.25,callout/np.max(abs(callout))*.75)
mix[-5500:]*=np.linspace(1,0,5500)[:,None]
with wave.open(str(out/'mix.wav'),'wb') as w:
    w.setnchannels(2);w.setsampwidth(2);w.setframerate(sr)
    w.writeframes((np.tanh(1.45*mix)*30800).astype('<i2').tobytes())
