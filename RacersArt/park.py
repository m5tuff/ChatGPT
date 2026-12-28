"""Rosewater Gardens at Bay Walk. Run using Blender 5.3 Python after island.py."""
import bpy
import numpy as np
from random import Random
from math import cos,sin,tau
from pathlib import Path

bpy.ops.wm.read_factory_settings(use_empty=True)
art=Path(__file__).parent
rng=Random(139)
rand=rng.uniform
pick=rng.choice
verts,faces,colors=[],[],[]
v,f,u=[],[],[]
chalk='fff1cf'
stone='bc8d73'
path='e8b47d'
iron='204059'
brass='f49f23'
teal='137a87'
dark='105667'
wood='8b492d'
white='ffffff'
water='41c9ee'

def pole(start,end,r,c,n=8,tip=None):
    a,b=np.array(start),np.array(end)
    d=b-a
    d=d/np.linalg.norm(d)
    x=np.cross(d,[0,0,1] if abs(d[2])<.9 else [0,1,0])
    x/=np.linalg.norm(x)
    y=np.cross(d,x)
    theta=(np.arange(n)+.5)*tau/n
    ring=np.outer(np.cos(theta),x)+np.outer(np.sin(theta),y)
    i=len(verts)
    verts.extend(a+r*ring)
    verts.extend(b+(tip or r)*ring)
    faces.append(tuple(reversed(range(i,i+n))))
    faces.append(tuple(range(i+n,i+2*n)))
    for k in range(n):
        j=i+(k+1)%n
        faces.append((i+k,j,j+n,i+k+n))
    colors.extend([c]*(2*n))

def disc(x,z,y,h,r,c,t=None,n=16):
    pole((x,y,z),(x,y+h,z),r,c,n,t)

def box(x,z,y,w,d,h,c):
    index=len(verts)
    disc(x,z,y,h,w*.707107,c,n=4)
    for i in range(index,len(verts)):
        a,b,e=verts[i]
        verts[i]=(a,b,z+(e-z)*d/w)

centres=[]
def spray(x,z,y,angle,d,w,h,tile):
    i=len(v)
    for s,t in ((0,0),(1,0),(1,1),(0,1)):
        a=(s-.5)*w
        v.append((x+d*t*cos(angle)-a*sin(angle),y+t*h,z+d*t*sin(angle)+a*cos(angle)))
        centres.append(center if tile not in (5,6,7) else (x,.35,z))
        u.append(((tile%4+.01+.98*s)/4,1-(tile//4+.99-.98*t)/4))
    f.append((i,i+1,i+2,i+3))

def tree(x,z,tile):
    global center
    h=rand(5.1,8.4)
    center=(x,h*.68,z)
    pole((x,0,z),(x,h,z),.39,wood,8,.12)
    for j in range(10):
        a=j*2.4
        d=2*(1-j*j*.009)
        bx,bz=x+d*cos(a),z+d*sin(a)
        y=h*(.57+j*.046)
        pole((x,y-1.42,z),(bx,y,bz),.19,wood,6,.074)
        for k in range(7):
            spray(bx,bz,y,a+2.4*k,rand(.4,2.1),rand(2,3.8),rand(-.85,2.6),tile)

def roses(x,z,r):
    disc(x,z,0,.4,r,stone)
    disc(x,z,.4,.15,r+.08,chalk)
    disc(x,z,.55,.16,r-.16,'4d832f')
    for j in range(int(r*13)):
        a=j*2.4
        d=(r-.29)*rand(.12,1)
        spray(x+cos(a)*d,z+sin(a)*d,.6,a,.68,1.31,rand(.55,1.17),pick([5,6,7]))

def lamp(x,z):
    for y,h,r,col,t in [(0,.75,.32,iron,.2),(.75,3.28,.13,iron,.1),
                       (3.97,.18,.27,brass,.21),(4.15,.84,.27,'fff08b',.42),
                       (4.99,.32,.55,iron,.13),(5.31,.2,.1,brass,.06)]:
        disc(x,z,y,h,r,col,t,8)

# Limestone retaining terrace, striped lawns and tiled walks.
box(-4,0,-4,40,69,4,stone)
for j in range(23):
    box(-4,3*(j-11),-.04,40,3,.08,['89bc36','7bac2b'][j%2])
for s in (-1,1):
    box(-4,s*34.5,-.05,40,.35,.34,chalk)
    for k in range(12):
        box(16.2+k*.31,s*15,-2,.32,5,2.04-.1*k,path)
for x in (-16,0,11):
    for j in range(34):
        box(x,2*j-33,0,3.8,1.97,.085,pick([path,'dbac82','ebb983']))
for z in (-27,-15,0,15,27):
    box(-4,z,0,40,4,.09,path)
    for side in (-1,1):
        box(-4,z+side*2,0,40,.18,.11,chalk)
disc(0,0,.1,.05,12.41,chalk,n=48)
disc(0,0,.15,.05,12.09,path,n=48)
disc(0,0,.2,.05,8.41,stone,n=48)

# Two-tier central fountain with parabolic jets and spray.
for y,h,r,c,t in [(.25,.5,7.8,chalk,7.5),(.75,.36,7.5,teal,7.5),
                  (1.11,.22,7.74,chalk,7.74),(1.33,.06,7.15,water,7.15),
                  (1.39,.7,2.25,chalk,1.12),(2.09,1.4,1.12,teal,.81),
                  (3.49,.95,.81,chalk,3.24),(4.44,.2,3.28,brass,3.28),
                  (4.64,.07,3.13,water,3.13),(4.71,1.6,.59,chalk,.34),
                  (6.31,.65,.34,teal,1.85),(6.96,.21,1.93,brass,1.93),
                  (7.17,.08,1.86,water,1.86)]:
    disc(0,0,y,h,r,c,t,36)
for j in range(12):
    a=j*tau/12
    for level in range(2):
        def jet(t):
            d=(1.61+1.26*t if level else 6.62-4.25*t)
            y=(7.22-2.56*t+6*t*(1-t) if level else 1.4+3.26*t+14*t*(1-t))
            return (d*cos(a),y,d*sin(a))
        for k in range(12):
            pole(jet(k/12),jet((k+1)/12),.071,'8feeff',5)
        for k in range(9):
            x,y,z=jet(rand(.04,.98))
            disc(x+rand(-.19,.19),z+rand(-.21,.21),y+rand(-.16,.19),.14,.055,white,n=4)
for j in range(8):
    a=j*tau/8
    pole((0,7.2,0),(.54*cos(a),9.35,.54*sin(a)),.18,water,6,.052)
    lamp(10.73*cos(a+.36),10.73*sin(a+.36))

def pavilion(x,z,r,c,kiosk):
    disc(x,z,0,.52,r,chalk,n=8)
    disc(x,z,.52,.21,r*.99,wood,n=8)
    for j in range(8):
        a=j*tau/8
        dx,dz=.86*r*cos(a),.86*r*sin(a)
        disc(x+dx,z+dz,.7,4.35,.18,chalk,n=8)
        disc(x+dx,z+dz,.7,.63,.31,stone,n=8)
    if kiosk:
        disc(x,z,.73,1.21,.85*r,c,n=8)
        disc(x,z,1.94,.16,.96*r,chalk,n=8)
    disc(x,z,5,.46,r*1.12,c,n=8)
    disc(x,z,5.46,.17,r*1.13,brass,n=8)
    disc(x,z,5.63,r*.48,r*1.12,c,r*.33,8)
    disc(x,z,5.63+r*.48,.86,r*.33,chalk,n=8)
    disc(x,z,6.49+r*.48,.86,r*.45,c,.05,8)
    disc(x,z,7.35+r*.48,.43,.075,brass,n=8)

pavilion(-14,21,5.6,teal,False)
pavilion(-14,-20,4.4,'ba3245',True)
for s in (-1,1):
    for z in (15,27):
        for x in (-7,5):
            lamp(x,s*(z-2.59))
            for a in (-1,1):
                box(x+a, s*(z-2.96),.03,.12,.65,.51,iron)
            for k in range(4):
                box(x,s*(z-3.23+.18*k),.54,2.7,.16,.11,wood)
                box(x,s*(z-3.23),.63+k*.16,2.7,.12,.134,wood)
    for x,z in [(-21,9),(-21,29),(-6,31),(6,31),(5,21),(-5,21),(-20,4)]:
        tree(x,s*z,pick([2,8,0]))
    for x,z,r in [(8,18,1.57),(8,24,1.52),(-8,24,1.65),(-9,18,1.44),(-16,9,2.7),(13.8,6,1.9),(13.8,11,1.72)]:
        roses(x,s*z,r)

for name,points,polys in [('Gardens',verts,faces),('Garden foliage',v,f)]:
    mesh=bpy.data.meshes.new(name)
    coords=np.array(points)@np.array([[.957,0,-.29],[0,1,0],[.29,0,.957]])+[-199,1,-54]
    mesh.from_pydata((coords[:,[0,2,1]]*[1,-1,1]).tolist(),[],polys)
    mat=bpy.data.materials.new(name)
    mat.use_nodes=True
    nodes=mat.node_tree.nodes
    link=mat.node_tree.links.new
    shader=nodes.get('Principled BSDF')
    if points is verts:
        attr=mesh.color_attributes.new(name='Tint',type='FLOAT_COLOR',domain='POINT')
        values=np.array([list(bytes.fromhex(c))+[255] for c in colors])/255
        attr.data.foreach_set('color',(values**2.2).astype('f').ravel())
        node=nodes.new('ShaderNodeVertexColor')
        node.layer_name='Tint'
    else:
        radial=(np.array(points)-centres)@np.array([[.957,0,-.29],[0,1,0],[.29,0,.957]])
        radial[:,1]+=.45
        radial=radial[:,[0,2,1]]*[1,-1,1]
        mesh.shade_smooth()
        mesh.normals_split_custom_set_from_vertices((radial/np.linalg.norm(radial,axis=1,keepdims=True)).tolist())
        mesh.uv_layers.new().data.foreach_set('uv',np.asarray(u,dtype='f').ravel())
        node=nodes.new('ShaderNodeTexImage')
        node.image=bpy.data.images.load(str(art/'boughs.png'))
        cut=nodes.new('ShaderNodeMath')
        cut.operation='GREATER_THAN'
        cut.inputs[1].default_value=.4
        link(node.outputs['Alpha'],cut.inputs[0])
        link(cut.outputs[0],shader.inputs['Alpha'])
    link(node.outputs['Color'],shader.inputs['Base Color'])
    mesh.materials.append(mat)
    assert not mesh.validate(), name
    bpy.context.collection.objects.link(bpy.data.objects.new(name,mesh))
bpy.ops.export_scene.gltf(filepath=str(art.parent/'GodotRacers/park.glb'),export_format='GLB',export_yup=True)
