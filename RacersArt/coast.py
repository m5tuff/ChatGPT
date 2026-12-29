"""Generate Sunset Drive, the Deco waterfront and amusement pier with Blender 5.3."""
from math import sin,cos,tau,pi
from pathlib import Path
import json, random, tempfile
import bpy
import numpy as np
from PIL import Image,ImageDraw,ImageFont

root=Path(__file__).resolve().parents[1]/'GodotRacers'
P=np.array(json.loads((root/'road/path.json').read_text()))
up=np.array([0.,1.,0.])
F=np.roll(P,-1,0)-np.roll(P,1,0)
F[:,1]=0
F/=np.linalg.norm(F,axis=1)[:,None]
R=np.cross(F,up)
rng=random.Random(1412)
bpy.ops.wm.read_factory_settings(use_empty=True)
# One atlas shared by all district blocks. Keep a gutter around each sprite.
palette=dict(white='fff9ed',cream='ffe5a8',lemon='ffc226',honey='e49841',coral='ff505b',
             mint='29d9bf',ocean='138dc1',blue='3257be',plum='9045b2',rose='ed4381',
             slate='294766',ink='16233e',wood='ad674a',cedar='804036',fern='25834c',
             spring='6dbf4a',lime='a6d649',stone='e5e0d6',sand='ffda91',foam='c5fff9',
             reef='10b6bc',aqua='57e1d5',sea='129eba',sky='95ddf1',blush='ffafa0',
             melon='ff9770',lilac='c3b9fb',seafoam='99ead1',sun='ffcf65',peach='ffd3b4')
paints=['coral','ocean','mint','plum','rose','blue','lemon']
shops=['GELATO','SPLASH','MOJITO','MARINA','ALOHA','ARCADE','SUNSET','HOTEL']
sheet=Image.new('RGB',(2048,1024))
draw=ImageDraw.Draw(sheet)
regions={}
for j,(name,hexcode) in enumerate(palette.items()):
    x=j*64
    draw.rectangle((x,0,x+63,63),'#'+hexcode)
    regions[name]=(x+14,14,36,36)
for j,name in enumerate(shops):
    x,y=j%4*512,64+j//4*128
    draw.rectangle((x,y,x+511,y+127),'#'+palette[paints[j%7]])
    draw.rounded_rectangle((x+10,y+9,x+502,y+119),20,outline='#fffbe9',width=4)
    font=ImageFont.truetype('/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf',79)
    draw.text((x+256,y+64),name,font=font,fill='#fffbe9',anchor='mm')
    regions[name]=(x+3,y+3,506,122)
for j in range(4):
    x=j*512
    # Long strips of shaded glazing with blinds, ribs and glints.
    regions[j]=(x+3,323,506,330)
    for k in range(6):
        for row in range(4):
            a,b=x+k*85,320+84*row
            draw.rectangle((a,b,a+86,b+84),'#2f4961')
            base=[(35,119,150),(27,80,124),(37,123,136),(56,73,125)][j]
            for t in range(76):
                draw.line((a+3,b+t+3,a+81,b+t+3),tuple(v+int(.63*t) for v in base))
            draw.polygon([(a+4,b+5),(a+29,b+5),(a+80,b+56),(a+80,b+77),(a+76,b+77)],fill='#80bacb')
            draw.line((a+43,b,a+43,b+84),'#335876',width=4)
            if (k+2*row+j)%4==0:
                for t in range(4,37,5):
                    draw.line((a+4,b+t,a+80,b+t),'#ddebea',width=4)
            if (k+row+j)%5==0: draw.line((a+8,b+9,a+34,b+9),'#ffdf95',5)
            draw.rectangle((a,b+80,a+86,b+84),'#f4e3d2')
# Sand, paving and rippled shallows.
for n,name in enumerate(['sand','stone','reef','sea']):
    x=n*512
    draw.rectangle((x,660,x+511,1023),'#'+palette[name])
    regions[name]=(x+3,663,506,358)
    if name=='stone':
        for a in range(0,512,64): draw.line((x+a,660,x+a,1023),'#bfb9ab',2)
        for a in range(660,1023,60): draw.line((x,a,x+511,a),'#bfb9ab',2)
    elif name=='sand':
        for _ in range(11000):
            a,b=rng.randrange(510),rng.randrange(660,1022)
            draw.rectangle((x+a,b,x+a+1,b+1),rng.choice(['#f8cb7d','#ffe8b6']))
    else:
        for _ in range(310):
            a,b=rng.randrange(451),rng.randrange(660,1022)
            draw.line((x+a,b,x+a+rng.randrange(5,60),b),rng.choice(['#61d6d1','#96efe0','#188fac']),2)

# Carve a timber tile and a gateway placard out of the paving atlas.
regions['stone']=(515,663,248,358)
regions['plank']=(771,663,250,220)
for j in range(5):
    y=660+45*j
    draw.rectangle((768,y,1023,y+44),'#96503c')
    draw.rectangle((770,y+1,1022,y+42),['#df916a','#eaa66a','#d98952','#eda976','#e39969'][j])
    for x in (777,1017): draw.ellipse((x-2,y+18,x+2,y+22),'#724746')
    for k in range(3):
        draw.line((800+j*11, y+7+k*11, 1000-j*9, y+9+k*11),'#d68c5c',2)
regions['PIER']=(771,906,250,56)
draw.rectangle((768,889,1023,984),'#c83355')
draw.text((897,934),'SUNSET PIER',font=ImageFont.truetype('/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf',31),fill='#fff5c3',anchor='mm')
tmp=tempfile.TemporaryDirectory()
atlas=Path(tmp.name)/'boardwalk.png'
sheet.save(atlas)
mat=bpy.data.materials.new('Sunset')
mat.use_nodes=True
nodes=mat.node_tree.nodes
tex=nodes.new('ShaderNodeTexImage')
tex.image=bpy.data.images.load(str(atlas))
shader=nodes.get('Principled BSDF')
shader.inputs['Roughness'].default_value=.65
mat.node_tree.links.new(tex.outputs['Color'],shader.inputs['Base Color'])
verts,faces,uv=[],[],[]
boxes=[]
def face(c,points,flip=False):
    x,y,w,h=regions[c]
    n=len(verts)
    idx=tuple(range(n,n+len(points)))
    faces.append(idx[::-1] if flip else idx)
    for (a,b,d),(u,v) in zip(points,[(0,1),(1,1),(1,0),(0,0)]):
        verts.append((a,-d,b))
        uv.append(((x+w*u)/2048,1-(y+h*v)/1024))
def save(name):
    if not verts: return
    mesh=bpy.data.meshes.new(name)
    mesh.from_pydata(verts,[],faces)
    mesh.materials.append(mat)
    mesh.uv_layers.new().data.foreach_set('uv',np.asarray(uv,dtype='f').ravel())
    bpy.context.collection.objects.link(bpy.data.objects.new(name,mesh))
    verts.clear()
    faces.clear()
    uv.clear()
def frame(p,front):
    global O,X,Z
    O=p
    Z=front
    X=np.cross(up,Z)
def pt(x,y,z):
    return O+X*x+up*y+Z*z
def panel(c,x,y,z,w,h):
    face(c,[pt(x+a*w,y+b*h,z) for a,b in [(-.5,-.5),(.5,-.5),(.5,.5),(-.5,.5)]])
def box(c,x,y,z,w,h,d):
    p=pt(x,y,z)
    q=[p+X*i*w*.5+up*j*h*.5+Z*k*d*.5 for k in [1,-1] for j in [-1,1] for i in [-1,1]]
    for ids in [(0,1,3,2),(5,4,6,7),(4,0,2,6),(1,5,7,3),(2,3,7,6),(4,5,1,0)]:
        face(c,[q[k] for k in ids])
def beam(c,start,end,r,s=None,n=6):
    axis=end-start
    axis/=np.linalg.norm(axis)
    a=np.cross(axis,up if abs(axis[1])<.9 else X)
    a/=np.linalg.norm(a)
    b=np.cross(axis,a)
    ring=[a*cos(t*tau/n)+b*sin(t*tau/n) for t in range(n+1)]
    for p,q in zip(ring,ring[1:]):
        face(c,[start+p*r,start+q*r,end+q*(s or r),end+p*(s or r)])
def hotel(name,w,floors,style):
    color=paints[shops.index(name)%7]
    plaster=rng.choice(['blush','peach','seafoam','lilac','sun','white'])
    h=5+3.45*floors
    d=13
    box(plaster,0,h/2-2,-d/2,w,h+4,d)
    boxes.append([pt(0,h/2-2,-d/2).round(3).tolist(),Z.round(5).tolist(),[w-.6,h+3,d-.6]])
    panel(1,0,1.9,.05,w-.65,3.8)
    for side in (-1,1):
        box('white',side*w*.43,2,.29,.45,4,.65)
        # Recessed windows continue around both side walls.
        face(style,[pt(side*(w*.5+.03),y,z) for y,z in [(4,-.6),(4,-d+.6),(h-.4,-d+.6),(h-.4,-.6)]],side<0)
    box('white',0,4,.4,w+.7,.35,2.4)
    box(color,0,4.35,.97,w+.72,.37,1.3)
    panel(name,0,4.65,1.65,min(7.5,w*.8),1.81)
    for f in range(0,floors,3):
        high=min(floors-f,3)*3.45
        panel(style,0,5+f*3.45+high*.5,.1,w-1.6,high-.6)
    if style in (0,2):
        for f in range(floors+1):
            box('white',0,5+3.45*f,.46,w+.1,.33,1.41)
            if f<floors:
                box(color if f%2 else 'sky',0,5.57+3.45*f,1.05,w-.65,.77,.13)
    else:
        for a in range(5): box('white',w*(a-2)*.23,h*.5+2.6,.45,.43,h-4,.96)
    box('white',0,h,-d/2,w+.9,.5,d+1)
    if style==2:
        for i in range(3): box(color if i%2 else 'cream',0,h+.5+i*.67,-d/2,w-i*2,.7,d-.4*i)
        box('lemon',0,h+2.4,-d*.5,.32,5,.32)
    elif style==1:
        box(plaster,0,h+2,-d/2,w*.68,4,d*.66)
        box(color,0,h+4,-d/2,w*.71,.35,d*.7)
    else:
        box('fern',0,h+.57,-d*.5,w*.89,.64,d*.75)
        box('white',-w*.31,h*.5+3,.89,1.65,h-1,1.17)
        box(color,-w*.31,h*.5+3,1.55,.56,h-2,.09)
def parasol(i,d):
    frame(P[i]+R[i]*d-up*(.34+.055*(d-15)), -R[i])
    paint=rng.choice(paints)
    r=rng.uniform(1.7,2.4)
    h=rng.uniform(2.2,2.7)
    beam('cream',pt(0,-.45,0),pt(0,h,0),.065,n=4)
    for n in range(10):
        a,b=[j*tau/10 for j in (n,n+1)]
        p,q=[pt(r*cos(t),h-.71,r*sin(t)) for t in (a,b)]
        c=paint if n%2 else 'white'
        face(c,[pt(0,h,0),q,p])
        face(c,[p,q,(p+q)*.5-up*.23])
    for s in (-1,1):
        box('white',s*.81,.38,0,1,.13,2.28)
        box(paint,s*.81,.46,0,.8,.04,2.1)
def station():
    for a in [-1,1]:
        for b in [-1,1]: box('white',1.45*a,.69,1.45*b,.21,3.9,.21)
    box('coral',0,2.64,0,4.8,.32,4.8)
    box('white',0,3.41,0,3.7,1.23,3.7)
    box('ocean',0,4.42,0,3.7,.98,3.7)
    box('coral',0,5,0,4.66,.25,4.66)
    box('coral',0,3.41,1.91,.26,.91,.06)
    box('coral',0,3.41,1.91,.91,.26,.06)
    box('white',0,6,0,.09,2.3,.09)
    box('lemon',.82,6.6,0,1.6,.89,.06)
def edge(i,s,d,h):
    return P[i]+R[i]*s*d+up*h
def ground(i,s):
    beach=s==1 and i>=1350
    profile=[(9.34,.04,'stone'),(14,.04,'stone')]
    if s==1 and 1382<=i<1542:
        for a,b,c in [(7,12.3,'sand'),(12.3,21,'sand'),(21,29,'sand'),(29,32,'sand'),
                      (32,33.2,'foam'),(33.2,38,'reef'),(38,48,'sea'),(48,53,'sea')]:
            def shore(k,d):
                weight=max(0,min(1,(d-12.3)/19.7))
                y=(-2.82-P[k,1])*weight-.013*max(0,d-32)/2
                return edge(k,s,d,y)
            face(c,[shore(i,a),shore(i,b),shore(i+1,b),shore(i+1,a)])
        return
    if beach:
        profile+=[(15.1,.035,'sand'),(24,-.58,'sand'),(32,-2,'foam'),(33.1,-2.14,'reef'),(41,-2.65,'sea'),(52,-2.84,'sea')]
    else:
        profile+=[(20,.04,'stone'),(32,-.62,'fern'),(39,-7,'fern')]
    for (a,y,c),(b,h,_) in zip(profile,profile[1:]):
        face(c,[edge(k,s,d,t) for k,d,t in [(i,a,y),(i,b,h),(i+1,b,h),(i+1,a,y)]],s<0)
    if i==1350 and s==1:
        face('sand',[edge(i,s,d,t) for d,t in [(14,.04),(32,-.62),(32,-3),(14,-3)]])
def yacht(i,d):
    p=P[i]+R[i]*d
    p[1]=-3
    frame(p,-R[i])
    a=rng.choice(paints)
    box(a,0,.64,0,11,1.65,3.85)
    box('white',0,1.54,0,11.38,.33,4.06)
    box('cream',0,8,0,.18,14,.18)
    for sign in (-1,1):
        peak=pt(0,15,0)
        left=pt(0,2.05,0)
        right=pt(sign*5.2,2.05,0)
        for t,u,c in [(0,.2,'white'),(.2,.33,a),(.33,.38,'white'),(.38,.47,a),(.47,.99,'cream')]:
            face(c,[p*(1-r)+peak*r for p,r in [(left,t),(right,t),(right,u),(left,u)]])
    box(a,1,14.55,0,2,.8,.12)
def pier(i):
    # A cantilevered boardwalk and a sixteen-car observation wheel.
    frame(P[i]+R[i]*38, F[i]*-.8-R[i]*.6)
    # Circular wheel island, shared footprint with track.gd.
    beam('ocean',pt(0,-1,0),pt(0,.82,0),12,n=32)
    beam('white',pt(0,.82,0),pt(0,1.02,0),12,n=32)
    for j in range(32):
        a,b=j*tau/32,(j+1)*tau/32
        face('wood',[pt(0,1.02,0),pt(12*cos(b),1.02,12*sin(b)),pt(12*cos(a),1.02,12*sin(a))])
    for x in range(-8,9,4):
        for z in (-6,6):
            box('cedar',x,-2,z,.49,5,.49)
            box('white',x,.92,z,.23,1.57,.23)
    for z in (-6,6): box('white',0,1.61,z,17,.18,.18)
    center=pt(0,18,0)
    for s in (-1,1):
        for x in (-8,8):
            beam('ocean',pt(x,0,4.6*s),pt(0,18,s),.76,.38,n=8)
        prev=None
        for j in range(33):
            a=j*tau/32
            curr=pt(14*cos(a),18+14*sin(a),s)
            if prev is not None: beam('white',prev,curr,.29,n=5)
            if j%2==1:
                beam('cream',center,curr,.12,n=4)
                if s==1:
                    x=14*cos(a)
                    y=18+14*sin(a)
                    c=paints[(j//2)%7]
                    box(c,x,y-1.42,0,2.39,1.26,2.81)
                    box('sky',x,y-.45,0,2.28,.97,2.56)
                    box(c,x,y+.09,0,2.61,.3,2.84)
            prev=curr
        box('lemon',0,18,s*1.35,3.6,3.6,1.1)
        box('coral',0,18,s*1.94,1.9,1.9,.14)
    save('Pier')

def midway():
    # Keep the optional midway fence and islands aligned with track.gd.
    width=quay_width
    def mark(i,d,y=0):
        return P[i]+R[i]*d+up*y
    def rim(i,y=0):
        return mark(i,width(i),y)
    for i in range(1542,1640):
        # Planked deck over the water, with a turquoise inlay along the road.
        for j in range(12):
            def deck(k,d):
                return mark(k,7+(width(k)-7)*d/12)
            face('plank',[deck(i,j),deck(i,j+1),deck(i+1,j+1),deck(i+1,j)])
        a,b=rim(i),rim(i+1)
        face('cedar',[a,b,b-6*up,a-6*up])
        if 1556<=i<1564: continue
        beam('ocean',a+.31*up,b+.31*up,.32,n=4)
        beam('cream',a+up,b+up,.12,n=5)
        if i%2==0:
            beam('coral',a-up,a+1.15*up,.21)
            beam('cream',a+1.12*up,a+1.26*up,.23,.09)
        if width(i)>8.5 and width(i+1)>8.5:
            for d,c,w in [(7,'ocean',.46),(7.46,'lemon',.13)]:
                face(c,[mark(k,s,.012) for k,s in [(i,d),(i,d+w),(i+1,d+w),(i+1,d)]])
    save('Midway promenade')
    def drum(x,y,z,r,h,c,n=20):
        base=pt(x,y,z)
        top=base+h*up
        beam(c,base,top,r,n=n)
        for k in range(n):
            a,b=k*tau/n,(k+1)*tau/n
            face(c,[top,top+r*(cos(b)*X+sin(b)*Z),top+r*(cos(a)*X+sin(a)*Z)])
    def roof(h,r,c):
        for j in range(16):
            p,q=[pt(cos(a)*r,h,sin(a)*r) for a in (j*tau/16,(j+1)*tau/16)]
            color='white' if j%2 else c
            face(color,[pt(0,h+r*.6,0),q,p])
            face(color,[p,q,(p+q)*.5-up*.56])
            beam('lemon',p-up*.46,p-up*.29,.10)
    def pennants(a,b):
        for j in range(16):
            p,q=[a+(b-a)*t-up*sin(pi*t) for t in (j/16,(j+1)/16)]
            beam('slate',p,q,.032,n=4)
            m=(p+q)*.5
            for flip in [True,False]:
                face(paints[j%7],[m*.2+p*.8,m*.2+q*.8,m-up*.82],flip)
    for i in [1556,1570,1584,1598,1612,1626]:
        frame(mark(i,12.3),-R[i])
        drum(0,-.2,0,1.65,.62,'cream',12)
        drum(0,.42,0,1.50,.22,'fern',12)
        if i<1626:
            pennants(pt(0,5,0),mark(i+14,12.3,5))
    # Broad arched marquee. Both spans rest on palm planters, leaving
    # multiple clear openings along the entire road.
    for i in [1563,1605]:
        frame(mark(i,12.3),-R[i])
        box('blue',0,5.55,0,11.4,2.38,.42)
        box('lemon',0,5.55,.24,11.16,2.15,.1)
        panel('PIER',0,5.55,.30,10.72,1.92)
        for end in [-1,1]:
            for j in range(13):
                drum(j*.87-5.22,5.5+end*1.14,.28,.086,.18,'cream',6)
    save('Midway arrivals')
    # Candy-striped kiosks and bunches of helium balloons.
    for i,d,r,label,paint in [(1563,21,2.4,'GELATO','coral'),(1618,27,3.2,'SPLASH','mint')]:
        frame(mark(i,d),-F[i])
        drum(0,-.19,0,r,.5,'cream')
        drum(0,.2,0,r*.91,1.12,paint)
        drum(0,1.28,0,r*.98,.13,'lemon')
        drum(0,1.42,0,r*.48,2.15,'ink')
        for side in (-1,1):
            box('white',0,2.29,r*.49*side,r,.53,.13)
            for x in (-1,1):
                box('cream',r*.62*x,2.17,r*.62*side,.14,2.16,.14)
        roof(3.64,r,paint)
        panel(label,0,3.18,r+.01,r*1.4,r*.34)
        for j in range(5):
            p=pt(cos(j*1.24)*1.24,5.32+r+sin(j*3.1)*.86,sin(j*1.24)*1.24)
            beam('white',pt(0,3.8,0),p,.015,n=3)
            for h,k,a,b in [(-.93,-.33,.06,.64),(-.33,.27,.64,.71),(.27,.71,.71,.48),(.71,.89,.48,.06)]:
                beam(paints[j],p+h*up,p+k*up,a,b,8)
    save('Midway booths')
    # Carousel, with suspended enamel race cars.
    frame(mark(1600,25),-R[1600])
    drum(0,-.3,0,7,.82,'coral',32)
    drum(0,.52,0,6.95,.16,'lemon',32)
    drum(0,.68,0,6.9,.18,'wood',32)
    drum(0,.86,0,1.7,4.87,'ocean')
    for j in range(12):
        a=j*tau/12
        h=1.69+.38*cos(j*pi)
        pos=pt(5.1*cos(a),0,5.1*sin(a))
        beam('lemon',pos,pos+up*6.28,.071)
        frame(pos,F[1600]*cos(a)+R[1600]*sin(a))
        box(paints[j%7],0,h,0,2.04,.59,1.06)
        box('cream',-.27,h+.36,0,1.14,.23,1.08)
        box('sky',-.25,h+.6,0,.94,.33,.94)
        for s in (-1,1):
            for x in (-.68,.68):
                beam('ink',pt(x,h-.17,s*.46),pt(x,h-.17,s*.62),.33,n=10)
                beam('white',pt(x,h-.17,s*.62),pt(x,h-.17,s*.64),.16,n=8)
        frame(mark(1600,25),-R[1600])
    roof(6.7,7.3,'coral')
    drum(0,10.76,0,.16,2.5,'lemon')
    box('coral',1.23,12.5,0,2.4,1.43,.1)
    save('Sunset carousel')

def smooth(t):
    t=min(1,max(0,t))
    return t*t*(3-2*t)

def quay_width(i):
    # Race edge curves inland past the wheel, leaving space for the fair.
    return 7+(59-27*smooth((i-1564)/58))*smooth(min((i-1542)/22,(1640-i)/20))

def terrace(i,d):
    return edge(i,1,quay_width(i)+d,.08)

def seawall(a,b):
    for h,k,c in [(0,-.48,'cream'),(-.48,-2.5,'slate'),(-2.5,-5,'ink')]:
        face(c,[a+h*up,b+h*up,b+k*up,a+k*up])

def promenade():
    for i in range(1564,1622):
        for d in range(0,18,3):
            face('stone' if d in [0,15] else 'plank',
                 [terrace(i,d),terrace(i,d+3),terrace(i+1,d+3),terrace(i+1,d)])
        a,b=terrace(i,18),terrace(i+1,18)
        seawall(a,b)
        beam('ocean',a+.55*up,b+.55*up,.47,n=4)
        beam('white',a+up,b+up,.12)
    seawall(terrace(1564,0),terrace(1564,18))
    seawall(terrace(1622,18),terrace(1622,0))
    save('Gelato walk')
    concessions()

def harbor():
    global berth
    def cubic(a,b,c,d,steps):
        return [(1-t)**3*a+3*t*(1-t)**2*b+3*t*t*(1-t)*c+t**3*d
                for t in np.arange(steps)/steps]
    a=edge(1386,1,6.8,.07)
    m=np.array([-409.,-.47,212.])
    n=np.array([-332.,-.47,219.])
    z=edge(1564,1,58,.045)
    path=np.array(cubic(a,np.array([-448.,.3,171]),np.array([-443.,-.47,205]),m,46)
                  +cubic(m,np.array([-388.,-.47,217]),np.array([-355.,-.47,219]),n,39)
                  +cubic(n,np.array([-309.,-.47,217]),z-F[1564]*13,z,28)+[z])
    (root/'road/bridge.json').write_text(json.dumps(path.round(5).tolist(),separators=(',',':')))
    f=np.gradient(path,axis=0)
    f[:,1]=0
    f[-1]=F[1564]
    f/=np.linalg.norm(f,axis=1)[:,None]
    right=np.cross(f,up)
    def mark(i,d,y=0):
        return path[i]+right[i]*d+up*y
    def strip(i,d1,d2,h,c):
        face(c,[mark(i,d1,h),mark(i,d2,h),mark(i+1,d2,h),mark(i+1,d1,h)])
    for i in range(len(path)-1):
        for j in range(-8,8,4): strip(i,j,j+4,0,'stone')
        if i%4<2: strip(i,-.10,.10,.023,'honey')
        for s in [-1,1]:
            for l,r,c in [(6.6,6.79,'white'),(6.94,7.44,'ocean'),(7.44,8,'cream')]:
                strip(i,*sorted((s*l,s*r)),.015,c)
            a,b=mark(i,s*8),mark(i+1,s*8)
            seawall(a,b) if s>0 else seawall(b,a)
            if i>=4:
                beam('slate',a+.36*up,b+.36*up,.48,n=4)
                beam('lemon' if i%2 else 'ink',a+.72*up,b+.72*up,.19,n=4)
                if i%4==0: beam('cream',a,a+1.05*up,.19,n=6)
    save('Marina causeway')
    # Solid outer apron and breakwater. A continuous crash barrier borders it.
    corner=np.array([-464.,-.5,268.])
    def outer(i):
        if i<=29: return np.array([-464.,-.5,155+(i-12)*113/17])
        return corner+np.array([(i-29)*54/16,0,0])
    for i in range(12,45):
        a,b=outer(i),outer(i+1)
        for j in range(6):
            def tile(k,t): return mark(k,8)*(1-t/6)+outer(k)*t/6
            face('stone',[tile(i,j),tile(i,j+1),tile(i+1,j+1),tile(i+1,j)])
        seawall(a,b)
        beam('cream',a,b,.45,n=4)
    seawall(mark(12,8),outer(12))
    seawall(outer(45),mark(45,8))
    # Beacon with a stepped gallery, lantern and striped masonry.
    frame(np.array([-454.,-.52,256.]),np.array([1.,0.,0.]))
    for h,k,r,t,c in [(0,2,6,6,'slate'),(2,7,5,4.4,'white'),(7,12,4.4,3.8,'coral'),
                      (12,17,3.8,3.2,'white'),(17,22,3.2,2.6,'coral'),(22,23,4,4,'ink'),
                      (23,23.2,4,2.4,'cream'),(23.2,26.8,2.4,2.4,'lemon'),(26.8,30,3.3,.01,'coral')]:
        beam(c,pt(0,h,0),pt(0,k,0),r,t,20)
    for j in range(12):
        x,z=2.4*cos(j*tau/12),2.4*sin(j*tau/12)
        beam('ink',pt(x,23,z),pt(x,27,z),.14)
    for x,z in [(-436,248),(-427,248),(-418,248),(-453,217),(-453,199)]:
        frame(np.array([float(x),-.55,float(z)]),np.array([0.,0.,1.]))
        for j in range(3):
            color=paints[(abs(x)+j)%7]
            box(color,0,1.6,j*4,7,3.2,3.6)
            for k in range(-3,4): box('cream',k,1.6,j*4+1.8,.11,3.18,.09)
    # Painted loading bays, wheel stops and cargo stacks.
    frame(np.array([-445.,-.36,238.]),np.array([0.,0.,1.]))
    for x in range(-14,28,8):
        box('honey',x,0,13,.22,.025,23)
        box('cream',x+3.9,0,24,7.8,.025,.24)
        box('slate',x+3.9,.16,23,4.8,.42,.48)
    for x,z in [(-454,233),(-441,224)]:
        frame(np.array([float(x),-.50,float(z)]),np.array([1.,0.,0.]))
        for j in range(3):
            for k in range(2 if j==0 else 1):
                box('honey',j*2.7,k*2.5+1.25,0,2.4,2.46,2.5)
                for side in (-1,1):
                    box('cedar',j*2.7+.82*side,k*2.5+1.25,0,.19,2.55,2.61)
    save('Beacon and freight wharf')
    rail=path+8*right
    def berth(x):
        return np.array([x,*[np.interp(x,rail[36:,0],rail[36:,k]) for k in (1,2)]])
    fleet()

assert len(P)==1800
for start in range(960,1750,60):
    end=min(start+60,1750)
    for s in (-1,1):
        for i in range(start,end):
            if s==1 and 1542<=i<1640: continue
            ground(i,s)
            # Facades follow the local tangent. Scale to fit on inside bends.
            if i%20==10 and not (s==1 and i>=1350):
                p=P[i]+R[i]*s*18
                span=np.linalg.norm(P[i+10]+R[i+10]*s*28-P[i-10]-R[i-10]*s*28)
                w=min(20,span*.86)
                if w>8 and min(np.linalg.norm(P[:,[0,2]]-(p+R[i]*s*9)[[0,2]],axis=1))>23:
                    frame(p,-R[i]*s)
                    hotel(shops[(i//20+3*s)%8],w,rng.choice([2,3,4,6,8]),rng.randrange(4))
            if i%14==(2 if s>0 else 8):
                # Palms now share island.py canopy batches. Preserve facade seeds.
                for _ in range(12): rng.random()
    save('Sunset '+str(start))
    for i in range(start,end):
        for s in [-1,1]:
            if s==1 and 1542<=i<1640: continue
            if s==1 and 1382<=i<1542: continue
            if i%18==6:
                frame(P[i]+R[i]*s*10.6,-R[i]*s)
                box('slate',0,2.7,0,.16,5.5,.16)
                box('slate',0,5.5,.65,.31,.2,1.69)
                box('cream',0,5.38,1.14,.32,.13,.86)
                box('lemon',0,1.05,0,.2,.29,.2)
                box(paints[(i//18)%7],.78,3.43,0,1.28,1.83,.07)
                box('white',.78,2.8,0,1.31,.16,.08)
        if 1382<=i<1542:
            if i in (1427,1469,1511):
                frame(P[i]+R[i]*21-up*1.29,-R[i])
                station()
            elif i in (1441,1483,1525):
                parasol(i,18)
        elif i>=1350 and not 1538<=i<=1644:
            if i%43==9:
                frame(P[i]+R[i]*20,-R[i])
                station()
            elif i%43 not in range(4,15) and i%7==1:
                parasol(i,rng.uniform(18,23))
    save('Promenade '+str(start))
for i in [1391,1430,1490,1525,1603,1643,1699]: yacht(i,rng.uniform(112,155))
save('Regatta Sunset')
pier(1574)
midway()
for module in ['gelato','marina']:
    source=Path(__file__).with_name(module+'.py')
    exec(compile(source.read_text(),str(source),'exec'))
harbor()
promenade()
(root/'road/coast_boxes.json').write_text(json.dumps(boxes))
print(len(boxes),'buildings',sum(len(o.data.polygons) for o in bpy.context.scene.objects),'polygons')
bpy.ops.export_scene.gltf(filepath=str(root/'coast.glb'),export_format='GLB',export_yup=True)
