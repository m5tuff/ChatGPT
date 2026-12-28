"""Small commercial buildings along both sides of the Bay Walk."""
from pathlib import Path
import bpy, json, tempfile
import numpy as np
from PIL import Image,ImageDraw,ImageFont
root=Path(__file__).resolve().parents[1]/'GodotRacers'
P=np.array(json.loads((root/'road/path.json').read_text()))
bpy.ops.wm.read_factory_settings(use_empty=True)
names=['MOTORS','GRAND HOTEL','GELATO','BAY CINEMA','COFFEE','FLORIST','BICYCLES','RECORDS','BAKERY','POST','BOOKS','MARKET','DINER','MUSEUM','PIZZA','STUDIO']
accents=['165b84','14374e','f76375','b92340','805039','318063','f08b25','704196']
walls=['c78558','efd69e','80c6bb','385678','b96043','fff2cb','669db0','f0a798']
palette=['fff3d8','253346','356082','eca737','607c37','cb4439','ffdfa0','56627e']+accents+walls
sheet=Image.new('RGB',(2048,1024))
draw=ImageDraw.Draw(sheet)
regions={}
for i,c in enumerate(palette):
    x=i*64
    draw.rectangle((x,0,x+63,63),'#'+c)
    regions[i]=(x+8,8,48,48)
for j,name in enumerate(names):
    x,y=j%4*512,128+j//4*160
    font=ImageFont.truetype('/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf',min(88,625//len(name)))
    draw.rectangle((x,y,x+511,y+159),'#'+accents[j%8])
    draw.rounded_rectangle((x+10,y+10,x+502,y+149),12,outline='#ffe3ac',width=4)
    draw.text((x+256,y+76),name,fill='#fffada',font=font,anchor='mm')
    regions[24+j]=(x+2,y+2,508,156)
for j in range(8):
    x=j*256
    regions[40+j]=(x+1,769,254,254)
    for y in range(256):
        draw.line((x,y+768,x+255,y+768),(35+y//6,65+y//4,99+y//4))
    for k in range(3):
        a=x+85*k
        draw.rectangle((a,768,a+4,1023),'#283a55')
        draw.rectangle((a+5,769,a+81,796),'#263651')
        if (j+k)%3:
            for n in range(800,820+(37*j+15*k)%95,5):
                draw.line((a+6,n,a+81,n),'#94b1bf',3)
        else:
            draw.rectangle((a+12,790,a+72,794),'#ffdf97')
        draw.rectangle((a+6,970,a+81,1022),'#25425d')
        for n in range(4):
            draw.rectangle((a+8+n*18,961-(k+j+n*3)%11,a+21+n*18,972),'#415768')
temp=tempfile.TemporaryDirectory()
file=Path(temp.name)/'bay_shops.png'
sheet.save(file)
mat=bpy.data.materials.new('Shopfronts')
mat.use_nodes=True
nodes=mat.node_tree.nodes
tex=nodes.new('ShaderNodeTexImage')
tex.image=bpy.data.images.load(str(file))
mat.node_tree.links.new(tex.outputs['Color'],nodes.get('Principled BSDF').inputs['Base Color'])
up=np.array([0,1,0])
F=np.roll(P,-1,0)-np.roll(P,1,0)
F[:,1]=0
F/=np.linalg.norm(F,axis=1)[:,None]
R=np.cross(F,up)
def face(c,points):
    x,y,w,h=regions[c]
    n=len(verts)
    faces.append(tuple(range(n,n+4)))
    for (a,b,d),(u,v) in zip(points,[(0,1),(1,1),(1,0),(0,0)]):
        verts.append((a,-d,b))
        uv.append(((x+w*u)/2048,1-(y+h*v)/1024))
def pt(x,y,z):
    return O+X*x+up*y+Z*z
def panel(c,x,y,z,w,h):
    face(c,[pt(x+a*w,y+b*h,z) for a,b in [(-.5,-.5),(.5,-.5),(.5,.5),(-.5,.5)]])
def box(c,x,y,z,w,h,d):
    a=pt(x,y,z)
    corners=[a+i*w*.5*X+j*h*.5*up+k*d*.5*Z for k in [1,-1] for j in [-1,1] for i in [-1,1]]
    for indices in [(0,1,3,2),(5,4,6,7),(4,0,2,6),(1,5,7,3),(2,3,7,6),(4,5,1,0)]:
        face(c,[corners[n] for n in indices])
def building(j,w):
    style=j%6
    levels=[3,7,2,4,3,2][style]
    wall=16+j%8
    hue=8+j%8
    height=5+3.3*levels
    box(wall,0,(height-4)/2,-6,w,height+4,12)
    box(0,0,4.96,-6,w+.6,.41,12.85)
    box(0,0,height,-6,w+.5,.4,12.7)
    box(1,0,height+.28,-6,w,.17,12.3)
    for s in (-1,1):
        box(0,s*(w/2-.28),2.3,.14,.56,4.9,.45)
        panel(40+j%8,s*w*.285,1.98,.08,w*.32,3.55)
        box(hue,s*w*.285,.34,.3,w*.34,.57,.6)
    box(1,0,1.9,.1,w*.203,3.8,.22)
    panel(42,0,1.86,.24,w*.17,3.42)
    box(0,0,1.86,.26,.065,3.42,.09)
    box(hue,0,4.15,.42,w-.95,1.2,.88)
    panel(24+j,0,4.15,.88,min(w-1,5.3),1.21)
    for k in range(levels):
        y=6.7+3.3*k
        count=4 if style in [0,2,4] else 3
        for n in range(count):
            x=(n-(count-1)*.5)*w/count
            a=w/count*(.66 if style in [0,4,5] else .9)
            box(0,x,y,.071,a+.23,2.52,.2)
            panel(40+(n+j+k)%8,x,y,.18,a,2.26)
            if style in [0,2,5]:
                box(0,x,y-1.23,.38,a+.43,.23,.87)
                box(4,x,y-.97,.51,a,.42,.51)
            if style==4:
                box(1,x,y-.76,.77,a+.32,.1,.09)
                for b in (-.5,0,.5): box(1,x+b*a,y-1,.77,.07,.63,.08)
        if style in [1,3]:
            box(0,0,y+1.53,.1,w+.5,.33,.79)
    if style in [0,2,4,5]:
        for n in range(19):
            x=(n-9)*(w-.7)/19
            a=(w-.7)/38
            c=hue if n%2==0 else 0
            face(c,[pt(x-a,3.02,1.55),pt(x+a,3.02,1.55),pt(x+a,3.56,.16),pt(x-a,3.56,.16)])
            box(c,x,2.91,1.55,2*a,.24,.1)
        if style in [0,4]:
            for n in range(9): box(7,0,height+.34+n*.34,-6,w+.61-.51*n,.36,12.9-n*1.1)
            box(wall,w*.31,height+2.6,-4,1.1,4,1.1)
    else:
        for s in [-1,1]:
            for n in range(3):
                box(3,s*(w/2-.06-n*.24),height*.5+3,.52,.12,height-3-n,.62)
        box(hue,0,3.22,.91,w-.4,.52,2.5)
        for n in range(29):box(6,(n-14)*(w-.92)/29,3.22,2.19,.18,.18,.09)
        if style==3:
            box(hue,0,9,.95,1.85,8,1.9)
            for n in range(7):box(3,0,6+n,1.92,1.73,.19,.14)
        else:
            for n in range(3): box(wall,0,height+1.4+n*2.7,-6,w*(.8-.2*n),2.7,9-n*2)
            box(3,0,height+11,-6,.23,8,.23)
for side in [-1,1]:
    verts,faces,uv=[],[],[]
    for i in range(666,951):
        if side==1 and 804<i<881: continue
        face(7,[P[k]+side*R[k]*d+up*.08 for k,d in [(i,17),(i,28),(i+1,28),(i+1,17)]][::side])
    for n,i in enumerate(range(678,947,18)):
        if side==1 and 800<i<886: continue
        Z=-R[i]*side
        X=-F[i]*side
        O=P[i]-Z*21
        width=min(19,np.linalg.norm(P[i+9]-21*R[i+9]*-side-P[i-9]-21*R[i-9]*side)*.9)
        if width>8: building((n*5+(7 if side>0 else 0))%16,width)
    mesh=bpy.data.meshes.new('Boulevard')
    mesh.from_pydata(verts,[],faces)
    mesh.materials.append(mat)
    mesh.uv_layers.new().data.foreach_set('uv',np.asarray(uv,dtype='f').ravel())
    bpy.context.collection.objects.link(bpy.data.objects.new('Promenade',mesh))
bpy.ops.export_scene.gltf(filepath=str(root/'boulevard.glb'),export_format='GLB',export_yup=True)
