"""Mix the untouched 24 kHz fan-preset takes with original arcade sounds."""
import wave
from pathlib import Path
import numpy as np
from scipy.signal import resample_poly

out = Path(__file__).parent / 'public'
sr = 48000
def take(name):
    with wave.open(str(out/(name+'.wav'))) as f:
        audio = np.frombuffer(f.readframes(f.getnframes()),'<i2')/32768.
        return resample_poly(audio,sr,f.getframerate())

def render(name,seconds,voices,send,score,cta):
    mix=np.zeros((sr*seconds,2))
    def add(at, ar, pan=0):
        i=int(round(at*sr))
        length=min(len(ar),len(mix)-i)
        if length>0:
            mix[i:i+length]+=ar[:length,None]*[1-max(0,pan),1+min(0,pan)]
    def synth(at,hz,len_s,vol=.08,shape='square',end=None,pan=0):
        t=np.arange(int(len_s*sr))/sr
        ph=2*np.pi*(t*hz+(0 if end is None else (end-hz)*t*t/(2*len_s)))
        if shape=='sin': val=np.sin(ph)
        if shape=='square': val=np.tanh(4*np.sin(ph))
        if shape=='saw': val=np.sin(ph)+.4*np.sin(2*ph)+.2*np.sin(3*ph)
        if shape=='noise': val=np.random.default_rng(int(at*900)).normal(size=len(t))*.42
        env=np.minimum(t/.004,1)*np.maximum(0,1-t/len_s)**1.45
        add(at,vol*val*env,pan)
    def note(n):return 440*2**((n-69)/12)
    for i in range(seconds*4):
        at=i*.25
        b=i%16
        if i%2==0:
            synth(at,125,.17,.20,'sin',36)
            synth(at+.005,note([38,38,41,45,34,34,36,36][b//2]),.32,.115,'saw')
        if i%4==2:
            synth(at,310,.14,.095,'sin',130)
            synth(at,0,.14,.08,'noise')
        synth(at+.125,0,.04,.04,'noise',pan=(-.45 if b%2 else .45))
        if b in [0,3,6,7,10,11,13,15]:
            synth(at,note([74,72,77,69,81,79,76,77][[0,3,6,7,10,11,13,15].index(b)]),.19,.048,'square',pan=.25)
    for hit in [0.93,2.6,4.27,5.93]:
        synth(hit+(6.6 if name=='double' else 0),380,.18,.07,'square',83)
    for at in [*send,score,cta]:
        synth(at,280,.09,.105,'square',630)
        synth(at+.07,710,.21,.078,'saw',1090)
    for i in range(10):synth(score+.21+i*.078,310*1.16**i,.103,.057,'square')
    for j,n in enumerate([74,77,81,86]):synth(score+1.19+j*.094,note(n),.5,.077,'saw')
    for j,n in enumerate([62,69,74,77,81]):synth(cta+.17+j*.08,note(n),.58,.078,'saw')
    # Duck the instrumental under speech. No pitch shifting or time stretching.
    times=np.arange(len(mix))/sr
    envelope=np.ones(len(mix))
    for at,t in voices:
        end=at+len(take(t))/sr
        envelope=np.minimum(envelope,np.interp(times,[at-.14,at,end,end+.22],[1,.29,.29,1]))
    mix*=envelope[:,None]
    for at,t in voices:
        ar=take(t)
        add(at,ar/np.max(abs(ar))*.84)
    mix[-5800:]*=np.linspace(1,0,5800)[:,None]
    with wave.open(str(out/(name+'.wav')),'wb') as w:
        w.setnchannels(2);w.setsampwidth(2);w.setframerate(sr)
        w.writeframes((np.tanh(1.23*mix)*31200).astype('<i2').tobytes())

render('mix',15,[(.1,'hype'),(2.6,'xqc'),(9.14,'winner')],[1.95,2.46],8.9,11.8)
render('double',19,[(.4,'hive'),(8.1,'xqc'),(13.24,'winner')],[.22,7.64,7.97],13,16)
