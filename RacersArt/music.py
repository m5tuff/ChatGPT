"""Sunberry Sprint — original loop. Run with Python, numpy and ffmpeg."""
import subprocess
from pathlib import Path
import numpy as np

sr = 44100
beat = sr * 60 / 144
length = round(160 * beat)
mix = np.zeros((length, 2))
random = np.random.default_rng(815)
tau = 2*np.pi

def add(at, wave, pan=0):
    start = round(at * beat) % length
    stereo = wave[:, None] * np.sqrt([1-pan,1+pan])
    n = min(len(wave), length-start)
    mix[start:start+n] += stereo[:n]
    if n < len(wave):
        mix[:len(wave)-n] += stereo[n:]

def play(at, key, dur, voice, pan=0, gain=1):
    t = np.arange(round(dur * beat))/sr
    p = tau*440*2**((key-69)/12)*t
    env = np.minimum(t*230,1)*np.minimum((t[-1]-t)*24,1)
    if voice == 'bass':
        s = .24*np.tanh(1.4*np.sin(p)+.42*np.sin(2*p)+.19*np.sin(3*p))
    elif voice == 'keys':
        s = .088*np.sin(p+1.4*np.sin(2*p)*np.exp(-13*t))*np.exp(-6*t)
    elif voice == 'bell':
        s = .085*(np.sin(p)+.25*np.sin(3.01*p))*np.exp(-7*t)
    else:
        p = p+.047*np.sin(35*t)
        s = .145*(np.sin(p)+.31*np.sin(2*p)+.19*np.sin(3*p)+.2*np.sin(.997*p))
        s *= .72+.28*np.exp(-13*t)
        add(at+.75,s*env*.17,-.55)
        add(at+1.5,s*env*.08,.55)
    add(at,s*env*gain,pan)

t = np.arange(sr//3)/sr
kick = .55*np.sin(tau*(51*t+2.7*(1-np.exp(-58*t))))*np.exp(-16*t)
noise = random.normal(size=len(t))
high = np.diff(noise,prepend=0)
hat = .038*high*np.exp(-75*t)
snare = (.095*noise+.145*np.sin(tau*193*t))*np.exp(-21*t)
# Root bass and compact keyboard voicings
chords = {
 'C':(36,60,64,67,71),'D':(38,60,62,65,69),'E':(40,59,62,64,67),
 'F':(41,60,64,65,69),'G':(31,59,62,65,69),'A':(33,60,64,67,69),
 'B':(35,59,62,67,71),'S':(31,60,62,65,67)}
# Scale steps, a dot is a rest, '-' ties the previous eighth.
themes = [
 ('CFAGCEDG',['2-4.654.','3.5-2-1.','0-24.65-','4-.12-1.','2.4-7-6.','4.21.42.','1-3.5-7.','6-4.1-..']),
 ('FEADFEGS',['5-7-9.87','6-4-2-..','4.57.95.','3-1-3.45','7-5-3-2.','4.2-1.02','1-4-6.54','3-1-4-..']),
 ('CBAFFEDG',['7.4.2.4.','6.4.1.4.','5.4.2.0.','3.2.0.2.','5-..3-..','4-..2-..','3.5.7.8.','6-.4.21.']),
 ('CFAGCEDG',['2-4.657.','5.7-5-3.','0-24.97-','6-.54-1.','2.4-7-9.','8.64.62.','1-3.5-7.','8-6.4-..']),
 ('FAEDFASG',['9-7.5-3.','4.5-7.9.','8-6.4-2.','3.1-3.5.','7-9.875.','4.2-0.2.','3-5-4-1.','4-.61-..'])]
scale = [72,74,76,77,79,81,83,84,86,88]
for section,(changes,lines) in enumerate(themes):
    for bar,(ch,line) in enumerate(zip(changes,lines)):
        b = section*32+4*bar
        bass,*keys = chords[ch]
        light = section==2 and bar<6
        for i in range(4):
            if not light or i%2==0:
                add(b+i,kick)
            if i%2:
                add(b+i,snare,.09)
                add(b+i+.035,snare*.48,-.17)
            add(b+i+.5,hat,.38)
            add(b+i,hat*.38,-.4)
            if bar==7 and i==3:
                for j in range(1,4):
                    add(b+i+j*.25,snare*.61,j*.23-.4)
        for offset,step,dur in [(0,0,.7),(.75,12,.23),(1.5,7,.4),(2,0,.65),(2.75,12,.42),(3.5,7,.39)]:
            if not light or step==0:
                play(b+offset,bass+step,dur,'bass')
        for offset in ([0,2] if light else [.5,1.5,2.5,3.25]):
            for k,n in enumerate(keys):
                play(b+offset+.008*k,n,.68,'keys',-.55+.29*k)
        for i,c in enumerate(line):
            if c.isdigit():
                dur = .43+.5*(len(line[i+1:])-len(line[i+1:].lstrip('-')))
                play(b+i*.5,scale[int(c)],dur,'bell' if light else 'lead',-.11)
                if section in (1,3,4) and i%2==0:
                    play(b+i*.5,scale[int(c)]+12,dur,'bell',.43,.56)
            if i in (3,7) and not light:
                play(b+i*.5+.25,keys[(bar+i)%4]+12,.62,'bell',.54,.74)
mix = np.tanh(mix*1.48)*.82
print('Seconds, peak, RMS, boundary delta:',length/sr,np.abs(mix).max(),np.sqrt(np.mean(mix**2)),mix[0]-mix[-1])
target = Path(__file__).resolve().parents[1]/'GodotRacers'/'music.ogg'
subprocess.run(['ffmpeg','-loglevel','error','-y','-f','f32le','-ar',str(sr),'-ac','2','-i','-','-c:a','libvorbis','-q:a','5',str(target)],input=mix.astype('<f4').tobytes(),check=True)
