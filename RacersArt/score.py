"""Build game audio from the seven supplied MP3s. Pass their folder as argument."""
from pathlib import Path
import math, subprocess, sys, wave, array

root = Path(__file__).resolve().parents[1] / 'GodotRacers' / 'soundtrack'
root.mkdir(exist_ok=True)
songs = {
    'Lobby Lagoon': ('lobby', 'anull'),
    'Race Carts Ready': ('tour', 'atrim=end=15,afade=t=out:st=14.75:d=0.25'),
    'Start Race': ('grid', 'anull'),
    'Lap complete': ('lap_complete', 'anull'),
}
for i in range(1,4):
    songs[f'Chromatic Crescendo_lap{i}'] = (f'lap{i}', 'anull')
for title,(name,filters) in songs.items():
    source, = Path(sys.argv[1]).rglob(title+'.mp3')
    subprocess.run(['ffmpeg','-loglevel','error','-y','-i',source,'-vn','-map_metadata','-1',
                    '-af',filters,'-ar','44100','-c:a','libvorbis','-q:a','4',root/(name+'.ogg')],check=True)

rate = 44100
samples = array.array('h')
for i in range(4):
    length, freq = (.48, 1040) if i == 3 else (.19, 520)
    for n in range(round(rate*(length if i==3 else 1))):
        t = n/rate
        phase = math.tau*freq*t
        env = max(0,min(1,t/.005,(length-t)/.06))
        samples.append(round(18500*env*(math.sin(phase)+.17*math.sin(2*phase))))
if sys.byteorder == 'big':
    samples.byteswap()
with wave.open(str(root/'countdown.wav'),'wb') as sound:
    sound.setparams((1,2,rate,0,'NONE','not compressed'))
    sound.writeframes(samples.tobytes())

# Trigger individual cues from the same physics tick as each HUD change.
for name, start, duration in [('tick', 0, .19), ('go', 3, .48)]:
    with wave.open(str(root/(name+'.wav')), 'wb') as sound:
        sound.setparams((1,2,rate,0,'NONE','not compressed'))
        sound.writeframes(samples[start*rate:start*rate+round(duration*rate)].tobytes())
