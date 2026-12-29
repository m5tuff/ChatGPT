"""Equirectangular cloud banks and layered islands. Azimuth zero faces +X."""
from pathlib import Path
import numpy as np
from PIL import Image
rng=np.random.default_rng(413)
w,h=4096,1024
# Extend distant terrain below zero elevation to meet the finite water plane.
angle=np.arange(w)*2*np.pi/w
alt=(.5-np.arange(h)[:,None]/h)*np.pi
def field(n):
    a=rng.standard_normal((n//2,n)).astype('f')
    a=np.pad(a,((0,0),(2,2)),mode='wrap')
    return np.asarray(Image.fromarray(a).resize((w+4*w//n,h),Image.Resampling.BICUBIC))[:,2*w//n:-2*w//n]
def sat(x):return np.clip(x,0,1)
def mix(a,b,t):return np.array(a)+(np.array(b)-a)*t[:,:,None]
sky=mix([185,226,255],[26,107,208],sat(alt*1.6)**.56)
noise=sum(field(32<<i)*.59**i for i in range(7))
cloud=sat((noise-.49)*2.8)*sat((.85-alt)*5)*sat((alt+.01)*15)
light=sat(.66+.26*(noise-np.roll(noise,-7,axis=0)))
rgb=mix(sky,mix([143,183,224],[255,254,248],light),cloud)
# Broken ridges, sunward facets and mist at the foot of the headlands.
for a,r,height,base in [(.966,.126,.069,[118,173,216]),(.935,.086,.035,[87,145,194]),
                         (.105,.255,.098,[109,166,210]),(.035,.271,.13,[79,144,191]),
                         (2.12,.24,.086,[111,167,210])]:
    x=(angle-a+np.pi)%(2*np.pi)-np.pi
    ridge=np.maximum(0,1-abs(x/r))**.82
    for scale in [24,57,128,280,610]:
        ridge+=np.sin(scale*x+rng.uniform(0,6))*3.6/scale
    shore=sat(1-abs(x/r))
    profile=(height*ridge+.03)*sat(shore*2.7)**.8-.03
    mask=(profile>alt)&(profile>-.03)&(abs(x)<r)
    slope=np.gradient(profile)*90
    color=np.array(base)+np.clip(slope[:,None]*11,-9,9)
    haze=sat(1-(alt+.026)/.062)*.64
    rgb=np.where(mask[:,:,None],mix(color,[183,223,246],haze),rgb)
Image.fromarray(rgb.clip(0,255).astype('uint8')).save(Path(__file__).resolve().parents[1]/'GodotRacers'/'summer.jpg',quality=96)

# Tileable water microstructure, shared across both scrolling wave layers.
w,h=256,256
waves=sum(field(16<<i)*.76**i for i in range(4))
Image.fromarray(np.clip(128+waves*36,0,255).astype('uint8')).save(Path(__file__).resolve().parents[1]/'GodotRacers'/'ripples.png')
