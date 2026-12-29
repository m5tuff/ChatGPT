"""Bay University campus. One texture atlas and one cullable mesh per pavilion."""
from pathlib import Path
from terraces import TERRACES
import bpy, json, tempfile
import numpy as np
from PIL import Image,ImageDraw,ImageFont
root=Path(__file__).resolve().parents[1]/'GodotRacers'
P=np.array(json.loads((root/'road/path.json').read_text()))
bpy.ops.wm.read_factory_settings(use_empty=True)
widths=json.loads((root/'road/widths.json').read_text())
names=['BAY UNIVERSITY','LIBRARY','ARTS','ENGINEERING','SCIENCES','DESIGN','AUDITORIUM','STUDENT UNION',
       'MUSIC','MEDICINE','BIOLOGY','SPORTS','INNOVATION','FACULTY','LABS','OCEAN RESEARCH']
accents=['115860','0a4861','ac482c','227969']
palette=['ffffed','20354a','136380','efb742','569036','cb4439','ffdfa0','62737e',
         '5ba44c','80bf3b','e9e9d8','b86b38','e3914a','9ac849','cdd2c6','154d5a',
         '287544','83ba40','ff8391','eeeeff','fcbb3b','7ab742','d4d7da','788d95']
sheet=Image.new('RGB',(2048,1024))
draw=ImageDraw.Draw(sheet)
regions={}
for i,c in enumerate(palette):
    x=i*64
    draw.rectangle((x,0,x+63,63),'#'+c)
    regions[i]=(x+8,8,48,48)
for j,name in enumerate(names):
    x,y=j%4*512,128+j//4*160
    font=ImageFont.truetype('/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf',min(80,650//len(name)))
    draw.rectangle((x,y,x+511,y+159),'#'+accents[j%4])
    draw.rounded_rectangle((x+10,y+10,x+502,y+149),12,outline='#ffe3ac',width=4)
    draw.text((x+256,y+76),name,fill='#fffada',font=font,anchor='mm')
    regions[24+j]=(x+2,y+2,508,156)
for j in range(8):
    x=j*256
    regions[40+j]=(x+1,769,254,254)
    # Reflect the sky, distant skyline and diagonal sun glints in insulated glass.
    for y in range(256):
        draw.line((x,y+768,x+255,y+768),(92-y//4,198-y//3,222-y//3))
    for k in range(12):
        a=x+21*k
        draw.rectangle((a,1022-((k*13+j*31)%65),a+21,1023),'#256789')
    for a,b in [(18,57),(65,70),(145,151)]:
        draw.polygon([(x+a,1023),(x+b,1023),(x+b+90,768),(x+a+90,768)],'#83ccdc')
    for k in range(4):
        a=x+k*64
        draw.rectangle((a,768,a+3,1023),'#1e455d')
        draw.rectangle((a+4,768,a+5,1023),'#b2dcdf')
    draw.rectangle((x,768,x+255,779),'#1a415c')
# Street-level glazing with pendant lights, wood shelves and warm interiors.
for j in range(3):
    x=1536+j*160
    regions[48+j]=(x+1,1,158,123)
    for y in range(126):
        draw.line((x,y,x+159,y),(52+y,78+y//2,105-y//4))
    for k in range(2):
        a=x+39+80*k
        draw.line((a,0,a,24+6*j),'#253346',2)
        draw.ellipse((a-17,21+j*6,a+17,30+j*6),'#ffedab')
        draw.rectangle((a-29,71,a+30,106),'#573d39')
        for n in range(8):
            draw.rectangle((a-26+n*7,74+(n*j)%7,a-22+n*7,91),['#cc8a56','#f7bc6c','#865341'][n%3])
    for a in range(0,160,40):
        draw.rectangle((x+a,0,x+a+3,125),'#1c344b')
        draw.polygon([(x+a+4,106),(x+a+18,100),(x+a+38,0),(x+a+31,0)],'#718287')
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
def save(name):
    mesh=bpy.data.meshes.new(name)
    mesh.from_pydata(verts,[],faces)
    mesh.materials.append(mat)
    mesh.uv_layers.new().data.foreach_set('uv',np.asarray(uv,dtype='f').ravel())
    bpy.context.collection.objects.link(bpy.data.objects.new(name,mesh))

def pavilion(j,w,levels,i_site):
    # Wrap every floor with a glass curtain wall and projecting sun shades.
    h=levels*3.65
    style=j%4
    box(1,0,(h-5)*.5,-6,w,h+5,12)
    for k in range(levels):
        y=3.65*k
        for sign in (-1,1):
            count=round(w/6)
            for a in range(count):
                x=(a+.5)*w/count-w/2
                if sign==1: panel(48+a%3 if k==0 and 730<i_site<800 else 40+(j+k+a)%8,x,y+1.83,.035,w/count,3.65)
                if sign==-1:
                    face(41,[pt(x+b*w/count,y+v,-12.04) for b,v in [(.5,0),(-.5,0),(-.5,3.65),(.5,3.65)]])
            for a in (0,6):
                face(40+k%8,[pt(sign*(w/2+.03),y+v,-a-b) for b,v in [(0,0),(6,0),(6,3.65),(0,3.65)]][::sign])
        box(0 if style!=2 else 23,0,y+3.55,-6,w+.6,.32,13 if style!=1 else 14)
    # Planted terraces, skylights, vertical timber screens and lift core.
    box(10,0,h+.25,-6,w+1,.4,13.4)
    box(8,0,h+.47,-6,w-.4,.1,12)
    for n in range(int(w/4)):
        box(2,-w/2+n*4+2,h+.61,-8,3.4,.22,4)
        for t in range(3): box(23,-w/2+n*4+2,h+.73,-9+t,3.4,.05,.06)
    sx=(-1 if j%2 else 1)
    box(10 if style<2 else 11,sx*w*.31,h/2,-5.7,w*.24,h+2.6,13)
    for i in range(9):
        x=sx*(.197+i*.028)*w
        box(11+i%2,x,h/2,.99,.14,h+2.7,.52)
    if style in (0,2):
        for i in range(int(w*.55)):
            box(0,-sx*(w*.48-1.09*i),h/2+.25,.32,.14,h-.5,.58)
    else:
        for i in range(2,levels,2):
            box(10,-sx*w*.16,i*3.65,-4.8,w*.67,.6,13.7)
            box(16,-sx*w*.16,i*3.65+.54,1.51,w*.64,.6,.81)
    # Entrances and faculty wayfinding
    box(1,0,1.6,.41,4,3.2,.9)
    panel(42,0,1.6,.89,3.74,2.96)
    box(0,0,3.6,1.65,w*.68,.4,3.7)
    for x in (-w*.29,w*.29):
        box(10,x,1.4,2.99,.3,4,.3)
    a=min(w*.82,10)
    box(15,0,4.52,3.22,a,1.75,.41)
    panel(24+j,0,4.52,3.45,a,1.74)
    for k in range(3):
        box(10,0,.49-.13*k,1.96+k*.48,5+k*.6,.22,2.95)
    if j in (0,6,9,15):
        # Rooftop university crest wall.
        box(15,0,h+1.4,.21,10,2.35,.76)
        panel(24,0,h+1.4,.62,9.95,2.32)

def garden_pavilion(j,w,levels,storey,side,decks):
    # Recess glazing between the perimeter bands. The short elevation faces
    # the approaching camera and wraps around to the café entrance.
    h=levels*storey
    box(1,0,(h-5)*.5,-6,w,h+5,12)
    for k in range(levels):
        y=k*storey
        for sign in (-1,1):
            count=round(w/6)
            for a in range(count):
                x=(a+.5)*w/count-w/2
                glass=48+a%3 if not k else 40+(j+k+a)%8
                if sign==1:
                    panel(glass,x,y+storey*.5,.04,w/count,storey)
                else:
                    face(41,[pt(x+b*w/count,y+v,-12.04) for b,v in
                             [(.5,0),(-.5,0),(-.5,storey),(.5,storey)]])
            for a in (0,6):
                glass=48+a//6 if not k else 40+(j+k+a)%8
                face(glass,[pt(sign*(w/2+.04),y+v,-a-b) for b,v in
                            [(0,0),(6,0),(6,storey),(0,storey)]][::sign])
        box(0,0,y+storey-.12,-6,w+.88,.36,12.95)
        box(1,0,y+storey-.36,-6,w+.56,.12,12.64)
    for x in np.linspace(-w/2,w/2,round(w/3)+1):
        box(1,x,h/2,.095,.092,h,.15)
    for z in range(-12,1,3):
        box(1,side*(w/2+.09),h/2,z,.17,h,.11)
    # A full-height timber stair core at the corner and thin return fins.
    x=side*(w/2-1.42)
    box(11,x,h/2,.46,2.85,h+.56,1.14)
    for a in range(9):
        box(12 if a%2 else 11,x-1.32+a*.33,h/2,1.23,.145,h+.76,.59)
    for a in range(5):
        box(11,side*(w/2+.33),h/2,.81-a*.38,.7,h+.76,.16)
    box(10,0,h+.14,-6,w+1,.33,13)
    box(8,0,h+.34,-6,w-.4,.1,11.8)
    # Sliding doors at the street entrance and on the upper galleries.
    for k in (0,*decks):
        if k==levels: continue
        y=k*storey
        panel(45,0,y+1.53,.21,3.54,3.06)
        for x in (-1.78,0,1.78):
            box(1,x,y+1.54,.29,.12,3.08,.14)
        box(1,0,y+3.09,.29,3.7,.16,.14)
        for x in (-.22,.22):
            box(10,x,y+1.35,.41,.054,.78,.08)
    panel(24+j,-side*w*.3,2.5,.18,4,1.13)

# Larger plots on the outside curve. The eastern botanical gardens stay open.
occluders=[]
plots={
    -1:[(679,16,0,3),(712,13,1,6),(745,20,2,2),(773,12,3,5),
        (817,15,4,7),(847,18,5,3),(888,16,6,2),(911,17,7,5),(936,21,8,3),
        (970,24,5,4),(990,25,11,2),(1010,21,8,3),(1030,24,12,6),(1050,18,14,4)],
     1:[(681,22,9,5),(705,28,6,2),(731,23,10,4),(753,20,11,2),
        (774,24,12,7),(796,21,1,3),(896,20,13,3),(920,17,14,6),(940,10,15,4),
        (989,11,10,3),(1024,10,4,5),(1049,13,13,3)]}
for side,sites in plots.items():
    verts,faces,uv=[],[],[]
    def lawn(i,d,h):
        return P[i]+side*R[i]*(d+widths[i]-11)+up*h
    for i in range(666,954):
        if side==1 and 804<i<881: continue
        for a,b,c in [(17.8,20.5,10),(20.5,38,8 if i//4%2 else 21)]:
            face(c,[lawn(k,d,.17) for k,d in [(i,a),(i,b),(i+1,b),(i+1,a)]][::side])
        face(7,[lawn(k,38,h) for k,h in [(i,.17),(i,-10),(i+1,-10),(i+1,.17)]][::side])
        if i%7==0 and abs(i-790)>5:
            Z=-R[i]*side
            X=-F[i]*side
            O=lawn(i,22,0)
            box(10,0,.26,0,4,.62,1.65)
            box(16,0,.82,0,3.87,.55,1.51)
            for n in range(9):
                box(18+(i+n)%3,n*.411-1.65,1.09,.38*np.sin(n),.28,.25,.3)
    save('Avenue gardens '+str(side))
    for i,w,j,levels in sites:
        verts,faces,uv=[],[],[]
        Z=-R[i]*side
        X=-F[i]*side
        O=P[i]-Z*(24 if i<960 else 18)
        storey=3.65
        if i in TERRACES:
            wall_side,w,levels,storey,decks=TERRACES[i]
            assert wall_side==side
        h=storey*levels
        occluders.append([pt(0,(h-5)*.5,-6).tolist(), Z.tolist(), [w-1,h+4,11]])
        if i in TERRACES:
            garden_pavilion(j,w,levels,storey,side,decks)
        else:
            pavilion(j,w,levels,i)
        save('Avenue '+names[j]+' '+str(i))
(root/'road/campus_boxes.json').write_text(json.dumps(occluders))
bpy.ops.export_scene.gltf(filepath=str(root/'boulevard.glb'),export_format='GLB',export_yup=True)
