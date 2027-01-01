"""Generate Sunberry Bay's landmarks with Blender Python and NumPy."""
import bpy
import json
from pathlib import Path
from math import sin, cos, pi, atan2
import numpy as np

out = Path(__file__).resolve().parents[1] / "GodotRacers"
path = np.array(json.loads((out / 'road/path.json').read_text()))
widths=np.array(json.loads((out/'road/widths.json').read_text()))
bpy.ops.wm.read_factory_settings(use_empty=True)
colors = dict(red='ee4038', scarlet='bd3030', cream='fff1cc', white='fffdf0',
              wood='924632', beam='522d34', iron='263956', glass='2092bb',
              shine='7be7fa', sun='ffcc41', mint='13c2a9', plum='954b92',
              sand='dba578', rock='655965', stone='977e78', moss='72ad43', pine='386444', fern='538637', lime='a1bd40', slate='706e7d', chalk='c1ac92', granite='948985', rose='ff6592', ivory='e9d8b8', violet='907aea', azure='46acff')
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

def save(name, pivot=None):
    mesh = bpy.data.meshes.new(name)
    points = np.array(vertices) @ rot.T + origin
    if pivot is not None:
        # Keep the rotor in axle space. Its local +Z faces the viewer in Godot.
        points = np.array(vertices) - pivot
    mesh.from_pydata((points[:,[0,2,1]]*[1,-1,1]).tolist(),[],faces)
    for color in dict.fromkeys(slots):
        mesh.materials.append(materials[color])
    for f, m in zip(mesh.polygons,slots):
        f.material_index = mesh.materials.find(m)
        if name == "Pinecrest guardian" and m in ("chalk", "ivory"):
            f.use_smooth = True
    if name.endswith(' bloom'):
        uv=mesh.uv_layers.new()
        for f in mesh.polygons:
            for idx,pt in zip(f.loop_indices,[(0,0),(1,0),(1,1),(0,1)]):
                uv.data[idx].uv=pt
    if 'cloth' in slots or 'goldflag' in slots:
        uv=mesh.uv_layers.new()
        for f,m in zip(mesh.polygons,slots):
            if m in ('cloth','goldflag'):
                # Crop the hem on wider banners so the mark stays proportional.
                a,b,c,_=points[list(f.vertices)]
                half_v=.25*np.linalg.norm(c-b)/np.linalg.norm(b-a)
                for idx,pt in zip(f.loop_indices,[(0,.5-half_v),(1,.5-half_v),(1,.5+half_v),(0,.5+half_v)]):
                    uv.data[idx].uv=pt
    assert not mesh.validate(), name
    obj = bpy.data.objects.new(name,mesh)
    if pivot is not None:
        x,y,z = rot @ pivot + origin
        obj.location = (x,-z,y)
        obj.rotation_euler.z = atan2(rot[0,2],rot[0,0])
    bpy.context.collection.objects.link(obj)
    print(name,len(vertices),len(faces))

def lens_halo(x,y,z,r):
    shape([(x+dx*r,y+dy*r,z) for dx,dy in [(-1,-1),(1,-1),(1,1),(-1,1)]],
          [(0,1,2,3)],'sun')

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
drum(-4,7.8,16,'granite',12.6,24)
drum(3.65,.43,12.6,'moss',11.9,24)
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
drum(31.4,4,.86,'iron')
for j in range(8):
    a=j*pi/4
    for low,high,r1,r2 in [(28.36,30,2.88,4.35),(35.83,38.62,3.71,.56)]:
        beam((r1*cos(a),low,r1*sin(a)),(r2*cos(a),high,r2*sin(a)),.135,'iron')
for j in range(6):
    radius=5-j*.36
    drum(5+4*j,.12,radius+.052,'scarlet' if j%2 else 'cream')
    if j%2==0:
        box(0,5.98+4*j,radius,1.64,.15,.57,'cream')
        box(0,7+4*j,radius+.09,1,.085,.075,'iron')
        box(0,7+4*j,radius+.09,.08,1.6,.075,'iron')
drum(29.79,.15,4.33,'scarlet')
drum(38.45,.49,.79,'iron',.31)
drum(31.4,.19,2.78,'iron')
drum(35.31,.16,2.78,'iron')
for a in np.arange(10)*pi/5:
    box(2.65*sin(a),33.4,2.65*cos(a),.25,4,.25,'iron')
drum(35.4,.4,3.8,'iron')
drum(35.8,2.8,3.7,'red',.55)
drum(38.6,2,.24,'iron',n=8)
box(1.6,40,0,3,.95,.1,'sun')
box(0,6.52,5.02,1.82,3.04,.23,'wood')
box(0,8.05,5.08,2.35,.2,.77,'cream')
for i in range(3):
    box(0,4.24+i*.3,6.29-i*.48,2.3,.32,1.1,'stone')
# Lantern cage, balcony brackets, lintels and painted stone footings.
for j in range(24):
    a=j*pi/12
    b=a+pi/12
    for h in (30.82,31.25):
        beam((4.25*cos(a),h,4.25*sin(a)),(4.25*cos(b),h,4.25*sin(b)),.086,'iron')
    if j%2==0:
        beam((2.72*cos(a),35.45,2.72*sin(a)),(.54*cos(a),38.64,.54*sin(a)),.105,'scarlet')
    beam((5.68*cos(a),4.05,5.68*sin(a)),(5.43*cos(a),5.18,5.43*sin(a)),.14,'stone')
for j in (1,3,5):
    radius=5-j*.36
    for a in (-1.13,1.08):
        v=np.array([radius*sin(a),7+j*4,radius*cos(a)])
        beam(v-[0,.77,0],v+[0,.77,0],.67,'scarlet',sides=10)
        beam(v-[0,.61,0],v+[0,.61,0],.78,'iron',sides=10)
drum(35.81,.16,3.8,'sun')
drum(30.06,.14,4.66,'sun')
drum(38.85,.64,.48,'scarlet',.19)
save('Beacon Island')
frame((160,-3,215),-2.22)
lens_halo(0,33.36,2.85,4.35)
save('Beacon bloom')
frame((160,-3,215))
# Ribbed Fresnel lens, isolated so only the lens emits light.
for i in range(7):
    drum(31.99+.39*i,.36,1.3+.38*sin(i*pi/6),'sun',1.22+.36*sin(i*pi/6))
save('Beacon lens')

for k,(x,z,yaw) in enumerate([(84,-85,.84),(144,-81,-1.85)]):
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
    save('Windmill '+str(k))
    frame((x,14,z),yaw)
    # The sails need to clear the gallery railing throughout the revolution.
    for a in np.arange(4)*pi/2+.38+k*.5:
        def sail(r,w):
            return (r*sin(a)+w*cos(a),16+r*cos(a)-w*sin(a),7.3)
        beam(sail(0,0),sail(12,0),.44,'beam')
        beam(sail(3,1.5),sail(12,1.5),2.75,'white',.12)
        beam(sail(3,2.85),sail(12,2.85),.19,'wood')
        for r in range(3,13):
            beam(sail(r,0),sail(r,2.9),.16,'wood',.36)
    beam((0,16,2),(0,16,7.9),2,'wood',sides=12)
    beam((0,16,7.9),(0,16,8.3),1.6,'sun',sides=12)
    save('Windmill sails '+str(k), (0,16,7.3))

for i,(x,z,yaw,m) in enumerate([(25,232,.4,'mint'),(96,216,-.4,'red'),
                                 (224,170,1,'plum'),(233,95,-1.2,'sun'),
                                 (218,55,-1.7,'red'),(191,301,.96,'glass'),
                                 (257,238,1.32,'white'),(290,381,.48,'cream'),(-60,217,.3,'sun')]):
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
    box(x,13.93,0,4.5,.4,5.4,'sand')
    box(x,12.6,0,4.4,.65,5.5,'ivory')
    for z in (-2.55,2.55):
        box(x,5,z,2,13,.15,'iron')
box(0,8.35,0,36,.7,5,'iron')
box(0,8.82,0,36,.24,5.1,'sun')
# Glazed skywalk with alternating sky reflections, bronze floor and light coves.
box(0,10.5,0,30,3.2,4.7,'glass')
for sign in (-1,1):
    for j in range(-14,14,2):
        z=sign*2.365
        for a,b,y,h,c in [(.15,.83,9.04,11.98,'shine'),(.92,1.11,9.04,11.98,'azure')]:
            shape([(j+a,y,z),(j+b,y,z),(j+b+.78,h,z),(j+a+.78,h,z)],
                  [(0,1,2,3) if sign>0 else (3,2,1,0)],c)
        box(j+.94,9.31,z*1.013,1.96,.5,.035,'sand')
        box(j+.94,11.81,z*1.013,1.96,.28,.035,'iron')
    box(0,8.05,sign*2.4,29,.12,.19,'sand')
    box(0,12.41,sign*2.7,30,.14,.08,'sand')
box(0,12.2,0,36,.52,5.4,'white')
for z in (-2.45,2.45):
    for x in range(-14,14,2):
        box(x,10.5,z,.105,3,.15,'iron')
        box(x+.91,11.49,z,.64,.09,.08,'cream')
    for x in range(-14,14,4):
        beam((x,9,z*1.04),(x+2,12,z*1.04),.26,'cream')
        beam((x+2,12,z*1.04),(x+4,9,z*1.04),.26,'cream')
save('Bay Walk')
# Cedar arch footbridge. Supports are beyond both guardrails.
def local(i):
    dx,_,dz = path[i+1]-path[i-1]
    frame(path[i],atan2(dx,dz))

local(320)
support=11.7+widths[320]-7
def rise(x):
    return 8.6-.015*x*x
for s in (-1,1):
    for j in range(13):
        for k in range(3):
            box(s*support, j*.69-2, (k-1)*1.6, 3.28, .67, 1.58, rng.choice(['stone','rock','sand']))
    box(s*support,6.1,0,3.8,.56,5.15,'cream')
    for z in (-1.88,1.88):
        beam((s*support,5.9,z),(s*6.9,7.89,z),.51,'beam')
for j in range(-27,27):
    x = j*.6
    beam((x,rise(x),0),(x+.58,rise(x+.58),0),.29,'wood' if j%3 else 'sand',4)
for z in (-1.88,1.88):
    for j in range(-9,10):
        x=j*1.8
        h=rise(x)
        box(x,h+.55,z,.31,2.1,.31,'wood')
        box(x,h+1.51,z,.37,.09,.37,'sun')
        box(x,h+1.62,z,.34,.15,.34,'beam')
        if j<9:
            for dy,w,c in [(-.42,.58,'beam'),(-.25,.36,'wood'),(.43,.17,'wood'),(1.3,.24,'wood')]:
                beam((x,h+dy,z),(x+1.8,rise(x+1.8)+dy,z),w,c,.42)
save('Cedar crossing')

# Batch street furniture by neighbourhood, retaining frustum culling.
def transform(i):
    global rot, origin
    dx,_,dz = path[i+1]-path[i-1]
    yaw=atan2(dx,dz)
    origin=path[i]
    rot=np.array([[cos(yaw),0,sin(yaw)],[0,1,0],[-sin(yaw),0,cos(yaw)]])

def bench(s):
    x=s*support
    for z in (-1,1):
        for a in (-.22,.22):
            box(x+a,.36,z,.09,.55,.09,'iron')
        box(x,.62,z,.79,.11,.14,'iron')
        box(x+s*.36,1,z,.1,.98,.14,'iron')
    for j in range(4):
        box(x+.18*j-.25,.71,0,.169,.085,2.64,'wood')
        box(x+s*.26,1+j*.15,0,.11,.13,2.64,'sand')

def cafe(s):
    x=s*12
    beam((x,.1,0),(x,3.43,0),.072,'beam',sides=6)
    beam((x,1.1,0),(x,1.2,0),1.46,'cream',sides=12)
    for z in (-1.1,1.1):
        box(x,.64,z,.64,.14,.62,'wood')
        box(x,.35,z,.12,.55,.12,'iron')
        box(x,1,1.22*z,.64,.7,.09,'scarlet')
    for k in range(12):
        def rim(j,h):
            return (x+2.06*sin(j*pi/6),h,2.06*cos(j*pi/6))
        m='red' if k%2==0 else 'cream'
        shape([(x,3.37,0),rim(k,2.74),rim(k+1,2.74),rim(k+1,2.51),rim(k,2.51)],
              [(0,1,2),(1,4,3,2)],m)

def garden(s):
    x=s*11.24
    box(x,.47,0,1.56,.74,4.52,'stone')
    box(x,.87,0,1.7,.18,4.64,'cream')
    box(x,.98,0,1.46,.11,4.32,'beam')
    for k in range(11):
        z=.37*(k-5)
        for t in (-1,1):
            a=x+t*.36
            beam((a,1,z),(a,1.36,z),.74,'moss',sides=6,top=.46)
            b=a+rng.uniform(-.17,.17)
            beam((b,1.28,z),(b,rng.uniform(1.46,1.65),z),.38,rng.choice(['sun','cream','plum','red']),sides=5,top=.25)

# Mascot street flags with stitched edges and a checkerboard hem.
from PIL import Image,ImageDraw
from tempfile import TemporaryDirectory
cache=TemporaryDirectory()
from banner_mark import stamp
def flag_art(base,check):
    canvas=Image.new('RGB',(256,512),base)
    brush=ImageDraw.Draw(canvas)
    for j in range(0,8,2):
        for y in (0,480):
            brush.rectangle((32*j,y,32*j+31,y+31),fill=check)
    stamp(canvas,128,256,198)
    return canvas
canvas=flag_art('#244fc4','#72bafa')
file=Path(cache.name)/'bay_flags.png'
canvas.save(file)
cloth=bpy.data.materials.new('cloth')
cloth.use_nodes=True
cloth.use_backface_culling=False
tex=cloth.node_tree.nodes.new('ShaderNodeTexImage')
tex.image=bpy.data.images.load(str(file))
cloth.node_tree.links.new(tex.outputs['Color'],cloth.node_tree.nodes['Principled BSDF'].inputs['Base Color'])
# Thin fabric transmits the sky even on the shaded side of the street.
cloth_bsdf=cloth.node_tree.nodes['Principled BSDF']
cloth.node_tree.links.new(tex.outputs['Color'],cloth_bsdf.inputs['Emission Color'])
cloth_bsdf.inputs['Emission Strength'].default_value=.21
materials['cloth']=cloth

def banner(s,extra=0):
    x=s*(11.1+extra)
    beam((x,-2,0),(x,6.42,0),.16,'iron',sides=8)
    for y in (.22,.74,5.75,6.24):
        beam((x,y,0),(x,y+.14,0),.27,'sun',sides=8)
    box(x-s*.92,6,0,2.12,.09,.1,'iron')
    a,b=x-s*.18,x-s*1.82
    shape([(a,2.64,0),(b,2.64,0),(b,5.94,0),(a,5.94,0)],[(0,1,2,3)],'cloth')

for start in range(666,954,36):
    frame((0,0,0))
    for i in range(start,start+36):
        transform(i)
        k=len(vertices)
        for s in (-1,1):
            if i%2==0:
                def curb(j,d):
                    vec=path[j+1]-path[j-1]
                    offset=np.array([vec[2],0,-vec[0]])
                    if d<10: d+=widths[j]-7
                    return path[j]+offset*d*s/np.linalg.norm(offset)
                # Constant-radius pavements, with contrasting edging.
                for d,e,h,c in [(9.46,18,.1,'stone' if i%4 else 'sand'),(9.46,9.87,.13,'cream')]:
                    v=[curb(j,l)+[0,h,0] for j,l in [(i,d),(i,e),(i+2,e),(i+2,d)]]
                    shape([(p-origin) @ rot for p in v],[(0,3,2,1) if s>0 else (0,1,2,3)],c)
            if i%6==0 and not 748<=i<=787:
                first=len(vertices)
                [garden,bench,garden,cafe,garden,banner][((i-start)//6 + (3 if s>0 else 0))%6](s)
                for j in range(first,len(vertices)):
                    vertices[j]=np.array(vertices[j])+[s*(widths[i]-7),0,0]
        vertices[k:] = list(np.array(vertices[k:]) @ rot.T + origin) if len(vertices)>k else []
    origin=np.zeros(3)
    rot=np.eye(3)
    save('Avenue '+str(start))
for i in (288,311,344,363,407,541,585,616):
    local(i)
    for s in (-1,1):
        banner(s,widths[i]-7)
    save('Rally '+str(i))
source=Path(__file__).with_name('beacon.py')
exec(compile(source.read_text(),str(source),'exec'))
source=Path(__file__).with_name('mills.py')
exec(compile(source.read_text(),str(source),'exec'))
source=Path(__file__).with_name('bay_walk.py')
exec(compile(source.read_text(),str(source),'exec'))
bpy.ops.export_scene.gltf(filepath=str(out/'landmarks.glb'),export_format='GLB',export_yup=True)
