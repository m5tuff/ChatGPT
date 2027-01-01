"""Periodic texture for Beach Track stone, sand, and refracted sunlight."""
import numpy as np
from scipy.ndimage import gaussian_filter
from scipy.spatial import cKDTree
from PIL import Image
from pathlib import Path
rng=np.random.default_rng(855)
n=512
def noise(s):
 a=gaussian_filter(rng.normal(size=(n,n)),s,mode='wrap')
 return a/a.std()
uv=(np.indices((n,n)).T/n+np.stack([noise(12),noise(12)],axis=-1)*.008)%1
d=cKDTree(rng.random((64,2)),boxsize=1).query(uv,k=2)[0]
x=d[:,:,1]-d[:,:,0]
light=np.exp(-x*175)*.85+np.exp(-x*36)*.32
grain=.5+noise(.4)*.12+noise(2)*.07+noise(6)*.08
out=np.stack([light,grain,.5+noise(18)*.14+noise(6)*.05],axis=-1)
Image.fromarray(np.uint8(out.clip(0,1)*255)).save(Path(__file__).resolve().parents[1]/'GodotRacers/tracks/surf.png')
