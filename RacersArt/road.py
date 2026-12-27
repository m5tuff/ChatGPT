"""Build the circuit using Blender Python, NumPy and Pillow. Coordinates in Godot meters."""
from pathlib import Path
import json
import numpy as np

OUT = Path(__file__).resolve().parents[1] / 'GodotRacers' / 'road'
OUT.mkdir(exist_ok=True)
K = np.array([(0,0,170),(70,0,170),(121,1,162),(170,6,116),(162,11,42),
              (98,15,-42),(116,18,-126),(68,17,-176),(-12,10,-152),
              (-94,4,-168),(-166,1,-116),(-154,0,-36),(-72,6,26),
              (-126,7,124),(-88,1,168),(-45,0,170)],float)
u = np.linspace(0,1,400,endpoint=False)[:,None]
curve = []
for i in range(len(K)):
    a,b,c,d = K[(np.arange(i-1,i+3))%len(K)]
    curve.extend(b+.5*u*((c-a)+u*((2*a-5*b+4*c-d)+u*(3*b-3*c+d-a))))
curve = np.array(curve+[K[0]])
s = np.r_[0,np.cumsum(np.linalg.norm(np.diff(curve,axis=0),axis=1))]
N = 1200
P = np.array([np.interp(np.linspace(0,s[-1],N,endpoint=False),s,col) for col in curve.T]).T
(OUT/'path.json').write_text(json.dumps(P.round(5).tolist()))
print(s[-1])

import bpy
import tempfile
from PIL import Image, ImageDraw, ImageFont

bpy.ops.wm.read_factory_settings(use_empty=True)
temp = tempfile.TemporaryDirectory()
materials = {}
def paint(name, rgb, rough=.55, image=None, normal=None, glow=0):
    m = bpy.data.materials.new(name)
    m.use_nodes = True
    m.use_backface_culling = False
    nodes = m.node_tree.nodes
    surface = nodes.get("Principled BSDF")
    color = [pow(v/255,2.2) for v in bytes.fromhex(rgb)] + [1]
    surface.inputs['Base Color'].default_value = color
    surface.inputs['Roughness'].default_value = rough
    if glow:
        surface.inputs['Emission Color'].default_value = color
        surface.inputs['Emission Strength'].default_value = glow
    for tex, slot in [(image,'Base Color'),(normal,'Normal')]:
        if tex is None:
            continue
        path = str(Path(temp.name)/(name+slot+'.png'))
        tex.save(path)
        node = nodes.new('ShaderNodeTexImage')
        node.image = bpy.data.images.load(path)
        output = node.outputs['Color']
        if slot=='Normal':
            node.image.colorspace_settings.name = 'Non-Color'
            bump = nodes.new('ShaderNodeNormalMap')
            m.node_tree.links.new(output,bump.inputs['Color'])
            output = bump.outputs['Normal']
        m.node_tree.links.new(output,surface.inputs[slot])
    materials[name] = m

# Seamless aggregate, warm aggregate flecks, rubber abrasion in the racing lanes.
rng = np.random.default_rng(116)
grain = rng.normal(0,1,(1024,1024))
x = np.arange(1024)
wear = sum(np.exp(-((x-i)/31)**2) for i in [180,290,730,840])
noise = grain*13 - wear*11 + rng.normal(0,2,(1,1024))
rgb = np.clip(noise[:,:,None]+[84,88,103],0,255).astype('uint8')
normal = np.stack([np.roll(grain,1,i)-grain for i in (0,1)]+[grain*0+8],axis=2)
normal = (127.5+127.5*normal/np.linalg.norm(normal,axis=2,keepdims=True)).astype('uint8')
paint('Tarmac','ffffff',.87,Image.fromarray(rgb),Image.fromarray(normal))
banner = Image.new("RGB",(2048,320),"#1045ca")
draw = ImageDraw.Draw(banner)
font = ImageFont.truetype('/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf',198)
for y,c in [(171,'#031d70'),(158,'#fffdf0')]:
    draw.text((1024,y),'GODOT KART GP',font=font,fill=c,anchor='mm')
paint('Title','ffffff',image=banner)
for name,hexcode in dict(cream='fffdf1',red='f32248',ink='162645',blue='1045ca',
                         wall='627088',gold='ffaf05',verge='28c2aa',steel='bcd3ec').items():
    paint(name,hexcode)
paint('mint','34fff8',glow=.8)
paint('light','ffed64',glow=.7)

# Vertex buffers in Godot coordinates. Local +u points down the course, +v right.
up = np.array([0,1,0])
F = np.roll(P,-1,0)-np.roll(P,1,0)
F[:,1] = 0
F /= np.linalg.norm(F,axis=1,keepdims=True)
R = np.cross(F,up)
buffers = {}
def face(mat,points,uv=((0,0),(1,0),(1,1),(0,1))):
    vertices,faces,coords,lookup = buffers.setdefault(mat,([],[],[],{}))
    inds = []
    for x,y,z in points:
        key = (x,-z,y)
        if key not in lookup:
            lookup[key] = len(vertices)
            vertices.append(key)
        inds.append(lookup[key])
    faces.append(inds)
    coords.extend(uv)

def box(mat,p,axis,w,h,d):
    f = axis*w/2
    r = np.cross(axis,up)*d/2
    a,b,c,e = [p+x-h/2*up for x in (-f-r,-f+r,f+r,f-r)]
    t = h*up
    face(mat,[e,c,b,a])
    face(mat,[a+t,b+t,c+t,e+t])
    for i,j in [(a,b),(b,c),(c,e),(e,a)]:
        face(mat,[i,j,j+t,i+t])

def at(i,d,h):
    return P[i%N] + R[i%N]*d + h*up

def strip(mat,i,l,r,h=0,k=None):
    k = h if k is None else k
    face(mat,[at(i,l,h),at(i,r,k),at(i+1,r,k),at(i+1,l,h)],
         [(0,i/12),(1,i/12),(1,(i+1)/12),(0,(i+1)/12)])

for i in range(N):
    strip('Tarmac',i,-7,7)
    if i%10 in (4,5,6):
        strip('cream',i,-.08,.08,.012)
    for side in (-1,1):
        def lane(mat,a,b,h=0,k=None):
            if side==1:
                strip(mat,i,a,b,h,k)
            else:
                strip(mat,i,-b,-a,h if k is None else k,h)
        lane('cream',6.32,6.51,.013)
        lane('red' if i%4<2 else 'cream',6.67,7.68,.016,.105)
        lane('verge',7.68,9.25,.105,0)
        lane('wall',9.25,10,0,-.8)
        lane('wall',10,10,-.8,-25)
        lane('red' if i%8<4 else 'cream',9,9,0,.92)
        lane('steel',9,9.44,.92,.92)
        lane('ink',9.44,9.44,.92,-.25)
        if i%5==0:
            box('ink',at(i,9.22*side,.6),F[i],.19,1.26,.5)
            box('light',at(i,9.22*side,1.23),F[i],.2,.15,.54)
    bend = np.dot(F[(i+7)%N]-F[i-7],R[i])
    if abs(bend)>.27 and i%14==0:
        side = -np.sign(bend)
        axis = F[i]*.80 + R[i]*side*.6
        right = np.cross(axis,up)*(-side)
        p = at(i,9.30*side,2.24)
        box('steel',p-up*.82,F[i],.2,1.65,.2)
        box('ink',p,axis,.14,1.74,2.82)
        for t in [-.98,.16]:
            q = p+right*t-axis*.085
            for sign in (-1,1):
                a,b = q+sign*.71*up,q+.56*right
                face('light',[a,b,b+.54*right,a+.54*right])

# Each pad follows the actual gradient and curvature.
for pad in (156,516,912):
    for i in range(pad-3,pad+3):
        strip('mint',i,-6.8,6.8,.034)
        strip('blue',i,-6.53,6.53,.042)
    for j in [-2,0,2]:
        for lane in [-4.3,0,4.3]:
            for side in [-1,1]:
                i = pad+j-1
                a = at(i,lane+1.94*side,.064)
                b = at(i+1,lane,.064)
                face('light' if j>0 else 'mint',[a,b,b+.8*F[i],a+.8*F[i]])

for i in range(20):
    for j in range(2):
        box('cream' if (i+j)%2 else 'ink',np.array([.7*j,.02,170+.7*i-6.65]),F[0],.70,.022,.70)
for side in [-1,1]:
    p = at(0,8.35*side,0)
    for mat,y,w,h,d in [('ink',3.7,1.4,7.4,1.1),('blue',1.45,1.8,2.9,1.45),
                        ('gold',2.92,1.87,.21,1.58),('steel',6.62,1.68,1.12,1.34)]:
        box(mat,p+up*y,F[0],w,h,d)
    for y in [3.6,4.4,5.2]:
        box('mint',p+up*y,F[0],1.46,.32,1.19)
    for a in range(5):
        for b in range(4):
            box('ink' if (a+b)%2 else 'cream',at(0,side*(6.55+.58*b),6.36+a*.58),F[0],1.56,.58,.58)
box('ink',at(0,0,7.5),F[0],1.45,3.35,18)
box('gold',at(0,0,9.19),F[0],1.64,.18,18.33)
box('mint',at(0,0,5.85),F[0],1.54,.12,18.33)
face('Title',[at(0,r,h)-F[0]*.78 for r,h in [(-6.3,6.05),(6.3,6.05),(6.3,8.95),(-6.3,8.95)]])
for x in [-2,-1,0,1,2]:
    box('ink',at(0,x,5.51),F[0],.8,.75,.9)
    box('light',at(0,x,5.5)-F[0]*.42,F[0],.12,.44,.53)

for mat,(vertices,faces,uv,_) in buffers.items():
    mesh = bpy.data.meshes.new(mat)
    mesh.from_pydata(vertices,[],faces)
    layer = mesh.uv_layers.new()
    layer.data.foreach_set('uv',np.array(uv,dtype=np.float32).ravel())
    mesh.materials.append(materials[mat])
    mesh.update()
    obj = bpy.data.objects.new(mat,mesh)
    bpy.context.collection.objects.link(obj)
bpy.ops.export_scene.gltf(filepath=str(OUT/'circuit.glb'),export_format='GLB',export_yup=True)
