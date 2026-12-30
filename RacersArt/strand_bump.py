"""Generate a seamless 2 m grass patch. RG = horizontal slopes, B = cavity shade."""
from pathlib import Path
import numpy as np
from PIL import Image

rng = np.random.default_rng(42)
size = 512
height = np.zeros((size, size))
y, x = np.mgrid[-32:33, -32:33]
for _ in range(2600):
    u, v = rng.integers(size, size=2)
    angle = 0.85*np.sin(2*np.pi*(2*u+v)/size) + rng.normal(0, 0.73)
    length = rng.uniform(11, 27)
    t = (x*np.sin(angle) + y*np.cos(angle))/length
    side = x*np.cos(angle) - y*np.sin(angle) - rng.uniform(-5,5)*t*t
    width = rng.uniform(1.7, 3.3) * (1 - 0.48*np.clip(t,-1,1))
    ridge = np.maximum(0, 1-(side/width)**2) * np.maximum(0, 1-t*t)
    key = ((v+y)%size, (u+x)%size)
    height[key] = np.maximum(height[key], ridge*rng.uniform(0.45,1.0))
dx, dz = [(np.roll(height,1,k)-np.roll(height,-1,k))*0.5 for k in (1,0)]
data = np.stack((0.5+dx,0.5+dz,height),axis=-1)
out = Path(__file__).resolve().parents[1]/'GodotRacers'/'strand_bump.png'
Image.fromarray(np.rint(data.clip(0,1)*255).astype('uint8')).save(out)

# Keep the blurred patch relief separate so both layers can tile independently.
cells = np.asarray(Image.open(Path(__file__).with_name('grass_cells.png')), dtype=float) / 255
dx, dz = [(np.roll(cells, 1, k)-np.roll(cells, -1, k))*1.93 for k in (1, 0)]
patch = np.stack((0.5+dx, 0.5+dz, cells), axis=-1)
Image.fromarray(np.rint(patch.clip(0, 1)*255).astype('uint8')).save(out.with_name('grass_cells.png'))
