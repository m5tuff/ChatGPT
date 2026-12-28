"""Generate parked street cars and parallel bays along Sunberry's city streets."""
import bpy
import json
from pathlib import Path
from math import sin,cos,pi
from random import Random
import numpy as np

out=Path(__file__).resolve().parents[1]/'GodotRacers'
path=np.array(json.loads((out/'road/path.json').read_text()))
bpy.ops.wm.read_factory_settings(use_empty=True)
rng=Random(317)
paints=['eb4238','38b7b0','2363a9','f8d234','fff1d2','fd8542','7f4ad8','68ac52','f072a5']
palette=dict(rubber='1b1b26',chrome='c3d6e5',glass='214569',shine='6bbbee',
             lamp='fff2b3',brake='eb1327',bay='676579',line='fff8dc',black='182537')
palette.update({k:k for k in paints})
materials={}
for name,rgb in palette.items():
    m=bpy.data.materials.new(name)
    m.use_nodes=True
    shader=m.node_tree.nodes.get('Principled BSDF')
    shader.inputs['Base Color'].default_value=[(v/255.)**2.2 for v in bytes.fromhex(rgb)]+[1]
    shader.inputs['Roughness'].default_value=.79 if name in ('rubber','bay','line') else .19
    shader.inputs['Metallic'].default_value=.72 if name=='chrome' else .23 if name in paints else 0
    materials[name]=m

up=np.array([0,1,0])
F=np.roll(path,-1,0)-np.roll(path,1,0)
F[:,1]=0
F/=np.linalg.norm(F,axis=1)[:,None]
R=np.cross(F,up)
meshes={}
def street(i,side):
    return path[i]+side*17.8*R[i]+up*.12

def car(i,side,kind,color):
    p=street(i,side)
    forward=(street(i+1,side)-street(i-1,side))*side
    forward/=np.linalg.norm(forward)
    right=R[i]*side
    vertical=np.cross(right,forward)
    verts,faces,slots=meshes.setdefault(i//65,([],[],[]))
    def face(m,points):
        faces.append(tuple(range(len(verts),len(verts)+len(points))))
        slots.append(m)
        for x,y,z in points:
            a,b,c=p+forward*x+vertical*y+right*z
            verts.append((a,-c,b))
    def shell(m,sections):
        prev=None
        for y,a,b,w,r in sections:
            ring=[(x,y,z) for x,z in [(a,-w+r),(a+r,-w),(b-r,-w),(b,-w+r),(b,w-r),(b-r,w),(a+r,w),(a,w-r)]]
            if prev:
                for k in range(8):
                    face(m,[prev[k-1],ring[k-1],ring[k],prev[k]])
            else: face(m,ring)
            prev=ring
        face(m,ring[::-1])
    def box(m,x,y,z,w,h,d):
        a,b=x-w/2,x+w/2
        q,r=z-d/2,z+d/2
        l,t=y-h/2,y+h/2
        base=[(a,l,q),(b,l,q),(b,l,r),(a,l,r)]
        roof=[(a,t,q),(b,t,q),(b,t,r),(a,t,r)]
        face(m,base)
        face(m,roof[::-1])
        for k in range(4): face(m,[base[k-1],roof[k-1],roof[k],base[k]])
    def wheel(x,s):
        for radius,a,b,m in [(.354,.715,.98,'rubber'),(.246,.979,.991,'chrome'),(.174,.99,.999,'black'),(.08,.998,1.008,'chrome')]:
            def ring(z):
                return [(x+cos(j*pi/8)*radius,.36+sin(j*pi/8)*radius,z*s) for j in range(16)]
            inner,outer=ring(a),ring(b)
            face(m,outer)
            for k in range(16):
                face(m,[inner[k-1],inner[k],outer[k],outer[k-1]])
    length,top,tail,hood,roof=(
        (1.84,1.52,-1.62,1.06,.44), # hatch
        (2.24,1.46,-1.58,1.12,.42), # saloon
        (2.25,1.97,-2.14,1.64,1.17), # delivery van
        (2.22,1.66,-2.04,1.05,.43), # wagon
        (2.17,1.53,-1.63,1.17,.48), # taxi
        (2.10,1.25,-1.58,1.12,.33), # coupe
    )[kind]
    if kind==4:color=paints[3]
    belt=.845 if kind==5 else 1.02 if kind==2 else .939
    box('bay',0,-.076,0,5.48,.16,2.52)
    for s in [-1,1]:
        box('line',s*2.65,.018,0,.066,.015,2.37)
        box('line',0,.018,s*1.17,5.31,.015,.066)
    shell('black',[(.19,-length+.12,length-.12,.79,.19),(.35,-length,length,.89,.16)])
    shell(color,[(.34,-length,length,.895,.16),(.68,-length,length,.918,.16),
                 (belt,-length+.09,length-.19,.855,.17)])
    rear=tail+(.53 if kind in (1,4,5) else .19)
    shell('glass',[(belt,tail,hood,.847,.135),(top,rear,roof,.692,.137)])
    shell(paints[4] if kind in (0,3) else color,[(top-.016,rear-.025,roof+.025,.704,.13),
                                                 (top+.065,rear+.038,roof-.044,.625,.18)])
    for s in (-1,1):
        for x in (-length+.67,length-.67):
            wheel(x,s)
            # Arched chrome lip.
            for j in range(10):
                def pt(k,r):
                    return (x+cos(k*pi/10)*r,.36+sin(k*pi/10)*r,.925*s)
                face('chrome',[pt(j,.36),pt(j+1,.36),pt(j+1,.39),pt(j,.39)])
        box('chrome',0,.347,.897*s,2*length-.29,.069,.026)
        box('chrome',-.25,belt-.085,.891*s,.23,.043,.053)
        box('black',.79,belt+.054,.87*s,.18,.082,.32)
        box(color,.79,belt+.099,1.019*s,.226,.122,.16)
        for x,y,width,m in [(tail+.16,rear+.16,.087,color),(-.21,-.18,.123,'black'),
                            (hood-.15,roof-.15,.098,color),(.42,.062,.047,'shine')]:
            face(m,[(x,belt,.854*s),(x+width,belt,.854*s),(y+width,top,.702*s),(y,top,.702*s)])
        if kind==2 and s==1:box(color,-1.15,1.405,.0,1.758,.946,1.715)
        if kind==3:box('black',-.72,top+.091,s*.51,2.08,.085,.081)
        box('chrome',s*length,.41,0,.12,.1,1.57)
        box('lamp',length-.044,.675,s*.582,.17,.174,.35)
        box('brake',-length+.017,.675,s*.569,.129,.19,.38)
        box('line',s*(length+.023),.548,0,.034,.139,.41)
    box('black',length-.014,.691,0,.088,.153,.681)
    if kind==4:
        box('black',-.17,top+.122,0,.3,.135,.66)
        box('lamp',-.17,top+.214,0,.29,.12,.58)

occupied=[]
for side in [-1,1]:
    for start in range(684,936,31):
        for i in range(start,min(941,start+22),3):
            if 774<=i<=804 or (side==1 and 802<=i<=886):continue
            p=street(i,side)
            if any(np.linalg.norm(p-q)<6.16 for q in occupied):continue
            if np.linalg.norm((path-p)[:,[0,2]],axis=1).min()<16.7:continue
            car(i,side,rng.randrange(6),rng.choice(paints))
            occupied.append(p)
print('Parked cars:',len(occupied))
for district,(verts,faces,slots) in meshes.items():
    mesh=bpy.data.meshes.new('Avenue parking '+str(district))
    mesh.from_pydata(verts,[],faces)
    for color in dict.fromkeys(slots):mesh.materials.append(materials[color])
    for f,m in zip(mesh.polygons,slots):f.material_index=mesh.materials.find(m)
    mesh.update()
    assert not mesh.validate()
    bpy.context.collection.objects.link(bpy.data.objects.new(mesh.name,mesh))
bpy.ops.export_scene.gltf(filepath=str(out/'cars.glb'),export_format='GLB',export_yup=True)
