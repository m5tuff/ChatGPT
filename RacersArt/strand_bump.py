"""Bake seamless tuft and strand slopes (RG) and cavity shading (B)."""
from pathlib import Path
import numpy as np
from PIL import Image

rng = np.random.default_rng(42)
size = 512
shape = (size, size)


def noise(radius):
    # Periodic Gaussian noise keeps the broad shading continuous across tiles.
    f = np.fft.fftfreq(size) * (2 * np.pi * radius)
    kernel = np.exp(-0.5 * (f[:, None]**2 + f**2))
    field = np.fft.ifft2(np.fft.fft2(rng.normal(size=shape)) * kernel).real
    return (field - field.mean()) / field.std()


patches = noise(26)
flow = noise(45)
tufts = np.zeros(shape)
strands = np.zeros(shape)
y, x = np.mgrid[-48:49, -48:49]
for _ in range(210):
    u, v = rng.integers(size, size=2)
    key = ((v+y) % size, (u+x) % size)
    vigor = np.clip(0.73 + 0.21*patches[v, u] + rng.normal(0, 0.16), 0.28, 1)
    angle = flow[v, u] + rng.normal(0, 0.7)
    length = rng.uniform(19, 38)
    width = rng.uniform(0.43, 0.87) * length
    along = x*np.sin(angle) + y*np.cos(angle)
    across = x*np.cos(angle) - y*np.sin(angle)
    mound = np.maximum(0, 1 - ((along-3)/length)**2 - (across/width)**2)
    tufts[key] = np.maximum(tufts[key], vigor*mound**1.5)

    # Each fan shares a root zone. Its taller central blades curve together.
    for offset in np.linspace(-1, 1, rng.integers(8, 17)):
        reach = length * rng.uniform(0.87, 1.38) * (1.0 - 0.27*offset**2)
        t = (along + 0.38*length) / reach
        center = offset*width*(0.30 + t) + rng.uniform(-5, 5)*t*t
        radius = rng.uniform(1.7, 3.8) * (1 - 0.8*np.clip(t, 0, 1))
        ridge = np.maximum(0, 1 - ((across-center)/radius)**2)
        ridge *= np.maximum(0, 4*t*(1-t))
        strands[key] = np.maximum(strands[key], vigor*ridge*rng.uniform(0.55, 1))

# Weight each frequency separately so the tufts survive mip filtering.
broad = 0.6*tufts + 0.12*patches + 0.07*noise(7)
height = 4.2*broad + 0.66*strands
dx, dz = [(np.roll(height, 1, k)-np.roll(height, -1, k))*0.5 for k in (1, 0)]
shade = 0.30 + 0.65*broad + 0.39*strands
data = np.stack((0.5+dx, 0.5+dz, shade), axis=-1)
out = Path(__file__).resolve().parents[1]/'GodotRacers'/'strand_bump.png'
Image.fromarray(np.rint(data.clip(0, 1)*255).astype('uint8')).save(out)
