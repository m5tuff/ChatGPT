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
def tree(x,y,z,s,kind):
    ring(x,y-.6,z,.34*s,4.7*s+.6,'794536',7,.18*s)
    if kind=='palm':
        for k in range(9):
            a=k*tau/9
            dx,dz=cos(a)*s,sin(a)*s
            h=rand(.3,1.9)
            col=pick(['7ac734','35954b','479f38'])
            ring(x,y+4.4*s,z,.17*s,h*s,col,5,.73*s,lean=(1.65*dx,1.65*dz))
            ring(x+3.45*dx,y+(3.4+h)*s,z+3.45*dz,.03*s,s,col,5,.73*s,lean=(-1.8*dx,-1.8*dz))
        for k in [-1,1]: bush(x+k*.31*s,y+4*s,z,.34*s,'89462e')
    elif kind=='pine':
        for j,c in enumerate(['175253','177461','41955a']):
            ring(x,y+(1+j*1.72)*s,z,(2.3-.34*j)*s,4.4*s,c)
    else:
        cols=pick([['278955','69bc45','aed845'],['be4468','fa7996','ffc0b5'],['be4b21','fa8435','ffbe42']])
        for j in range(5):
            bush(x+sin(j*1.57)*s,y+(2+j*.45)*s,z+cos(j*1.57)*s,s*rand(1.48,2.1),cols[j//2])
def tower(x,y,z,w,floors):
    col=pick(['376085','477ba3','2a5379','5796aa'])
    box(x,y-7,z,w,7+floors*3.4,w,col)
    for j in range(floors+1):
        box(x,y+j*3.4,z,w+.45,.45,w+.45,'fbeadb')
    for j in range(5):
        for sign in (-1,1):
            box(x+w*(j/4-.5),y-2,z+sign*w*.5,.23,floors*3.4+2,.28,'b0cde0')
            box(x+sign*w*.5,y-2,z+w*(j/4-.5),.28,floors*3.4+2,.23,'b0cde0')
    box(x,y+floors*3.4,z,w*.68,2,w*.68,'78889e')
def ground(x,z):
    ds=(path[:,0]-x)**2+(path[:,2]-z)**2
    i=ds.argmin()
    d=ds[i]**.5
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
for i in range(54):
    a=1.28+i*3.7/54
    x,z=sin(a)*rand(290,400),cos(a)*rand(290,400)
    h=rand(48,154)
    ring(x,-10,z,91,h*.72,'577b95',8,26)
    ring(x,-10+h*.72,z,26,h*.28,'eaf8ff')
for i in range(54):
    x,z=rand(-430,430),rand(-420,420)
    y=rand(85,145)
    for j in range(4): bush(x+j*12,y,z,rand(10,21),'fff9ed')
for i in range(125):
    box(rand(-220,335),-2.97,rand(196,346),rand(1,8),.04,.24,'3ec4d9')
for i in range(0,len(path),3):
    p=path[i]
    tangent=path[(i+1)%len(path)]-p
    for side in (-1,1):
        def at(d):
            x,z=p[0]-side*d*tangent[2]/1.04,p[2]+side*d*tangent[0]/1.04
            return x,ground(x,z),z
        x,y,z=at(rand(10.3,12.4))
        if y>-2:
            bush(x,y-.3,z,rand(.45,1.24),pick(['177461','459f42','6cbf31']))
            for _ in range(3):
                bush(x+rand(-.7,.7),y+.52,z+rand(-.7,.7),rand(.14,.37),pick(['ffc625','fd6687','faffdf','b28cf9']))
        if i%9==0:
            x,y,z=at(rand(13,17))
            if y>-2 and not 780<i<801:
                tree(x,y,z,rand(.78,1.55),'palm' if i<155 or i>1130 else 'pine' if 250<i<635 else 'maple')
        if i%21==0:
            x,y,z=at(rand(27,30))
            if 663<i<960: tower(x,y,z,rand(11,15),rng.randint(3,10))
            elif y>0:
                for j in range(4):
                    tree(x+rand(-5,5),y-2,z+rand(-4,4),rand(1.2,2.2),'pine' if i<680 else 'maple')
                if 220<i<650:
                    ring(x,y-6,z,11,rand(8,19),'778080',8,5)
for i in range(23):
    tower(rand(-230,-195),-1,rand(-165,100),rand(13,19),rng.randint(7,22))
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
bpy.ops.export_scene.gltf(filepath=str(root/'island.glb'),export_format='GLB',export_yup=True)
