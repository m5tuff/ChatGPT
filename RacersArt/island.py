"""Generate Sunberry's coastal, mountain and urban districts with Blender 5.3."""
from pathlib import Path
import bpy, json, random
import numpy as np
from math import sin,cos,tau
from PIL import Image
root=Path(__file__).resolve().parents[1]/'GodotRacers'
path=np.array(json.loads((root/'road/path.json').read_text()))
bpy.ops.wm.read_factory_settings(use_empty=True)
rng=random.Random(437)
rand=rng.uniform
pick=rng.choice
# One UV atlas with a brushed pigment texture and soft vertex-to-base shading.
colors=[]
verts=[]; faces=[]; coords=[]
def ring(x,y,z,r,h,c,n=8,top=0,stretch=1,angle=0,lean=(0,0)):
    if c not in colors: colors.append(c)
    k=colors.index(c)
    start=len(verts)
    for j in (0,1):
        for i in range(n):
            t=tau*(i+.5)/n
            a=(r if not j else max(.008,top))*cos(t)
            b=(r if not j else max(.008,top))*sin(t)*stretch
            verts.append((x+a*cos(angle)-b*sin(angle)+j*lean[0],-z-b*cos(angle)-a*sin(angle)-j*lean[1],y+j*h))
            coords.append(((k%8+.5+.42*cos(t))/8,(k//8+.08+.84*j)/8))
    for i in range(n):
        a=start+i;b=start+(i+1)%n
        faces.append((b,a,a+n,b+n))
    faces.append(tuple(range(start,start+n)))
    faces.append(tuple(reversed(range(start+n,start+2*n))))
def box(x,y,z,w,h,d,c,angle=0):
    ring(x,y,z,w*.707107,h,c,4,w*.707107,d/w,angle)
def bush(x,y,z,r,c):
    ring(x,y,z,.54*r,r*.7,c,7,r)
    ring(x,y+.7*r,z,r,.72*r,c,7,.46*r)
# Split leaves into cullable cells. The atlas is shared across every species.
cells={}
trees=[]
distant=False
spray_index=0
crown=None
def spray(x,y,z,a,width,length,tilt,tile,roll=0):
    v,f,u,normals=cells.setdefault((int(x//48),int(z//48)),([],[],[],[]))
    global spray_index
    if distant:
        spray_index+=1
        if spray_index%2==0: return
        width*=1.24
        length*=1.09
    # Bend the spray at mid-length instead of presenting a flat rectangle.
    # Blend its radial normals with those of the whole crown. Both sides
    # keep the same lighting even where their alpha-cut silhouettes cross.
    steps=2 if not distant and crown and tile not in (5,6,7) else 1
    for row in range(steps+1):
        along=row/steps
        for across in (0,1):
            d=along*length*cos(tilt)
            raw=(across-.5)*width
            w=raw*cos(roll)
            d-=raw*sin(roll)*sin(tilt)
            px=d*cos(a)-w*sin(a)
            pz=-d*sin(a)-w*cos(a)
            h=along*length*sin(tilt)+raw*sin(roll)*cos(tilt)+.54*along*(1-along)*length
            i=len(v)
            v.append((x+px,-z+pz,y+h))
            u.append(((tile%4+.005+.99*across)/4,1-(tile//4+.995-.99*along)/4))
            if tile in (5,6,7):
                normals.append((px,pz,h+.42))
            else:
                cx,cy,cz,scale=crown
                nx=(x-cx+px)/scale
                nz=(cz-z+pz)/scale
                ny=(y+h-cy)/scale
                if tile in (3,10,11):
                    normals.append((nx,nz,.93+.17*ny+.24*h/scale))
                else:
                    normals.append((nx+.6*px/scale,nz+.6*pz/scale,.95+ny+.55*h/scale))
            if across and row: f.append((i-3,i-2,i,i-1))

def bark(x,y,z,sections,tile,n=7):
    """Continuous taper with ridged roots, bent spines and cylindrical UVs."""
    v,f,u,normals=cells.setdefault((int(x//48),int(z//48)),([],[],[],[]))
    if distant:
        if n<5: return
        n=5 if n>=7 else 3
        sections=[sections[0],sections[-1]]
    else:
        n=max(n,12) if n>=7 else 7
    for j,(dx,h,dz,r) in enumerate(sections):
        for k in range(n+1):
            a=k*tau/n
            rr=r*(1+sin(5*a+j*.24)*(.25 if not j else .088))
            i=len(v)
            v.append((x+dx+rr*cos(a),-z-dz-rr*sin(a),y+h))
            normals.append((cos(a),-sin(a),.08))
            u.append(((tile%4+.03+.94*k/n)/4,(.025+.95*j/(len(sections)-1))/4))
            if k*j:
                f.append((i-n-1,i-n-2,i-1,i))

def palm(x,y,z,s,r):
    a=r.uniform(0,tau)
    dx,dz=cos(a)*s,sin(a)*s
    spine=[]
    for j in range(7):
        t=j/6
        lean=1.48*t*t
        spine.append((dx*lean,(-1+6.6*t)*s,dz*lean,(.29-.133*t+.067*t**9)*s))
    bark(x,y,z,spine,14,9)
    x+=dx*lean
    z+=dz*lean
    y+=5.6*s
    for j in range(4):
        bush(x+.21*s*cos(j*1.57),y-.44*s,z+.21*s*sin(j*1.57),.22*s,'89462e')
    v,f,u,normals=cells.setdefault((int(x//48),int(z//48)),([],[],[],[]))
    # Twice-curved fronds. Each leaf bends from the midrib down toward
    # either edge as well as over its length.
    for j in range(15):
        angle=a+j*2.4
        reach=r.uniform(3.65,4.65)*s
        pitch=.25+1.18*j/14
        for row in range(6):
            t=row/5
            d=reach*(sin(pitch)-sin(pitch-1.6*t))/1.6
            h=reach*(cos(pitch-1.6*t)-cos(pitch))/1.6
            for col in range(3):
                w=(col-1)*1.05*s
                i=len(v)
                v.append((x+d*cos(angle)-w*sin(angle),-z-d*sin(angle)-w*cos(angle),y+h-.41*abs(w)))
                normals.append((d*cos(angle)-w*sin(angle),-d*sin(angle)-w*cos(angle),1.6*s+h))
                u.append(((.005+.495*col)/4,(2.005+.99*t)/4))
                if row*col: f.append((i-4,i-3,i,i-1))

roots=[]
def tree(x,y,z,s,kind):
    global crown
    crown=x,y+5.4*s,z,s
    if not distant:
        trees.append((x,y,z,s,kind))
        roots.append((x,z,5*s))
    # Preserve the shared layout stream so denser canopies do not move
    # adjacent buildings, shrubs or other trees.
    r=random.Random(int(100*x+7900*z))
    if kind=='maple': pick([0,0,0,1,2])
    for _ in range({'maple':170,'palm':13,'pine':286}[kind]): rng.random()
    jitter=r.uniform
    yaw=jitter(0,tau)
    if kind=='palm':
        palm(x,y,z,s,r)
        return
    if kind=='pine':
        cypress=r.random()<.24
        tile=11 if cypress else r.choice([3,10,10])
        width=jitter(.31,.44) if cypress else jitter(.84,1.09)
        bark(x,y,z,[(0,-1.7*s,0,.54*s),(0,.48*s,0,.31*s),(0,4*s,0,.2*s),(0,9.3*s,0,.07*s)],15)
        # Spiral the boughs from skirt to crown. Roll breaks up the profile
        # at driver height, upright sprays fill the core between whorls.
        for j in range(70):
            t=j/69
            size=(3.9-3.1*t)*s*jitter(.88,1.08)
            if cypress:
                size=(1.68-.71*t**4)*s
                spray(x,y+(1.15+8.76*t)*s,z,j*2.4,size*1.08,size,jitter(.6,1.17),tile,jitter(-.4,.4))
            else:
                spray(x,y+(3.5+5.88*t+jitter(-.16,.16))*s,z,j*2.4+ yaw,size*.91*width,size*width,
                      jitter(-.73,-.22),tile,jitter(-.79,.79))
        for j in range(18):
            t=j/17
            spray(x,y+(1.82+6.6*t)*s,z,j*2.4,(3.75-2.2*t)*s*width,
                  (3.85-1.6*t)*s,jitter(1.09,1.63),tile)
        return
    shape=r.choice(['oak','oak','birch','maple','maple','cherry'])
    tile={'oak':8,'birch':9,'maple':r.choice([1,0]),'cherry':2}[shape]
    wood=13 if shape=='birch' else 12
    radius={'oak':.39,'birch':.18,'maple':.3,'cherry':.26}[shape]*s
    spread={'oak':2.8,'birch':1.26,'maple':2.1,'cherry':2.45}[shape]*s
    height={'oak':5.65,'birch':8.9,'maple':6.2,'cherry':5.24}[shape]*s
    crown=x,y+height*.83,z,s
    dx,dz=cos(yaw)*s,sin(yaw)*s
    bark(x,y,z,[(0,-1.4*s,0,1.78*radius),(0,.36*s,0,1.17*radius),
                (dx*.21,2.1*s,dz*.21,radius),(-dx*.06,height*.66,-dz*.06,.66*radius),
                (.22*dx,height,.22*dz,.21*radius)],wood,9)
    for j in range(13):
        a=yaw+j*2.4
        h=2.06*s+(height-3.36*s)*j/13
        off=spread*(1-(j/13)**2)*jitter(.82,1.19)
        bx,bz=off*cos(a),off*sin(a)
        rise=jitter(1.11,1.77)*s
        ox,oz=dx*(.18-j*.025),dz*(.18-j*.025)
        bark(x+ox,y+h,z+oz,[(0,0,0,radius*.57),(bx*.43,rise*.52,bz*.43,radius*.32),
                              (bx,rise,bz,radius*.12)],wood,5)
        # Fork smaller branches into clusters rather than a single fan.
        for fork in (-1,1):
            angle=a+.96*fork
            tx,tz=cos(angle)*s*.72,sin(angle)*s*.72
            bark(x+ox+bx,y+h+rise,z+oz,[(0,0,0,radius*.14),
                (tx,.57*s,tz,.025*s)],wood,4)
        for k in range(9):
            slope=jitter(-.65,1.39) if k else 1.53
            scale=s*(.76 if shape=='birch' else 1)
            spray(x+ox+bx+.55*s*cos(a+k*2.4),y+h+rise+.26*s,z+oz+.55*s*sin(a+k*2.4),a+k*2.4,scale*jitter(1.53,2.39),
                  scale*jitter(1.32,2.52),slope,tile,jitter(-1.17,1.17))

def tower(x,z,w,floors,style):
    # Offset endcaps, stepped setbacks and paired fins give each block a
    # different silhouette at speed. Glass uses the shared Bay facade.
    d=np.hypot(path[:,0]-x,path[:,2]-z)
    assert 650<=d.argmin()<=960 and d.min()>50+w*.75,(x,z,d.argmin(),d.min())
    assert x-w*.75>-169 or z+w*.75<-103 or z-w*.75>-5
    rim=['fff7e2','d0d6ed','f4c18b','fff1cd','abd6ee'][style]
    col='376085'
    trim='33506e'
    h=floors*3.4
    if style==0: # Curving terraces
        for y in range(0,floors,2):
            ring(x,3.4*y,z,w*.59,.52,rim,14,w*.59)
        ring(x,-7,z,w*.54,h+7,col,14,w*.54)
        ring(x,h,z,w*.59,1,rim,14,w*.59)
        ring(x,h+1,z,w*.32,2.4,trim,14,w*.32)
    elif style==1: # Vertical fins and a recessed roof garden
        box(x,-7,z,w,h+7,w,col)
        for t in range(6):
            offset=w*(t/5-.5)
            box(x+offset,-5,z,.49,h+7,w+.93,rim)
            box(x,-5,z+offset,w+.93,h+7,.49,rim)
        box(x,h,z,w+.4,1,w+.4,rim)
        box(x,h+1,z,w*.68,1.3,w*.68,'64a33e')
    elif style==2: # Three-tiered needle
        y=-7
        for tier,frac in enumerate([.58,.26,.16]):
            side=w*(1-.23*tier)
            span=h*frac+(7 if tier==0 else 0)
            box(x,y,z,side,span,side,col)
            for a in [-1,1]:
                for b in [-1,1]:
                    box(x+a*side*.5,y,z+b*side*.5,1,span,1,rim)
            y+=span
            box(x,y-.88,z,side+1,.88,side+1,rim)
        ring(x,h,z,w*.25,8,trim,8,1)
        ring(x,h+8,z,.85,12,rim,8,.08)
    elif style==3: # A pair of glazed volumes linked near the roof
        for sign in [-1,1]:
            height=h+sign*3.4
            box(x+sign*.31*w,-7,z,.43*w,height+7,.82*w,col)
            box(x+sign*.31*w,height,z,.48*w,1,.86*w,rim)
            box(x+sign*.53*w,-5,z,.62,height+8,.9*w,rim)
        box(x,h-13,z,w,4,.65*w,trim)
        box(x,h-9,z,w,.7,.72*w,rim)
    else:
        box(x,-7,z,w,h+7,w,col)
        for j in range(0,floors,4):
            box(x,j*3.4,z,w+.5,1.1,w+.5,rim)
        box(x,h,z,w+.8,1.4,w+.8,rim)
        box(x,h+1,z,w*.66,3,w*.66,trim)

def ground(x,z):
    ds=(path[:,0]-x)**2+(path[:,2]-z)**2
    i=ds.argmin()
    d=ds[i]**.5
    if 810<=i<=875 and x<path[i,0] and d>13:
        return path[i,1]-.65
    if 660<=i<=960 and d<=35:
        return path[i,1]-.55
    coast=max(x-181,z-180,0)
    return path[i,1]-.55+max(0,d-12)*(.14+.13*sin(x*.13)*cos(z*.1)) - coast*.94
# Relief mesh rounded to the racing line.
box(0,-5,0,1800,2,1800,'087b9e')
base=len(verts)
for i in range(121):
    for j in range(121):
        x,z=i*4-240,j*4-240
        y=ground(x,z)
        c='ffda87' if max(z,x)>179 else ('81bf47' if y<11 else '649445')
        if c not in colors: colors.append(c)
        k=colors.index(c)
        verts.append((x,-z,y))
        coords.append(((k%8+rand(.1,.88))/8,(k//8+rand(.45,.94))/8))
        if i*j:
            a=len(verts)-1
            faces.append((a,a-1,a-122,a-121))
# Fill terrain UVs with a common grass swatch to prevent interpolation across atlas.
for i in range(base,len(verts)):
    k=colors.index('81bf47')
    coords[i]=((k%8+rand(.1,.9))/8,(k//8+rand(.35,.9))/8)
# The skyline is now a separate relief mesh. Keep the existing tree layout.
for _ in range(54*3): rng.random()
for i in range(125):
    box(rand(-220,335),-2.97,rand(196,346),rand(1,8),.04,.24,'3ec4d9')
for i in range(0,len(path),3):
    if 441<=i<=507: continue
    p=path[i]
    tangent=path[(i+1)%len(path)]-p
    tangent/=np.linalg.norm(tangent[[0,2]])
    city=663<i<960
    for side in (-1,1):
        def at(d):
            x,z=p[0]-side*d*tangent[2],p[2]+side*d*tangent[0]
            return x,ground(x,z),z
        x,y,z=at(rand(10.3,12.4))
        if y>-2 and not city:
            tile=pick([5,6,7])
            for j in range(8):
                spray(x,y-.13,z,j*2.4,rand(1.4,2.2),rand(.85,1.5),rand(.43,1.55),tile)
        if i%9==0:
            x,y,z=at(rand(14,17))
            if city: y=p[1]+.1
            if y>-2 and not 780<i<801:
                tree(x,y,z,rand(.78,1.55),'palm' if i<155 or i>1130 else 'pine' if 250<i<635 and rng.random()<.57 else 'maple')
        if i%21==0:
            x,y,z=at(rand(27,30))
            if 663<i<960:
                # Reserve the original three random draws for the retail district.
                rand(11,15)
                rng.randint(3,10)
                rng.randrange(4)
            elif y>0:
                for j in range(4):
                    tree(x+rand(-5,5),y-2,z+rand(-4,4),rand(1.2,2.2),'pine' if i<680 and rng.random()<.75 else 'maple')
                if 220<i<650:
                    rng.random()  # Preserve the layout after retiring the old rock columns.
# Northwest financial district, bayside campus and two quieter clusters.
for spec in [
    (-229,-133,16,12,1),(-225,-161,15,21,0),(-224,-188,19,29,2),
    (-201,-190,16,18,4),(-222,-219,17,16,3),(-189,-215,20,23,1),
    (-156,-224,15,13,0),(-133,-224,13,18,4),
    (-225,19,18,14,4),(-202,22,17,21,3),(-179,29,12,13,1),
    (-226,45,19,24,0),(-199,51,17,28,2),(-184,46,15,16,4),
    (-78,-95,17,11,0),(-101,-78,14,8,1),(-74,-71,15,15,4),
    (-41,-49,17,10,3),(-17,-44,16,14,1),(-18,-20,15,8,0),
]:
    tower(*spec)
assert len(colors)<=64
atlas=np.zeros((512,512,3))
noise=np.random.default_rng(23)
for i,c in enumerate(colors):
    tint=np.array(list(bytes.fromhex(c)))
    tile=tint*(np.linspace(.72,1.08,64)[:,None,None]+noise.normal(0,.039,(64,64,1)))
    row,col=divmod(i,8)
    atlas[row*64:row*64+64,col*64:col*64+64]=tile
tex=root.parent/'RacersArt'/'pigments.png'
Image.fromarray(atlas[::-1].clip(0,255).astype('uint8')).save(tex)
mat=bpy.data.materials.new('Gouache')
mat.use_nodes=True
nodes=mat.node_tree.nodes
image=nodes.new('ShaderNodeTexImage')
image.image=bpy.data.images.load(str(tex))
shader=nodes.get('Principled BSDF')
shader.inputs['Roughness'].default_value=.79
mat.node_tree.links.new(image.outputs['Color'],shader.inputs['Base Color'])
mesh=bpy.data.meshes.new('Island')
mesh.from_pydata(verts,[],faces)
mesh.materials.append(mat)
uv=mesh.uv_layers.new()
uv.data.foreach_set('uv',np.asarray([coords[l.vertex_index] for l in mesh.loops],dtype='f').ravel())
bpy.context.collection.objects.link(bpy.data.objects.new('Sunberry',mesh))
from surfaces import apply
apply(mesh,base,colors,coords,roots)
from foliage import paint
texture=tex.with_name('boughs.png')
paint(texture)
leaf=bpy.data.materials.new('Sunlit boughs')
leaf.use_nodes=True
nodes=leaf.node_tree.nodes
sampler=nodes.new('ShaderNodeTexImage')
sampler.image=bpy.data.images.load(str(texture))
cut=nodes.new('ShaderNodeMath')
cut.operation='GREATER_THAN'
cut.inputs[1].default_value=.38
bsdf=nodes.get('Principled BSDF')
bsdf.inputs['Roughness'].default_value=.94
link=leaf.node_tree.links.new
link(sampler.outputs['Color'],bsdf.inputs['Base Color'])
link(sampler.outputs['Alpha'],cut.inputs[0])
link(cut.outputs[0],bsdf.inputs['Alpha'])
# Replay each tree with the same seed. Thin branch cards without changing
# placement and group them in the same grid as their near counterparts.
near=cells
distant=True
cells={}
for spec in trees:
    spray_index=0
    tree(*spec)
for prefix,groups in [('Canopy',near),('Distant',cells)]:
    for (x,z),(v,f,u,normals) in groups.items():
        if not f: continue
        mesh=bpy.data.meshes.new(f'{prefix}_{x}_{z}')
        mesh.from_pydata(v,[],f)
        assert len(normals)==len(v)
        radial=np.array(normals,dtype='f')
        radial/=np.maximum(1e-6,np.linalg.norm(radial,axis=1,keepdims=True))
        mesh.polygons.foreach_set('use_smooth',np.ones(len(f),dtype=bool))
        mesh.normals_split_custom_set_from_vertices(radial.tolist())
        mesh.materials.append(leaf)
        mesh.uv_layers.new().data.foreach_set('uv',np.asarray([u[l.vertex_index] for l in mesh.loops],dtype='f').ravel())
        bpy.context.collection.objects.link(bpy.data.objects.new(mesh.name,mesh))
bpy.ops.export_scene.gltf(filepath=str(root/'island.glb'),export_format='GLB',export_yup=True)
