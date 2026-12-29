"""Blender 5.3 • Cut-stone pass and alpine massif, in path-relative coordinates."""
from pathlib import Path
from mill_channel import channel_x
import tempfile, json
from math import sin,cos,pi
import bpy
import numpy as np
from PIL import Image,ImageDraw

root=Path(__file__).resolve().parents[1]/'GodotRacers'
P=np.array(json.loads((root/'road/path.json').read_text()))
widths=np.array(json.loads((root/'road/widths.json').read_text()))
bpy.ops.wm.read_factory_settings(use_empty=True)
rng=np.random.default_rng(128)
tmp=tempfile.TemporaryDirectory()
materials={}
buffers={}
def material(name,color,stone=False,glow=0):
    m=bpy.data.materials.new(name)
    m.use_nodes=True
    shader=m.node_tree.nodes.get('Principled BSDF')
    rgba=[(v/255.)**2.2 for v in color]+[1.]
    shader.inputs['Base Color'].default_value=rgba
    shader.inputs['Roughness'].default_value=.82
    if glow:
        shader.inputs['Emission Color'].default_value=rgba
        shader.inputs['Emission Strength'].default_value=glow
    if stone:
        # Multiscale grain with continuous edges and weathered joint bevels.
        noise=np.zeros((512,512))
        for size,strength in [(8,19),(32,12),(128,8),(512,9)]:
            grid=rng.normal(128,strength,(size,size)).astype('uint8')
            noise+=np.asarray(Image.fromarray(np.tile(grid,(3,3))).resize((1536,1536),Image.Resampling.BICUBIC),float)[512:1024,512:1024]-128
        if name in ('Granite','Shale'):
            y,x=np.indices(noise.shape)
            # Tilted mineral seams and fine, branching cracks.
            warp=np.sin(x*np.pi/128)*6+np.sin(x*np.pi/32)*1.3+noise*.055
            vein=(y+x*.25+warp)%64
            noise+=np.sin(vein*np.pi/32)*12+np.sin(vein*np.pi/8)*4
            noise-=np.exp(-vein*.32)*55
            noise+=np.exp(-(64-vein)*.52)*24
            noise-=np.exp(-np.abs((x+y*.5+noise*.21)%128-64)*.58)*37
        if stone=='joint':
            y,x=np.indices(noise.shape)
            dx=(x+(y//128%2)*128)%256
            dy=y%128
            noise[np.minimum(dx,dy)<4]-=50
            noise[np.minimum(255-dx,127-dy)<4]+=22
        image=Image.fromarray(np.clip(color*(1+noise[:,:,None]/190),0,255).astype('uint8'))
        file=Path(tmp.name)/(name+'.png')
        image.save(file)
        node=m.node_tree.nodes.new('ShaderNodeTexImage')
        node.image=bpy.data.images.load(str(file))
        m.node_tree.links.new(node.outputs['Color'],shader.inputs['Base Color'])
    materials[name]=m
material('Granite',[119,119,135],True)
material('Shale',[79,83,104],True)
material('Meadow',[108,148,55],True)
material('Ice',[232,241,255])
material('Voussoir',[193,183,165],True)
material('Basalt',[76,75,84],'joint')
material('Iron',[35,37,48])
material('Amber',[255,150,25],glow=1.6)
material('Ivory',[255,194,88],glow=2.2)

def face(mat,pts,uv=None):
    verts,faces,coords=buffers.setdefault(mat,([],[],[]))
    faces.append(tuple(range(len(verts),len(verts)+len(pts))))
    for x,y,z in pts: verts.append((x,-z,y))
    if mat in ('Granite','Meadow'):
        uv=[((x*.92+z*.74)/13,(y+.23*x-.14*z)/13) for x,y,z in pts]
    if uv is None and mat in ('Spruce','Ivy'):
        uv=[(0,0),(1,0),(1,1),(0,1)]
    if uv is None:
        a,b,c=pts[:3]
        uv=[(0,0),(np.linalg.norm(b-a)/8,0),(np.linalg.norm(b-a)/8,np.linalg.norm(c-b)/8),(0,np.linalg.norm(c-b)/8)]
    coords.extend(uv[:len(pts)])
up=np.array([0,1,0])
F=np.roll(P,-1,0)-np.roll(P,1,0)
F[:,1]=0
F/=np.linalg.norm(F,axis=1)[:,None]
R=np.cross(F,up)
def at(i,x,y,d=0):
    x += np.sign(x)*(widths[i]-7)
    return P[i]+R[i]*x+up*y+F[i]*d

first,last=443,505
def arch(i,t,r=0,d=0):
    if t<0 or t>20:
        return at(i,np.sign(10-t)*(10.45+r),3-5*max(-t,t-20),d)
    return at(i,(10.45+r)*cos(t*pi/20),3+(7.65+r)*sin(t*pi/20),d)
def vault(i,j,r=0,d=0,e=0,mat='Basalt'):
    for t in range(-1,21):
        u,v=(i+d)/6,(j+e)/6
        a,b=t/4,(t+1)/4
        face(mat,[arch(i,t,r,d),arch(i,t+1,r,d),arch(j,t+1,r,e),arch(j,t,r,e)],[(a,u),(b,u),(b,v),(a,v)])

for i in range(first,last): vault(i,i+1)
for i in range(first+4,last,7):
    vault(i,i,-.15,-.25,.25,'Iron')
    for s in [-1,1]:
        t=10+3*s
        for mat,w,l,r in [('Iron',.47,1.3,-.25),('Ivory',.31,1.12,-.32)]:
            face(mat,[arch(i,t-w,r,-l),arch(i,t+w,r,-l),arch(i,t+w,r,l),arch(i,t-w,r,l)])
        if s==1:
            for k in [-1.4,0,1.4]:
                def point(u,v):return at(i,9.55-.42*(u+k),3.4+v,u+k)
                for a in [-1,1]:
                    face('Amber',[point(-.61,1.04*a),point(.09,0),point(.74,0),point(.04,1.04*a)])

# Chamfered arch stones with inset mortar and proud keystone on both portals.
for i,sign in [(first,-1),(last,1)]:
    vault(i,i,0,0,sign*1.1,'Shale')
    for t in range(-1,21):
        face('Iron',[arch(i,t,0,sign),arch(i,t+1,0,sign),arch(i,t+1,1.75,sign),arch(i,t,1.75,sign)])
        prev=None
        for depth,inner,outer,gap in [(-.1,-.07,1.65,.008),(1.4,-.07,1.65,.008),(1.49,.02,1.56,.04)]:
            ring=[arch(i,q,r,sign*depth) for q,r in [(t+gap,inner),(t+1-gap,inner),(t+1-gap,outer),(t+gap,outer)]]
            if prev:
                for k in range(4): face('Voussoir',[prev[k-1],prev[k],ring[k],ring[k-1]])
            prev=ring
        face('Voussoir',ring)

# Two alpha-scissored sprites: tiered spruce silhouette and loose chains of ivy.
from random import Random
brush=Random(230)
def cutout(name,canvas):
    material(name,[255,255,255])
    m=materials[name]
    file=Path(tmp.name)/(name+'.png')
    canvas.save(file)
    nodes=m.node_tree.nodes
    sampler=nodes.new('ShaderNodeTexImage')
    sampler.image=bpy.data.images.load(str(file))
    cut=nodes.new('ShaderNodeMath')
    cut.operation='GREATER_THAN'
    cut.inputs[1].default_value=.38
    shader=nodes.get('Principled BSDF')
    link=m.node_tree.links.new
    link(sampler.outputs['Color'],shader.inputs['Base Color'])
    link(sampler.outputs['Alpha'],cut.inputs[0])
    link(cut.outputs[0],shader.inputs['Alpha'])

def tint(rgb,f):
    return tuple(min(255,int(n*f)) for n in rgb)
spruce=Image.new('RGBA',(256,512))
draw=ImageDraw.Draw(spruce)
draw.polygon([(118,511),(128,5),(138,511)],(97,61,37))
for j in range(22):
    y=393-j*17
    for s in (-1,1):
        radius=brush.uniform(.79,1.14)*(y*.24+9)
        for k in range(32):
            u=k/31
            x=128+s*u*radius
            h=y+u*radius*.48
            length=brush.uniform(14,32)*(1-.66*u)
            c=tint((65,126,69),.55+u*.36+j*.018+brush.uniform(-.12,.15))
            draw.polygon([(x-11*s,h-25),(x+13*s,h),(x+4*s,h+length),(x-6*s,h+4)],c)
            draw.line((x,h-12,x+11*s,h-9),tint(c,1.4),3)
cutout('Spruce',spruce)
ivy=Image.new('RGBA',(384,384))
draw=ImageDraw.Draw(ivy)
for j in range(24):
    start=brush.uniform(38,346)
    length=brush.uniform(100,378)
    for k in range(int(length//8)):
        x=start+sin(k*.32+j)*14
        y=k*8
        w=brush.uniform(9,24)*(1-.54*y/length)
        c=tint((115,167,42),brush.uniform(.6,1.39)*(1-.32*y/length))
        draw.line((x,y,x+sin(k)*8,y+13),c,3)
        s=(-1)**k
        for sign in (-1,1):
            draw.polygon([(x,y),(x+s*w,y+sign*w*.72),(x+s*1.52*w,y+w),(x,y+w*.3)],tint(c,1+sign*.16))
cutout('Ivy',ivy)

spruce_normals=[]
def pine(p,h):
    p=p-up*h*.1
    a=rng.uniform(0,pi)
    # Keep the falling water clear of spruce cards on the ledge.
    if -251 < p[2] < -210 and abs(p[0]-104) < 5+.25*h:
        return
    # Three arched sprays form the silhouette on distant ledges. Shared
    # radial normals keep the lighting continuous through their crossings.
    for angle in [a,a+pi/3,a+2*pi/3]:
        axis=np.array([cos(angle),0,sin(angle)])
        facing=np.cross(axis,up)
        for i in range(3):
            for j in range(2):
                pts=[]
                uvs=[]
                for u,v in [(i,j),(i+1,j),(i+1,j+1),(i,j+1)]:
                    u,v=u/3,v/2
                    direction=axis*(u-.5)*.57+facing*(.088-.63*(u-.5)**2)
                    pts.append(p+h*(up*v+direction*(1-.28*v)))
                    uvs.append((u,v))
                    n=direction+up*(.045+.21*v)
                    spruce_normals.append((n[0],-n[2],n[1]))
                face('Spruce',pts,uvs)
def drape(p,direction,size):
    axis=direction*size*.48
    end=p-up*size
    face('Ivy',[end-axis,end+axis,p+axis,p-axis])
def rock(p,w,h,moss=True,axis=None,depth=1):
    """Fractured granite blocks, with tilted bedding and worn corners."""
    # Keep whole boulders on the banks of the outflow.
    if -200<p[2]<-182 and abs(p[0]-96)<5+w:
        p=p.copy()
        p[0]=96+np.sign(p[0]-96)*(5+w)
    if axis is None:
        a=rng.uniform(0,pi)
        axis=np.array([cos(a),0,sin(a)])
    normal=np.cross(axis,up)
    skew=rng.uniform(-.24,.24)
    lean=rng.uniform(-.22,.22)
    verts=[]
    # Intersect radial rays with an asymmetric set of joint planes.
    n=14 if w>2 else 9
    joints=np.arange(7)*(2*pi/7)+rng.uniform(-.18,.18,7)
    offsets=rng.uniform(.65,1.02,7)
    for k in range(n):
        angle=2*pi*k/n
        radius=np.min(offsets/np.maximum(.05,np.cos(joints-angle)))
        verts.append((radius*cos(angle),radius*sin(angle),rng.uniform(-.12,.12)))
    prev=None
    for level,size in [(-.93,.74),(.04,1),(.56,.98),(.82,.88),(.96,.72),(1,.42)]:
        row=[]
        for x,z,d in verts:
            scale=size+rng.uniform(-.04,.04)
            q=axis*(x*scale+level*skew)+normal*(z*depth*scale+lean*level)
            row.append(p+q*w+up*h*(level+d+lean*x+.09*z))
        if prev:
            c='Meadow' if moss and level>=.96 else 'Granite'
            for k in range(n):
                face(c,[prev[k-1],prev[k],row[k],row[k-1]])
        prev=row
    for k in range(n):
        face(c,[prev[k-1],prev[k],p+up*h*1.04+w*(axis*skew+normal*lean)])

# Irregular rock shell around the tunnel. Both end faces meet the arch.
rows=[]
for i in [first,*range(first+3,last,3),last]:
    row=[]
    along=sin(pi*(i-first)/(last-first))
    for t in range(-1,22):
        theta=pi*np.clip(t,0,20)/20
        x=cos(theta)*(17+along*6+rng.uniform(-2,3))
        y=3+sin(theta)*(19+along*21+4*cos(theta*5)+rng.uniform(-2,4))
        row.append(at(i,x,y if 0<=t<=20 else -12))
    if i in (first,last):
        prev=[arch(i,t,1.16) for t in range(-1,22)]
        for t in range(22):
            face('Granite',[prev[t],prev[t+1],row[t+1],row[t]])
    if rows:
        prev=rows[-1]
        for t in range(22):
            mat='Meadow' if 8<=t<=12 else 'Granite'
            face(mat,[prev[t+1],prev[t],row[t]])
            face(mat,[prev[t+1],row[t],row[t+1]])
    rows.append(row)

# Continuous bench-cut cliff, with an uneven apron, tilted shelves, turf
# and a back slope. Keep the high points offset from the snowy skyline.
profile=[(12,-10),(15,0),(16,4),(18,13),(20,16),(25,17),(29,18),
         (31,23),(33,33),(36,36),(43,38),(46,39),(52,46),(55,55),
         (60,58),(72,59),(86,53),(102,39),(135,-18)]
prev=None
for i in range(376,585):
    fade=min(1,(i-376)/30,(584-i)/32)
    rise=(.84+.16*sin(.075*i)+.085*cos(.31*i))*fade
    # Terrace the outer cliff down to a low shoulder west of the falls.
    opening=np.clip((i-533)/15,0,1)
    rise*=1-.88*opening*opening*(3-2*opening)
    scallop=2.1*sin(i*.27)+1.2*sin(i*.53)+.6*cos(i*1.75)
    row=[]
    for j,(d,y) in enumerate(profile):
        lift=1.6*sin(i*.14+j*.41)+.55*cos(i*.61-j*.36)+rng.uniform(-.45,.45)
        row.append(at(i,d+scallop+1.4*cos(.22*i+j*.51)+rng.uniform(-.37,.37),
                      y*rise+lift-12*(1-fade)))
    if prev:
        for j in range(1,len(row)):
            c='Meadow' if j in (1,5,6,10,11,15,16,17) else 'Granite'
            face(c,[prev[j-1],row[j-1],row[j],prev[j]])
    if fade>.55:
        for j in [5,10,15,16]:
            if rng.random()<.42: pine(row[j]-up*.65,rng.uniform(4.5,12))
            if rng.random()<.25: drape(row[j-1]-R[i]*.32,F[i],rng.uniform(1.3,4.7))
        for j in (2,7,12):
            if (i+j)%5 or rng.random()<.24: continue
            w=rng.uniform(3.2,7.6)
            rock(row[j]+R[i]*(3.2 if first-3<i<last+3 else 1.65),w,(profile[j+2][1]-profile[j][1])*rise*rng.uniform(.52,1.14),
                 rng.random()<.63,F[i],.67)
    prev=row

# Scree in clusters, leaving stretches of exposed grass.
for i in range(380,580,3):
    if first<i<last or rng.random()<.34: continue
    size=rng.uniform(1.3,4.2)
    for j in range(5):
        w=size/(1+j*.68)
        rock(at(i,12.4+w+rng.uniform(0,1.7),-.54,rng.uniform(-3,3)),
             w,w*rng.uniform(.71,1.45),rng.random()<.38)
    if i%2: pine(at(i,16+rng.random()*3,-1),rng.uniform(5,13))

for i,sign in [(first,-1),(last,1)]:
    for s in [-1,1]:
        for j in range(8):
            w=rng.uniform(1.2,3.3)
            rock(at(i,s*(12.4+w),j*1.45,sign*rng.uniform(.2,2)),w,w*1.3,True)
        for j in range(9):
            w=rng.uniform(.7,2.4)
            rock(at(i+sign*(3+2*j),s*(11.8+w),-.35),w,w*.86,j%3!=0)
    for j in range(29):
        x=j-14
        h=15.4+sin(x*.55)*1.1-.018*x*x
        p=at(i,x,h,sign*rng.uniform(0,1.2))
        w=rng.uniform(1.2,2.6)
        rock(p,w,1.9)
        if j%3==0:pine(p+up+sign*F[i]*1.3,rng.uniform(5,10))
        if j%4!=0:drape(p+sign*F[i]*w*.83+up*1.63,R[i],rng.uniform(2,5.1))
    for j in [2,3,4,5,11,12,15,16,17]:
        drape(arch(i,j,2.1,sign*1.69),R[i],rng.uniform(1.5,3.4))
for j,row in enumerate(rows):
    for k in range(7,15):
        if rng.random()<.55: pine(row[k],rng.uniform(4,11))
# Fractured shelves on the exposed valley wall.
for j,row in enumerate(rows):
    for k in (14,16,18,20):
        if j%2==1 and k!=16:continue
        p=row[k]
        radius=rng.uniform(1.9,4.8)
        rock(p,radius,radius*rng.uniform(.54,1.2))
        if rng.random()<.8: pine(p+up*radius*.38,rng.uniform(4.8,9.5))
        drape(p-R[first+j*3]*radius*.8+up*radius*.71,F[first+j*3],rng.uniform(3.2,5.6))
# Loose fragments gather on the talus beneath steep outcrops.
for i in list(range(384,437))+list(range(512,572)):
    if rng.random()<.36: continue
    for j in range(5):
        w=rng.uniform(.46,2.25)
        rock(at(i,11.8+w+rng.uniform(0,4),-.34,rng.uniform(-2,2)),w,w*rng.uniform(.55,1.31),j==0)
for name,(verts,faces,uv) in buffers.items():
    mesh=bpy.data.meshes.new(name)
    if name in ('Granite','Meadow','Ice'):
        lookup={v:j for j,v in enumerate(dict.fromkeys(verts))}
        faces=[[lookup[verts[j]] for j in f] for f in faces]
        verts=list(lookup)
    # Recess the cliff and scree behind the falls, keeping the tunnel untouched.
    def spillway(v):
        x,depth,y=v
        # Carve a saddle along the headwater behind the falls.
        if depth>230 and abs(x-96)<68:
            weight=min(1,(68-abs(x-96))/40,(depth-230)/15)
            y-=weight*max(0,min(38,y-40))
            v=(x,depth,y)
        offset=abs(x-channel_x(-depth))
        if depth<217 or depth>263 or offset>11:
            return v
        weight=min(1,(11-offset)/5,(263-depth)/10)
        return x,depth+weight*max(0,231+.61*(y-18)-depth),y
    mesh.from_pydata([spillway(v) for v in verts],[],faces)
    if name in ('Granite','Meadow','Ice'):
        mesh.shade_smooth()
        mesh.set_sharp_from_angle(angle=.79)
    if name=='Spruce':
        mesh.shade_smooth()
        normals=np.array(spruce_normals)
        mesh.normals_split_custom_set_from_vertices((normals/np.linalg.norm(normals,axis=1,keepdims=True)).tolist())
    layer=mesh.uv_layers.new()
    layer.data.foreach_set('uv',np.asarray(uv,dtype='f').ravel())
    mesh.materials.append(materials[name])
    mesh.update()
    bpy.context.collection.objects.link(bpy.data.objects.new(name,mesh))
bpy.ops.export_scene.gltf(filepath=str(root/'mountain.glb'),export_format='GLB',export_yup=True)
