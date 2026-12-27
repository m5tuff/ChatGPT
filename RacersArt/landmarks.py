"""Generate Sunberry Bay's landmarks with Blender Python and NumPy."""
import bpy
import json
from pathlib import Path
from math import sin, cos, pi, atan2
import numpy as np

out = Path(__file__).resolve().parents[1] / "GodotRacers"
path = np.array(json.loads((out / 'road/path.json').read_text()))
bpy.ops.wm.read_factory_settings(use_empty=True)
colors = dict(red='ee4038', scarlet='bd3030', cream='fff1cc', white='fffdf0',
              wood='924632', beam='522d34', iron='263956', glass='2092bb',
              shine='7be7fa', sun='ffcc41', mint='13c2a9', plum='954b92',
              sand='dba578', rock='655965', stone='977e78', moss='72ad43')
materials = {}
for name, value in colors.items():
    mat = bpy.data.materials.new(name)
    rgb = np.array(list(bytes.fromhex(value)))/255
    mat.diffuse_color = (*(((rgb+.055)/1.055)**2.4),1)
    mat.roughness = .18 if name in ('glass','shine') else .8
    bsdf = mat.node_tree.nodes.get("Principled BSDF")
    bsdf.inputs["Base Color"].default_value = mat.diffuse_color
    bsdf.inputs["Roughness"].default_value = mat.roughness
    materials[name] = mat

def frame(point, yaw=0):
    global origin, rot, vertices, faces, slots
    origin = np.array(point)
    rot = np.array([[cos(yaw),0,sin(yaw)],[0,1,0],[-sin(yaw),0,cos(yaw)]])
    vertices, faces, slots = [], [], []

def save(name):
    mesh = bpy.data.meshes.new(name)
    points = np.array(vertices) @ rot.T + origin
    mesh.from_pydata((points[:,[0,2,1]]*[1,-1,1]).tolist(),[],faces)
    for color in dict.fromkeys(slots):
        mesh.materials.append(materials[color])
    for f, m in zip(mesh.polygons,slots):
        f.material_index = mesh.materials.find(m)
    assert not mesh.validate(), name
    obj = bpy.data.objects.new(name,mesh)
    bpy.context.collection.objects.link(obj)
    print(name,len(vertices),len(faces))

def shape(v,polys,color):
    n = len(vertices)
    vertices.extend(v)
    for f in polys:
        faces.append(tuple(i+n for i in f))
        slots.append(color)

def beam(a,b,w,color,d=None,sides=4,top=None):
    a,b = np.array(a),np.array(b)
    axis = b-a
    axis = axis/np.linalg.norm(axis)
    x = np.cross(axis,[0,0,1] if abs(axis[2])<.98 else [0,1,0])
    x /= np.linalg.norm(x)
    y = np.cross(axis,x)
    theta = (np.arange(sides)*2+1)*pi/sides
    ring = (np.outer(np.cos(theta),x)*w+np.outer(np.sin(theta),y)*(d or w))*.5
    if sides == 4:
        ring *= np.sqrt(2)
    polys = [tuple(reversed(range(sides))),tuple(range(sides,2*sides))]
    for i in range(sides):
        j = (i+1)%sides
        polys.append((i,j,j+sides,i+sides))
    shape(np.vstack([a+ring,b+ring*(top/w if top else 1)]),polys,color)

def box(x,y,z,w,h,d,m):
    beam((x,y-h/2,z),(x,y+h/2,z),w,m,d)

def drum(y,h,r,m,r2=None,n=20):
    beam((0,y,0),(0,y+h,0),2*r,m,sides=n,top=2*(r2 or r))

def railing(y,r,count):
    for i in range(count):
        a,b = 2*pi*i/count,2*pi*(i+1)/count
        x,z = r*sin(a),r*cos(a)
        beam((x,y,z),(x,y+1.15,z),.11,'iron')
        beam((x,y+1.15,z),(r*sin(b),y+1.15,r*cos(b)),.14,'iron')

frame((160,-3,215),-2.65)
rng = np.random.default_rng(433)
drum(-4,7,17,'stone',12)
drum(3,1,12,'moss',11)
for i in range(28):
    a = i*2*pi/28
    r = rng.uniform(11,17)
    x,z = sin(a)*r,cos(a)*r
    beam((x,-3,z),(x+.7,rng.uniform(1,5),z+.9),rng.uniform(4,7),
         rng.choice(['rock','stone','sand']),sides=6,top=2.7)
drum(4,1,5.7,'iron')
for i in range(6):
    r = 5-i*.36
    drum(5+i*4,4,r,'red' if i%2 else 'white',r-.36)
    if i%2==0:
        box(0,7+i*4,r-.2,1.35,2,.34,'iron')
        box(0,7+i*4,r,1,1.6,.15,'shine')
drum(29,1,3,'cream',4.4)
drum(30,.4,4.6,'iron')
railing(30.4,4.3,16)
drum(30.4,1,2.95,'red')
drum(31.4,4,2.65,'sun')
for a in np.arange(10)*pi/5:
    box(2.65*sin(a),33.4,2.65*cos(a),.25,4,.25,'iron')
drum(35.4,.4,3.8,'iron')
drum(35.8,2.8,3.7,'red',.55)
drum(38.6,2,.24,'iron',n=8)
box(1.6,40,0,3,.95,.1,'sun')
save('Beacon Island')

for k,(x,z,yaw) in enumerate([(60,-120,1.4),(135,-95,-1.85)]):
    frame((x,14,z),yaw)
    drum(-8,9,7,'stone',6)
    drum(1,5,6,'cream',5)
    drum(6,.5,7,'wood')
    railing(6.5,6.8,16)
    drum(6.5,11,5,'cream',3.3)
    drum(17.5,1,4.4,'beam')
    drum(18.5,4.6,4.7,'red' if k==0 else 'mint',1)
    drum(23.1,.7,1.1,'sun')
    for i in range(10):
        a = i*pi/5
        beam((5.6*sin(a),2,5.6*cos(a)),(6.7*sin(a),6,6.7*cos(a)),.3,'wood')
        beam((4.8*sin(a),7,4.8*cos(a)),(3.35*sin(a),17.6,3.35*cos(a)),.22,'wood')
        a += pi/10
        beam((4.5*sin(a),8,4.5*cos(a)),(4.2*sin(a),10,4.2*cos(a)),1.1,'glass')
    for a in np.arange(4)*pi/2+.38+k*.5:
        def sail(r,w):
            return (r*sin(a)+w*cos(a),16+r*cos(a)-w*sin(a),5.6)
        beam(sail(0,0),sail(12,0),.44,'beam')
        beam(sail(3,1.5),sail(12,1.5),2.75,'white',.12)
        beam(sail(3,2.85),sail(12,2.85),.19,'wood')
        for r in range(3,13):
            beam(sail(r,0),sail(r,2.9),.16,'wood',.36)
    beam((0,16,2),(0,16,6.2),2,'wood',sides=12)
    beam((0,16,6.2),(0,16,6.6),1.6,'sun',sides=12)
    save('Windmill '+str(k))

for i,(x,z,yaw,m) in enumerate([(25,232,.4,'mint'),(96,216,-.4,'red'),
                                 (224,170,1,'plum'),(233,95,-1.2,'sun'),
                                 (218,55,-1.7,'red'),(-60,217,.3,'sun')]):
    frame((x,-3,z),yaw)
    beam((-6,0,0),(6,0,0),1.8,m,4,top=.75)
    box(-.6,.94,0,11,.33,3.55,'white')
    box(0,8,0,.24,16,.24,'iron')
    for side in (-1,1):
        a,b,c = (.3*side,2,0),(6*side,2,0),(.3*side,15 if side>0 else 12,0)
        v = np.array([a,b,c])
        for lo,hi,paint in [(0,.25,m),(.25,.36,'white'),(.36,.44,m),(.44,1,'cream')]:
            section = [v[j]*(1-lo)+v[2]*lo for j in [0,1]]
            if hi<1:
                section.extend(v[j]*(1-hi)+v[2]*hi for j in [1,0])
            else:
                section.append(v[2])
            ids = list(range(len(section)))
            shape(section,[ids],paint)
            shape(section,[ids[::-1]],paint)
    box(-1.35,15.75,0,2.7,.88,.12,m)
    save('Regatta '+str(i))

dx,_,dz = path[792]-path[788]
frame(path[790],atan2(dx,dz))
for x in [-16,16]:
    box(x,2,0,4,24,5,'cream')
    box(x,6,0,4.5,1,5.4,'mint')
    box(x,12.6,0,5,.65,6,'iron')
    for z in (-2.55,2.55):
        box(x,5,z,2,13,.15,'glass')
box(0,8.35,0,36,.7,5,'iron')
box(0,8.82,0,36,.24,5.1,'sun')
box(0,10.5,0,30,3.2,4.7,'glass')
box(0,12.2,0,36,.52,5.4,'white')
for z in (-2.45,2.45):
    for x in range(-14,14,2):
        box(x,10.5,z,.15,3,.15,'white')
        beam((x+.15,9.1,z),(x+1.72,11.9,z),.21,'shine')
    for x in range(-14,14,4):
        beam((x,9,z*1.04),(x+2,12,z*1.04),.26,'cream')
        beam((x+2,12,z*1.04),(x+4,9,z*1.04),.26,'cream')
save('Bay Walk')
bpy.ops.export_scene.gltf(filepath=str(out/'landmarks.glb'),export_format='GLB',export_yup=True)
