"""Build the circuit using Blender Python, NumPy and Pillow. Coordinates in Godot meters."""
from pathlib import Path
import json
import numpy as np

OUT = Path(__file__).resolve().parents[1] / 'GodotRacers' / 'road'
OUT.mkdir(exist_ok=True)
K = np.array([(0,0,170),(70,0,170),(121,1,162),(170,6,116),(162,11,42),
              (104,15,-32),(111,17,-79),(153,20,-131),(142,22,-185),(89,21,-208),(26,16,-166),(-12,10,-152),
              (-94,4,-168),(-166,1,-116),(-154,0,-36),(-72,6,26),
              (-126,7,124),(-88,1,168),(-45,0,170)],float)
def resample(knots, count):
    """Catmull-Rom with one control handle at each end, spaced by arc length."""
    u = np.linspace(0,1,400,endpoint=False)[:,None]
    pieces = []
    for a,b,c,d in zip(knots,knots[1:],knots[2:],knots[3:]):
        pieces.append(b+.5*u*((c-a)+u*((2*a-5*b+4*c-d)+u*(3*b-3*c+d-a))))
    samples = np.vstack([*pieces,knots[-2]])
    dist = np.r_[0,np.cumsum(np.linalg.norm(np.diff(samples,axis=0),axis=1))]
    targets = np.linspace(0,dist[-1],count,endpoint=False)
    return np.column_stack([np.interp(targets,dist,col) for col in samples.T])

# Replace the old return bend with the western district and beachfront.
# Preserve original sample indices through the existing city. Reflect control
# handles along the old road tangents so the new bend meets both ends smoothly.
P = resample(np.vstack([K[-1],K,K[:2]]),1200)
first,last = 960,1150
x = -403.32
stops = np.array([P[first],(-95,8,79),(-160,7,97),(-232,4,91),(-296,1,48),
                  (-355,1,46),(x,1,61),(x-31,1,91),(x-34,1,131),(x-6,0,163),
                  (x+45,0,174),(-295,0,152),(-198,1,175),(-112,0,174),P[last]])
def handle(i,adj,sign):
    v = P[i+1]-P[i-1]
    return adj+v/np.linalg.norm(v)*np.linalg.norm(adj-P[i])*2*sign

knots = np.vstack([handle(first,stops[1],-1),stops,handle(last,stops[-2],1)])
P = np.vstack([P[:first],resample(knots,last-first+600),P[last:]])
N = len(P)
(OUT/'path.json').write_text(json.dumps(P.round(5).tolist()))
print("Circuit length:",np.linalg.norm(np.roll(P,-1,0)-P,axis=1).sum())

# Vary the width through open bends with gentle, tangent-continuous tapers.
# Retain clearance for the gantry, Cedar Crossing, rock walls and city curbs.
anchors = [(0,7),(28,7),(82,9.3),(118,8.2),(167,10),(205,8.6),
           (258,10),(317,7),(323,7),(360,9.4),(401,7),(560,7),
           (614,10),(668,7),(690,11),(925,11),(956,7),(N,7)]
widths = np.empty(N)
for (i,a),(j,b) in zip(anchors, anchors[1:]):
    t = np.arange(j-i)/(j-i)
    widths[i:j] = a+(b-a)*t*t*(3-2*t)
(OUT/'widths.json').write_text(json.dumps(widths.round(5).tolist()))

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
noise = grain*19 - wear*15 + rng.normal(0,2,(1,1024))
rgb = np.clip(noise[:,:,None]+[77,76,85],0,255).astype('uint8')
normal = np.stack([np.roll(grain,1,i)-grain for i in (0,1)]+[grain*0+8],axis=2)
normal = (127.5+127.5*normal/np.linalg.norm(normal,axis=2,keepdims=True)).astype('uint8')
paint('Tarmac','ffffff',.87,Image.fromarray(rgb),Image.fromarray(normal))
from banner_mark import stamp
banner = Image.new("RGB",(1390,320),"#1045ca")
draw = ImageDraw.Draw(banner)
font = ImageFont.truetype('/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf',94)
for y,c in [(171,'#031d70'),(158,'#fffdf0')]:
    draw.text((695,y),'GODOT KART GP',font=font,fill=c,anchor='mm')
assert font.getlength('GODOT KART GP') < 920
for x in (123,1267):
    stamp(banner,x,160,197)
# Broken gravel edge fades into meadow beyond the asphalt.
y,x=np.mgrid[:1024,:256]
chip=rng.normal(0,1,x.shape)
edge=x/256+.024*chip+.038*np.sin(y*np.pi/128)+.014*np.cos(y*np.pi/32)
mix=np.clip((edge-.04)*7,0,1)[:,:,None]
turf=np.clip((edge-.18)*6,0,1)[:,:,None]
rgb=(1-mix)*[78,76,84]+mix*((1-turf)*[158,133,98]+turf*[93,145,48])
rgb*=1+.133*chip[:,:,None]+.045*np.sin(x*.37+y*.17)[:,:,None]
paint('Shoulder','ffffff',.94,Image.fromarray(rgb.clip(0,255).astype('uint8')))
grain=rng.normal(0,6,(256,256))+rng.normal(0,10,(256,1))+7*np.sin(y[:256]*.35+np.cos(x[:256]*.047))
paint('Cedar','ffffff',.78,Image.fromarray((grain[:,:,None]+[143,85,46]).clip(0,255).astype('uint8')))
paint('Endgrain','b78756')
paint('Bolt','475260',.32)
paint('Title','ffffff',image=banner)
for name,hexcode in dict(cream='fffdf1',red='f32248',ink='162645',blue='1045ca',
                         wall='627088',gold='ffaf05',verge='8db643',violet='8040cf',rail='8696ad',paving='bcb2ac',steel='bcd3ec').items():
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
    # All outer features move with the edge. Lane centres and centre dashes
    # keep their lateral coordinates, while kerbs and rails keep their width.
    if abs(d) >= 6:
        d += np.sign(d)*(widths[i%N]-7)
    return P[i%N] + R[i%N]*d + h*up

def strip(mat,i,l,r,h=0,k=None):
    k = h if k is None else k
    face(mat,[at(i,l,h),at(i,r,k),at(i+1,r,k),at(i+1,l,h)],
         [(0,i/12),(1,i/12),(1,(i+1)/12),(0,(i+1)/12)])

for i in range(N):
    strip('Tarmac',i,-7,7)
    if i%10 in (4,5,6):
        if 698<=i<899:
            for d in (-5.5,5.5): strip('cream',i,d-.08,d+.08,.012)
        else:
            strip('cream',i,-.08,.08,.012)
    for side in (-1,1):
        def lane(mat,a,b,h=0,k=None):
            if side==1:
                strip(mat,i,a,b,h,k)
            else:
                strip(mat,i,-b,-a,h if k is None else k,h)
        forest = 231 <= i < 652
        city = 669 <= i < 1750
        if side==1 and 1382<=i<1664:
            if i%6 < 3: lane("cream",6.32,6.51,.013)
            continue
        if side==1 and 1236<=i<1248:
            lane('Tarmac',7,9.34,0,.04)
            lane('gold' if i%2 else 'ink',8.9,8.9,0,.74)
            lane('cream',8.9,9.34,.74)
            lane('ink',9.34,9.34,.74,0)
            continue
        if forest:
            for a,b,h,k in [(7.0,8.6,0,0),(8.6,10.7,0,-.8)]:
                corners=[(i,a,h),(i,b,k),(i+1,b,k),(i+1,a,h)][::side]
                face('Shoulder',[at(j,d*side,y) for j,d,y in corners],
                     [(.026+.948*(d-7)/3.7,j/12) for j,d,y in corners])
            if not 443 <= i < 505:
                continue
        else:
            lane('cream',6.32,6.51,.013)
            lane('red' if i%4<2 else 'cream',6.67,7.53,.016,.105)
            lane('paving' if city else 'verge',7.53,9.25,.105,0)
            lane('wall',9.25,10,0,-.8)
            lane('wall',10,10,-.8,-25)
        if city or i < 28 or i > N-28:
            lane(('violet' if city else 'red') if i%8<4 else 'cream',9,9,0,.86)
            lane('cream',9,9.44,.86,.86)
            lane('ink',9.44,9.44,.86,-.25)
        else:
            # Folded metal crash rail with a recessed centre and reflective studs.
            lane('ink',9.14,8.96,.43,.53)
            lane('rail',8.96,9.09,.53,.68)
            lane('wall',9.09,8.96,.68,.83)
            lane('steel',8.96,9.14,.83,.93)
            if i%4==0:
                box('wall',at(i,9.25*side,.44),F[i],.18,1.08,.22)
                box('gold',at(i,8.94*side,.76),F[i],.22,.13,.06)
    bend = np.dot(F[(i+7)%N]-F[i-7],R[i])
    if abs(bend)>.235 and i%14==0 and not 437<i<510 and not (1382<=i<1542 and bend<0):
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

# Split rails along selected bends, following the local slope at each post.
for side,starts in [(-1,[248,299,381,420,548,617]),(1,[270,337,403,531,580,632])]:
    for start in starts:
        for j in range(5+start%3):
            i=start+3*j
            center=at(i,9.23*side,0)
            box('Cedar',center-.08*up,F[i],.29,2.25,.3)
            box('Endgrain',center+1.06*up,F[i],.30,.06,.31)
            for h in (.28,.82):
                end=at(i,9.05*side,h)
                box('Bolt',end-R[i]*side*.09,F[i],.075,.075,.05)
                if j:
                    prev=at(i-3,9.05*side,h)
                    box('Cedar',(prev+end)/2,(end-prev)/np.linalg.norm(end-prev),np.linalg.norm(end-prev)+.05,.2,.16)

# Each pad follows the actual gradient and curvature.
for pad in json.loads((OUT/'pads.json').read_text()):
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
face('Title',[at(0,r,h)+F[0]*.78 for r,h in [(6.3,6.05),(-6.3,6.05),(-6.3,8.95),(6.3,8.95)]])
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
