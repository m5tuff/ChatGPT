"""Original 80 BPM island overture and seamless location beds."""
from pathlib import Path
import subprocess
import numpy as np

out = Path(__file__).resolve().parents[1] / 'GodotRacers'
rate = 32000
t = np.arange(12*rate)/rate
rng = np.random.default_rng(42)
tau = 2*np.pi

def save(name, x):
    x = x * (.72/np.max(abs(x)))
    subprocess.run(['ffmpeg','-loglevel','error','-y','-f','f32le','-ar',str(rate),
                    '-ac','1','-i','-','-c:a','libvorbis','-q:a','4',str(out/(name+'.ogg'))],
                   input=x.astype('<f4').tobytes(),check=True)

def band(center,width):
    f = np.fft.rfftfreq(len(t),1/rate)
    x = np.fft.irfft(np.fft.rfft(rng.normal(size=len(t))) * np.exp(-.5*((f-center)/width)**2))
    return x/x.std()

def call(start,duration,base,sweep):
    u = np.clip((t-start)/duration,0,1)
    phase = tau*np.cumsum(base+sweep*np.sin(np.pi*u**.65)+14*np.sin(92*t))/rate
    return (np.sin(phase)+.28*np.sin(2*phase))*np.sin(np.pi*u)**2

swell = (.5+.5*np.sin(tau*t/4+.55*np.sin(tau*t/6)))
sea = .42*band(165,84)+swell*(.34*band(600,280)+.15*band(2350,800))
for start in [2,2.52,9.3]:
    sea += .49*call(start,.46,680,440)
save('shore',sea)
forest = band(360,181)*.3+(.34*band(2600,900)+.13*band(5200,1100))*(.64+.26*band(.4,.21)+.09*band(14,5))
for start in [1.1,1.31,7,7.27,7.43]:
    forest += .32*call(start,.15,2170,720)
save('grove',forest)
traffic = .25*band(108,43)+band(710,320)*(.13+.31*swell)+.07*band(1690,420)
save('avenue',traffic+.18*call(5,.36,372,-5)+.11*call(5,.36,468,-5))

mix = np.zeros_like(t)
def pluck(start,note,level,decay):
    x = np.maximum(0,t-start)
    a = tau*440*2**((note-69)/12)*x
    mix[:] += level*(np.sin(a)+.21*np.sin(2*a)+.11*np.sin(3.012*a))*(1-np.exp(-300*x))*np.exp(-x/decay)

for bar,(chord,melody) in enumerate([
    ([50,57,62,66],[74,78,81,83,81]),([47,54,62,66],[78,76,74,73,74]),
    ([43,55,59,62],[71,74,79,83,86]),([50,57,62,66],[81,76,78,81,86])]):
    start = bar*3
    for j,key in enumerate(chord):
        pluck(start+.032*j,key,.29,1.1)
        pluck(start+1.5+.026*j,key,.19,.52)
    for beat,key in zip([0,.56,.75,1.5,2.06],melody):
        pluck(start+beat,key,.53,.35)
        pluck(start+beat+.018,key+12,.12,.19)
    for j in range(8):
        x=t-start-j*.375
        mix += .07*band(6200,1650)*(x>=0)*np.exp(-np.maximum(x,0)*48)
save('overture',(mix+.16*np.roll(mix,6000))*np.clip((12-t)*2,0,1)*np.clip(t*50,0,1))
