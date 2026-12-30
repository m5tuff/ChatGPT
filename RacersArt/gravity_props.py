"""Re-export individual props from Sunberry's batched scenery for Gravity Lab."""
import ast
from math import cos, sin, tau
from pathlib import Path
import random

import numpy as np

root = Path(__file__).resolve().parent
output = root.parent / 'GodotRacers/gravity'
rng = random.Random(437)
rand, pick = rng.uniform, rng.choice
trees, roots = [], []
distant, crown = False, None


def clear_mouth(x, z):
    # No tunnel exclusion zone in the lab.
    return False


def generators(name, names):
    # Load only modelling functions. The full scripts reset Blender's scene
    # and regenerate all the track's assets at module scope.
    path = root / name
    module = ast.parse(path.read_text())
    module.body = [f for f in module.body if isinstance(f, ast.FunctionDef) and f.name in names]
    exec(compile(module, str(path), 'exec'), globals())


def export(name, offset=0):
    with (output / (name+'.obj')).open('w') as f:
        print('o', name, file=f)
        base = 1
        for vertices, faces, uv, *normals in cells.values():
            for x, y, z in vertices:
                print(f'v {x-offset:.5f} {z:.5f} {-y:.5f}', file=f)
            for u, v in uv:
                print(f'vt {u:.6f} {v:.6f}', file=f)
            for x, y, z in normals[0] if normals else [(0, 0, 1)]*len(vertices):
                length = (x*x+y*y+z*z)**.5
                print(f'vn {x/length:.4f} {z/length:.4f} {-y/length:.4f}', file=f)
            for face in faces:
                print('f', *(f'{i+base}/{i+base}/{i+base}' for i in face), file=f)
            base += len(vertices)
    cells.clear()


cells = {}
generators('island.py', ['bark', 'spray', 'tree'])
for species, x in [('pine', 4), ('maple', 1), ('maple', 5)]:
    tree(x, 0, 0, 1, species)
    export(species+str(x), x)
generators('verge.py', ['polygon', 'spray', 'stump'])
stump((0, 0, 0), .78)
export('stump')
for index in [0, 4, 5, 6, 7, 9]:
    for k in range(3):
        spray((0, -.07, 0), 2.09*k, 1.4, rand(.77, 1.14), index, .33)
    export('plant'+str(index))
