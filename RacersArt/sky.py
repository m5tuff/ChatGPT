"""Static seamless sky panorama. Layer cloud banks at two elevations."""
from pathlib import Path
import numpy as np
from PIL import Image

rng = np.random.default_rng(413)
w, h = 2048, 1024
def noise(n):
    field = rng.standard_normal((n//2,n)).astype('f')
    padded = np.pad(field,((0,0),(2,2)),mode='wrap')
    return np.asarray(Image.fromarray(padded).resize((w+4*w//n,h),Image.Resampling.BICUBIC))[:,2*w//n:-2*w//n]
def sat(x):
    return np.clip(x,0,1)
def mix(a,b,t):
    return np.array(a)+(np.array(b)-a)*t[:,:,None]
alt = (h/2-np.arange(h)[:,None])/(h/2)
sky = mix([178,224,255],[19,96,212],sat(alt*1.65)**.58)
field = sum(noise(16<<i)*.59**i for i in range(7))
cloud = sat((field-.48)*2.1)*sat((.52-alt)*6)*sat((alt-.02)*16)
light = sat(.62+.43*(field-np.roll(field,-9,axis=0)))
rgb = mix(sky,mix([153,189,233],[255,253,248],light),cloud)
Image.fromarray(rgb.astype('uint8')).save(Path(__file__).resolve().parents[1]/'GodotRacers'/'summer.jpg',quality=96)
