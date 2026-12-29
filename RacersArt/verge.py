"""Roadside meadow and coppice. Run with Blender 5.3 Python after road.py."""
import json
from math import cos, sin, tau
from pathlib import Path
from mill_channel import clear_mouth
from random import Random
from tempfile import TemporaryDirectory

import bpy
import numpy as np
from PIL import Image, ImageDraw

root = Path(__file__).resolve().parents[1] / 'GodotRacers'
path = np.array(json.loads((root / 'road/path.json').read_text()))
widths=np.array(json.loads((root/'road/widths.json').read_text()))
bpy.ops.wm.read_factory_settings(use_empty=True)
rng = Random(213)
rand = rng.uniform
pick = rng.choice


def pigment(c, value):
    return tuple(min(255, int(k*value)) for k in c)


def paint(index):
    tile = Image.new('RGBA', (256, 256))
    draw = ImageDraw.Draw(tile)

    def pt(p):
        return p.real, p.imag

    def blade(p, v, w, c):
        normal = 1j*v*w/abs(v)
        mid = p+v*.45
        for sign in (-1, 1):
            edge = sign*normal
            draw.polygon([pt(x) for x in (p, mid+edge, p+.73*v+.79*edge,
                                          p+v, mid-.09*edge)], pigment(c, 1+.17*sign))

    def flower(p, r, color, petals):
        angle = rand(0, tau)
        for i in range(petals):
            a = angle+i*tau/petals
            blade(p, r*complex(cos(a), .86*sin(a)), r*2.35/petals,
                  pigment(color, rand(.8, 1.15)))
        draw.ellipse([pt(p-r*(.3+.3j)), pt(p+r*(.3+.3j))], '#ffb629')
        draw.ellipse([pt(p-r*(.21+.21j)), pt(p+r*.19)], '#fff789')

    if index in (0, 1, 2, 3):
        # Curving tufts with a separate sunlit tip on each blade.
        color = [(117, 169, 41), (151, 185, 49), (65, 123, 44), (184, 162, 46)][index]
        for j in range(60):
            x = rand(-80, 80)
            h = rand(89, 228)*(1-.54*(x/80)**2)
            v = complex(x*.54+rand(-27, 27), -h)
            start = complex(128+x*.67, 254)
            width = rand(3, 10)
            shade = rand(.76, 1.15)
            for k in range(4):
                t = (k+1)/4
                end = complex(128+x*.67+v.real*t*t, 254+v.imag*t)
                w = width*(1-t*t)
                draw.polygon([pt(start-width*.72), pt(start+width*.72), pt(end+w), pt(end-w)],
                             pigment(color, shade*(.38+.81*t)))
                start = end
    elif index in (4, 5, 6, 7):
        # Alpine daisies and tall lupines, with an understory of spear leaves.
        colors = [(255, 247, 215), (255, 158, 16), (119, 68, 238), (237, 80, 136)]
        for i in range(8 if index < 6 else 5):
            p = complex(128+rand(-52, 52), 252)
            peak = complex(128+rand(-86, 86), rand(30, 116) if index < 6 else rand(17, 74))
            draw.line([pt(p), pt(peak)], '#54842b', width=4)
            for j in range(8):
                leaf = p+(peak-p)*j*.052
                blade(leaf, complex((-1)**j*rand(22, 47), rand(-57, -11)),
                      rand(5, 11), pigment((64, 121, 34), rand(.59, 1.28)))
            if index < 6:
                flower(peak, rand(17, 28), colors[index-4], 9)
            else:
                for j in range(14):
                    bloom = peak+(p-peak)*(.53-j*.04)+(-1)**j*(11-j*.66)
                    flower(bloom, 15-j*.64, pigment(colors[index-4], .64+j*.055), 5)
    elif index in (8, 9):
        for i in range(5):
            v = complex((i-2)*42, -225+abs(i-2)*46)
            start = complex(128, 248)
            draw.line([pt(start), pt(start+v)], '#80a334', 4)
            for j in range(16):
                t = .1+j*.054
                for sign in (-1, 1):
                    blade(start+v*t, v*(.14+.27j*sign)*(1-t**2), 8-4*t,
                          pigment((95, 155, 46) if index==8 else (46, 116, 46),
                                  .43+.84*t+rand(-.1, .1)))
    elif index in (10, 11):
        for i in range(75):
            a = rand(.25, 2.89)
            p = complex(128, 230)+complex(cos(a)*rand(0, 84), -sin(a)*rand(0, 167))
            v = complex(36*cos(a), -56*sin(a))
            blade(p, v, 14, pigment((121, 169, 36) if index==10 else (52, 121, 42),
                                    .42+(230-p.imag)*.0046+rand(-.07, .13)))
            if index == 11 and i%3==0:
                draw.ellipse([pt(p-6-6j), pt(p+6+6j)], '#ed5031')
    elif index == 12:
        draw.rectangle((0, 0, 255, 255), fill='#653222')
        for x in range(-9, 270, 9):
            stroke = [(x+8*sin(x*.11+y*.023), y) for y in range(0, 270, 8)]
            draw.line(stroke, pigment((123, 71, 41), rand(.56, 1.22)), 10)
            draw.line(stroke[0:rng.randint(9, 32)], '#502d1c', rng.randint(1, 4))
        for _ in range(270):
            x, y = rand(0, 255), rand(100, 255)
            if y+16*cos(x*.14)>165:
                draw.ellipse((x-5,y-7,x+5,y+7), pigment((94, 130, 32), rand(.55, 1)))
    elif index == 13:
        draw.rectangle((0, 0, 255, 255), fill='#693926')
        for k in range(113, 0, -8):
            ring = []
            for j in range(40):
                a = tau*j/40
                r = k*(.995+.04*cos(a*5)+.021*cos(a*9))
                ring.append((121+r*cos(a), 128+r*sin(a)))
            draw.polygon(ring, fill=pigment((236, 171, 90), .81+k*.002), outline='#95532b', width=2)
        for a in (.2, 2, 3.8):
            draw.line([(128+cos(a)*r, 128+sin(a)*r) for r in (rand(44, 91), 121)], '#693926', 3)
    return tile


tmp = TemporaryDirectory()
texture = Path(tmp.name)/'Meadow.png'
atlas = Image.new('RGBA', (1024, 1024))
for index in range(14):
    atlas.paste(paint(index), (index%4*256, index//4*256))
atlas.save(texture)
mat = bpy.data.materials.new('Alpine meadow')
mat.use_nodes = True
nodes = mat.node_tree.nodes
link = mat.node_tree.links.new
tex = nodes.new('ShaderNodeTexImage')
tex.image = bpy.data.images.load(str(texture))
alpha = nodes.new('ShaderNodeMath')
alpha.operation = 'GREATER_THAN'
alpha.inputs[1].default_value = .37
surface = nodes.get('Principled BSDF')
surface.inputs['Roughness'].default_value = .89
link(tex.outputs['Color'], surface.inputs['Base Color'])
link(tex.outputs['Alpha'], alpha.inputs[0])
link(alpha.outputs[0], surface.inputs['Alpha'])

cells = {}


def polygon(points, index, uv=((0, 0), (1, 0), (1, 1), (0, 1))):
    x, _, z = points[0]
    v, f, u = cells.setdefault((int(x//48), int(z//48)), ([], [], []))
    f.append(tuple(range(len(v), len(v)+len(points))))
    v.extend((x, -z, y) for x, y, z in points)
    u.extend(((index%4+.012+.976*a)/4, 1-(index//4+.988-.976*b)/4) for a,b in uv)


def spray(p, angle, width, height, index, lean=.2):
    if clear_mouth(p[0],p[2]): return
    x, y, z = p
    c, s = cos(angle), sin(angle)
    polygon([(x+a*width*c-s*lean*b*height, y+height*b, z+a*width*s+c*lean*b*height)
             for a, b in ((-.5, 0), (.5, 0), (.5, 1), (-.5, 1))], index)


def stump(p, r):
    if clear_mouth(p[0],p[2]):
        p=p.copy()
        p[0]+=9 if p[0]>96 else -9
    # Irregular sawn cap above fluted buttress roots.
    x, y, z = p
    h = rand(.84, 1.42)*r
    angles = np.arange(16)*tau/16
    rings = []
    for row, (slope, height) in enumerate([(1.24, -.35), (1.11, h*.49), (1, h), (.94, h+.06)]):
        ring = []
        for i, a in enumerate(angles):
            d = r*slope*rand(.97, 1.04)
            if row==0 and i%3==0:
                d *= 1.71
            ring.append((x+d*cos(a), y+height+.07*r*sin(a), z+d*sin(a)))
        if row:
            last = rings[-1]
            for i in range(16):
                uv = [(.25*(i%4+j), b) for j,b in ((0, (row-1)/3), (0, row/3), (1, row/3), (1, (row-1)/3))]
                polygon([last[i-1], ring[i-1], ring[i], last[i]], 12, uv)
        rings.append(ring)
    polygon(rings[-1][::-1], 13, [(.5+.48*cos(a), .5+.48*sin(a)) for a in angles[::-1]])
    for a in angles[::2]:
        spray((x+r*1.14*cos(a), y, z+r*1.14*sin(a)), a+1.57, r, r*.75, 9, -.68)


def ground(x, z):
    ds = (path[:,0]-x)**2+(path[:,2]-z)**2
    i = ds.argmin()
    d = ds[i]**.5
    coast = max(x-181, z-180, 0)
    return path[i,1]-.55+max(0,d-12)*(.14+.13*sin(x*.13)*cos(z*.1)) - coast*.94


for i in range(28, len(path)-28):
    if 663 <= i <= 1750 or 440 <= i <= 509:
        continue
    p = path[i]
    tangent = path[i+1]-path[i-1]
    tangent /= np.linalg.norm(tangent[[0,2]])
    for sign in (-1, 1):
        across = sign*np.array([-tangent[2], 0, tangent[0]])
        p = path[i]+across*(widths[i]-7)
        # Vary patches over longer distances so the two sides don't mirror each other.
        patch = sin(i*.27+sign*2)+cos(i*.18+sign)
        a = rand(0, tau)
        if patch > -.52:
            q = p+across*rand(8.11, 8.59)
            h = rand(.25, .65)
            spray(q, a, .99, h, pick([0, 1, 2]))
            spray(q, a+1.57, .81, h*.94, pick([0, 1, 3, 4, 5]))
        for j in range(2 if patch > 0 else 1):
            q = p+across*rand(10.43, 13.95)+tangent*rand(-.58,.58)
            q[1] = ground(q[0], q[2])-.18
            if q[1] < -2:
                continue
            h = rand(1.46, 2.33)
            bloom = [6, 6, 7, 5, 4, 4][(i//6+sign)%6]
            for k in range(3):
                spray(q, a+2.09*k, h*.95, h*rand(.74, 1.06),
                      bloom if k and patch > -.64 else pick([0, 2, 8, 9, 10, 11]), .33)
        if 160 < i < 653:
            q = p+across*rand(14, 23)
            q[1] = ground(q[0], q[2])-.24
            if q[1] < -2:
                continue
            if (i+sign*6)%19==0:
                stump(q, rand(.81, 1.26))
            elif patch > -.33:
                for k in range(3):
                    spray(q, a+2.09*k, 3.3, rand(1.8, 3.16), pick([8, 9, 10, 11]), .46)

for (x,z), (verts, faces, coords) in cells.items():
    mesh = bpy.data.meshes.new(f'Verge_{x}_{z}')
    mesh.from_pydata(verts, [], faces)
    mesh.materials.append(mat)
    mesh.uv_layers.new().data.foreach_set('uv', np.asarray(coords, dtype='f').ravel())
    assert not mesh.validate(), mesh.name
    bpy.context.collection.objects.link(bpy.data.objects.new(mesh.name, mesh))
bpy.ops.export_scene.gltf(filepath=str(root/'verge.glb'), export_format='GLB', export_yup=True)
