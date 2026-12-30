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
# The first two placards are shared with the midway.
shops=['GELATO','SPLASH','MODA','AZUR','BISTRO','SURF','PIZZA','PALMS']
sheet=Image.new('RGB',(2048,1024))
draw=ImageDraw.Draw(sheet)
regions={}
swatch=2048//len(palette)
for j,(name,hexcode) in enumerate(palette.items()):
    x=j*swatch
    draw.rectangle((x,0,x+swatch-1,63),'#'+hexcode)
    regions[name]=(x+8,14,swatch-16,36)
brands=[
    ('GELATO','coral','Sans-Bold'), ('SPLASH','ocean','Sans-Bold'),
    ('MODA','ink','Serif'), ('HOTEL AZUR','blue','SansCondensed-Bold'),
    ('BISTRO','cedar','Serif-BoldItalic'), ('SURF WEAR','reef','Sans-BoldOblique'),
    ('PIZZA','coral','Sans-Bold'), ('PALMS HOTEL','fern','SerifCondensed-Bold')]
for j,(label,paint,style) in enumerate(brands):
    x,y=j%4*512,64+j//4*128
    width=256 if j in (1,2,6) else 512
    draw.rectangle((x,y,x+width-1,y+127),'#'+palette[paint])
    draw.rounded_rectangle((x+10,y+9,x+width-10,y+119),20,outline='#fffbe9',width=4)
    path='/usr/share/fonts/truetype/dejavu/DejaVu'+style+'.ttf'
    font=ImageFont.truetype(path,79)
    font=ImageFont.truetype(path,min(79,int(79*(width-46)/font.getlength(label))))
    draw.text((x+width//2,y+64),label,font=font,fill='#fffbe9',anchor='mm')
    regions[shops[j]]=(x+3,y+3,width-6,122)
    if width==512: continue
    x+=256
    if j==1:
        regions["ARCADE"]=(x+3,y+3,250,122)
        draw.rectangle((x,y,x+255,y+127),"#9045b2")
        draw.text((x+128,y+64),"ARCADE",font=ImageFont.truetype(path,46),fill="white",anchor="mm")
        continue
    regions['tees' if j==2 else 'dining']=(x+3,y+3,250,122)
    draw.rectangle((x,y,x+255,y+127),'#203950')
    draw.rectangle((x+6,y+7,x+249,y+115),'#305576')
    for k,color in enumerate(['#ff987c','#fff4ba','#35dbce']):
        a=x+50+k*78
        if j==2:
            draw.line((a,y+10,a,y+42),'#f8deb4',3)
            draw.polygon([(a+dx,y+dy) for dx,dy in [(-16,36),(-35,52),(-25,65),(-19,60),
                (-19,95),(19,95),(19,60),(25,65),(35,52),(16,36),(0,43)]],color)
            draw.line((a-17,y+75,a+17,y+75),'#fffdf9',5)
        else:
            draw.line((a,y+6,a,y+41),'#1c2633',4)
            draw.pieslice((a-16,y+25,a+16,y+57),180,360,'#ffb848')
            draw.polygon([(a-13,y+41),(a+13,y+41),(a+32,y+86),(a-32,y+86)],'#aa6a50')
            draw.ellipse((a-7,y+37,a+7,y+49),'#ffffc1')
            draw.rectangle((a-33,y+86,a+33,y+94),'#ffdfb6')
            draw.rectangle((a-6,y+94,a+6,y+114),'#162337')
    for a in (x+89,x+167): draw.line((a,y,a,y+127),'#192d43',5)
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
from banner_mark import stamp
regions['mark']=(785,895,84,84)
draw.rectangle((768,889,1023,984),'#163ba4')
stamp(sheet,827,937,68)
# Six glossy enamel finishes fit in the unused margin alongside the hub.
for idx,shade in enumerate(['coral','blue','mint','plum','ocean','lemon']):
    tint=bytes.fromhex(palette[shade])
    x=878+idx*24
    regions['cab_'+shade]=(x+3,893,18,85)
    for v in range(94):
        for u in range(24):
            lift=.64+.42*v/94+.11*cos((u-7)*.21)
            glint=.37*np.exp(-((u-5)/2)**2-((v-12)/32)**2)+.18*np.exp(-((v-6)/5)**2)
            draw.point((x+u,889+v),tuple(min(255,int(c*lift+255*glint)) for c in tint))
# Narrow strip of mottled rock and turf below the pier sign.
flecks=random.Random(714)
for j,(name,rgb) in enumerate([('basalt',(87,93,115)),('shale',(133,133,145)),('granite',(185,175,161)),
                              ('moss',(72,130,67)),('turf',(133,186,73))]):
    x=768+j*51
    regions[name]=(x+3,989,44,31)
    for a in range(51):
        for b in range(38):
            shade=flecks.randrange(-13,14)
            draw.point((x+a,986+b),tuple(v+shade for v in rgb))
# Share the shallows tile with a sunset LED backdrop.
regions['reef']=(1027,663,506,102)
regions['LIVE']=(1027,773,506,248)
for line in range(254):
    draw.line((1024,770+line,1535,770+line),(48+int(199*line/254),28,114+int(37*line/254)))
for y in range(790,996):
    if y>875 and y%14<5: continue
    r=int(max(0,103**2-(y-893)**2)**.5)
    draw.line((1280-r,y,1280+r,y),(255,230-int((y-790)*.8),80))
for x in range(1032,1532,13):
    draw.rectangle((x,1019-abs(int(50*sin(x*.02)))-14,x+8,1020),'#1ddcd5')
font=ImageFont.truetype('/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf',58)
draw.text((1280,886),'SUNSET LIVE',anchor='mm',font=font,fill='white',stroke_width=6,stroke_fill='#1a1346')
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
    if name=='Pier enamel':
        # Reuse the atlas as a modest emissive fill for the backlit gondolas.
        enamel=mat.copy()
        enamel.name='Pier enamel'
        tree=enamel.node_tree
        finish=tree.nodes.get('Principled BSDF')
        tree.links.new(tree.nodes.get(tex.name).outputs['Color'],finish.inputs['Emission Color'])
        finish.inputs['Emission Strength'].default_value=.68
        finish.inputs['Roughness'].default_value=.29
        mesh.materials.append(enamel)
    else:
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
    # Low streetfronts leave sightlines between the two hotel silhouettes.
    tower=name in ('AZUR','PALMS')
    boutique=name in ('MODA','SURF','SPLASH')
    color=brands[shops.index(name)][1]
    wall=rng.choice(['blush','peach','seafoam','lilac','sun','white'])
    if tower:
        floors+=5 if name=='AZUR' else 3
        wall='slate' if name=='AZUR' else 'cream'
    else:
        floors=min(floors//2,3) if boutique else floors%3
    h=5.5+3.45*floors
    d=13
    box(wall,0,h/2-2,-d/2,w,h+4,d)
    boxes.append([pt(0,h/2-2,-d/2).round(3).tolist(),Z.round(5).tolist(),[w-.6,h+3,d-.6]])
    panel(1,0,1.9,.05,w-.65,3.8)
    for side in (-1,1):
        for offset in (1.35,w*.47):
            box('white',side*offset,1.9,.21,.23,4,.48)
        if not tower:
            panel('tees' if boutique else 'dining',side*(w*.235+.675),1.8,.12,w*.47-1.6,3.35)
        if floors:
            face(style,[pt(side*(w*.5+.03),y,z) for y,z in [(5,-.6),(5,-d+.6),(h-.4,-d+.6),(h-.4,-.6)]],side<0)
    if tower or boutique:
        box('white',0,3.75,1,w+.3,.36,2.4)
        box(color,0,4.52,1.95,w+.3,1.4,.51)
        if tower:
            for side in (-1,1):
                beam('honey',pt(side*w*.39,-.5,1.8),pt(side*w*.39,3.6,1.8),.21,n=8)
    else:
        # Project striped canvas above the dining windows.
        for k in range(15):
            a,b=w*(k/15-.5),w*((k+1)/15-.5)
            c=color if k%2==0 else 'white'
            face(c,[pt(a,3.04,2),pt(b,3.04,2),pt(b,4,.1),pt(a,4,.1)])
            panel(c,(a+b)*.5,2.91,2,w/15,.27)
    sign_width=min(3.9 if name in ('MODA','PIZZA') else 8,w*.89)
    panel(name,0,4.56,2.23 if tower or boutique else .12,sign_width,1.79)
    for f in range(0,floors,3):
        high=min(floors-f,3)*3.45
        panel(style,0,5.5+f*3.45+high*.5,.1,w-.65,high-.35)
    if name=='AZUR':
        for k in range(7):
            box('sky',w*(k-3)*.16,h*.5+2.7,.35,.19,h-5,.74)
        if 1520<=i<=1660:
            hotel_garden(w,h)
            azur_suites(w,h)
        else:
            for k in range(3):
                box('blue' if k%2 else 'sky',0,h+1+k*1.9,-d*.5,w*(.88-k*.21),1.95,d-k*3)
            beam('white',pt(0,h+5,-6),pt(0,h+11,-6),.2,.06)
    elif name=='PALMS' or not boutique:
        for f in range(floors):
            box('white',0,5.5+3.45*f,.46,w+.1,.33,1.41)
            box('aqua' if tower else color,0,6.07+3.45*f,1.05,w-.65,.77,.13)
        box('fern',0,h+.5,-d*.5,w*.88,.8,d*.76)
        box('plank',0,h+1.5,-d*.6,w*.55,2.5,d*.45)
    else:
        for k in range(5):
            box('wood' if style%2 else 'white',w*(k-2)*.225,h*.5+2.7,.29,.33,h-5,.7)
        box(color,0,h+.41,-d*.5,w*.93,.37,d-.5)
    box('white',0,h,-d/2,w+.42,.45,d+.6)
    if 1520<=i<=1660 and name=='PALMS': hotel_garden(w,h)
    if 1520<=i<=1660 and not tower: garden(0,h+.24,-.6,w-.5,1.5)
    if tower:
        box(color,0,h-1.3,1.21,sign_width+.4,2.2,.46)
        panel(name,0,h-1.3,1.46,sign_width,1.93)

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
                # Sand meets the deck flush, then descends to the same waterline.
                lip=quay_width(k) if k>=1492 else 7
                d=max(lip,d)
                start=max(12.3,lip)
                weight=max(0,min(1,(d-start)/(32-start)))
                y=(-2.82-P[k,1])*weight-.013*max(0,d-32)/2
                return edge(k,s,d,y)
            corners=[shore(i,a),shore(i,b),shore(i+1,b),shore(i+1,a)]
            if np.array_equal(corners[2],corners[3]): corners.pop()
            if np.array_equal(corners[0],corners[1]): corners.pop(0)
            if len(corners)>=3: face(c,corners)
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
    frame(P[i]+R[i]*38, -F[i]*.965926-R[i]*.258819)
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
            if prev is not None: beam('honey',prev,curr,.33,n=7)
            if j%2==1:
                beam('honey',center+Z*s,curr,.21,n=5)
                if s==1:
                    x=14*cos(a)
                    y=18+14*sin(a)
                    c=['coral','blue','mint','plum','coral','ocean','lemon','blue'][j//2%8]
                    box(c,x,y-1.42,0,2.96,1.48,2.95)
                    box('slate',x,y-.45,0,2.21,.97,2.48)
                    box('cream',x,y-.8,0,3.06,.13,3.03)
                    for dx in [-1,1]: box(c,x+dx*1.25,y-.42,1.29,.15,.98,.14)
                    box(c,x,y+.09,0,3.14,.36,3.05)
                    box('white',x,y+.27,0,2.83,.08,2.84)
                    box('lemon',x,y-2.15,0,2.74,.11,2.73)
                    box('cream',x,y-.45,1.28,.085,.72,.08)
            prev=curr
        box('lemon',0,18,s*1.35,3.6,3.6,1.1)
        box('blue',0,18,s*1.94,3.18,3.18,.15)
        if s==1: panel('mark',0,18,2.03,3.16,3.16)
    for j in range(16):
        a,b=j*tau/16,(j+1)*tau/16
        beam('lemon',pt(2.07*cos(a),18+2.07*sin(a),1.83),
             pt(2.07*cos(b),18+2.07*sin(b),1.83),.2)
    save('Pier')
    wheel_garden()

def midway():
    # Leave the bridge mouth and the shopfront promenade open.
    width=quay_width
    def mark(i,d,y=0):
        return P[i]+R[i]*d+up*y
    def rim(i,y=0):
        return mark(i,width(i),y)
    for i in range(1492,1664):
        # Planked deck over the water, with a turquoise inlay along the road.
        for j in range(12):
            def deck(k,d):
                return mark(k,7+(width(k)-7)*d/12)
            face('plank',[deck(i,j),deck(i,j+1),deck(i+1,j+1),deck(i+1,j)])
        # No fence between the sand and the timber approach.
        if i<1542: continue
        a,b=rim(i),rim(i+1)
        if i<1556:
            seawall(a,b)
            park_rail(a,b,i%2==0)
        if 1556<=i<1564: continue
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
        for j in range(7):
            p=pt(cos(j*1.8)*1.43,5.32+r+sin(j*2.7)*.99,sin(j*1.8)*1.32)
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
    if i<=1542: return 7+15*smooth((i-1492)/50)
    if i<=1564: return 22+44*smooth((i-1542)/22)
    return 7+(59-27*smooth((i-1564)/58))*smooth((1664-i)/42)

def terrace(i,d):
    return edge(i,1,quay_width(i)+d,.08)

def seawall(a,b):
    for h,k,c in [(0,-.48,'cream'),(-.48,-2.5,'slate'),(-2.5,-5,'ink')]:
        face(c,[a+h*up,b+h*up,b+k*up,a+k*up])

def park_rail(a,b,post=True):
    # Twin rails only along the exposed waterfront, including the stage deck.
    beam('ocean',a+.36*up,b+.36*up,.19,n=5)
    beam('cream',a+1.08*up,b+1.08*up,.115,n=6)
    if post:
        beam('coral',a-.16*up,a+1.18*up,.19,n=6)
        beam('cream',a+1.16*up,a+1.27*up,.21,.16)

def turn_boards():
    # Face arriving karts and point inland around the wheel toward the exit.
    for i,d in [(1568,4.7),(1582,4.7),(1598,4.7),(1615,4.7),(1633,2.1)]:
        frame(terrace(i,d),-F[i]*.8-R[i]*.6)
        for s in [-1,1]:
            box('slate',s*1.35,.8,0,.18,1.7,.2)
        box('honey',0,2.1,0,4.36,2.12,.32)
        box('ink',0,2.1,.17,4.14,1.93,.11)
        for x in [-1.25,0,1.25]:
            for s in [-1,1]:
                beam('lemon',pt(x-.36,2.1,.25),pt(x+.29,2.1+s*.71,.25),.20,n=6)
    save('Midway arrows')

def promenade():
    for i in range(1564,1622):
        for d in range(0,18,3):
            face('stone' if d in [0,15] else 'plank',
                 [terrace(i,d),terrace(i,d+3),terrace(i+1,d+3),terrace(i+1,d)])
        a,b=terrace(i,18),terrace(i+1,18)
        seawall(a,b)
        park_rail(a,b,i%2==0)
    # End the return at the outside corner of the unrailed mole.
    for d in range(18,0,-2):
        a,b=terrace(1564,d),terrace(1564,d-2)
        seawall(b,a)
        park_rail(a,b)
    save('Gelato walk')
    turn_boards()
    concessions()

def harbor():
    global berth
    def cubic(a,b,c,d,steps):
        return [(1-t)**3*a+3*t*(1-t)**2*b+3*t*t*(1-t)*c+t**3*d
                for t in np.arange(steps)/steps]
    a=edge(1386,1,6.8,.16)
    m=np.array([-378.,-.47,215.])
    n=np.array([-332.,-.47,219.])
    z=edge(1564,1,58,.045)
    path=np.array(cubic(a,np.array([-443.,1.02,169]),np.array([-411.,-.47,210]),m,58)
                  +cubic(m,np.array([-365.,-.47,217]),np.array([-347.,-.47,219]),n,24)
                  +cubic(n,np.array([-309.,-.47,219]),z-F[1564]*13,z,28)+[z])
    (root/'road/bridge.json').write_text(json.dumps(path.round(5).tolist(),separators=(',',':')))
    f=np.gradient(path,axis=0)
    f[:,1]=0
    f[-1]=F[1564]
    f/=np.linalg.norm(f,axis=1)[:,None]
    right=np.cross(f,up)
    def mark(i,d,y=0):
        # Open the inside edge progressively as the two routes diverge.
        if d<0: d*=min(1,i/14)
        return path[i]+right[i]*d+up*y
    def strip(i,d1,d2,h,c):
        face(c,[mark(i,d1,h),mark(i,d2,h),mark(i+1,d2,h),mark(i+1,d1,h)])
    for i in range(len(path)-1):
        for j in range(-8,8,4): strip(i,j,j+4,0,'plank')
        if i%4<2: strip(i,-.10,.10,.023,'cream')
        for s in [-1,1]:
            for l,r,c in [(6.6,6.79,'white'),(6.94,7.44,'ocean'),(7.44,8,'cream')]:
                if s>0 or i>=14: strip(i,*sorted((s*l,s*r)),.015,c)
            a,b=mark(i,s*8),mark(i+1,s*8)
            seawall(a,b) if s>0 else seawall(b,a)
    # Flush painted edges mark the kart limits. Raised rails resume on the midway.
    save('Marina causeway')

    # Cross sections from the first promontory out to the beacon plateau.
    rand=random.Random(9217)
    noise=rand.uniform
    # Open grass rises gently to the beacon. Only the seaward bank has rocks.
    contour=np.array([(151,-459,-457,-4),(160,-465,-444,.25),(178,-467,-435,.3),
                      (190,-464,-426,.25),(202,-468,-418,.12),(214,-465,-424,.15),
                      (222,-468,-431,.38),(237,-465,-441,1.35),(244,-469,-442,2),
                      (257,-467,-443,2),(264,-464,-449,1),(271,-457,-454,-4)])
    def outcrop(x,y,z,w,h,d,green=False):
        phase=noise(0,1)
        n=7
        axes=[np.array([w*cos(phase+i*tau/n),0,d*sin(phase+i*tau/n)])*noise(.82,1.13) for i in range(n)]
        base=np.array([x,y,z])
        dark,mid,light=('fern','spring','lime') if green else ('basalt','shale','granite')
        for height,radius,c in [(-1,.74,dark),(.21,1,dark),(.81,.8,mid),(1,.49,light)]:
            ring=[base+a*radius+up*h*(height+noise(-.12,.12)) for a in axes]
            if height>-1:
                for i in range(n):
                    face(c,[last[i-1],ring[i-1],ring[i],last[i]])
            last=ring
        for i in range(n):
            face(light,[base+up*1.12*h,ring[i],ring[i-1]])
    for z in range(151,272,3):
        l,r,h=[np.interp(z,contour[:,0],col) for col in contour.T[1:]]
        l+=noise(-1.3,1.3)
        r+=noise(-.9,.9)
        row=[]
        for t,drop in [(0,5),(.06,1),(.14,.14),(.24,0),(.5,0),(.77,0),(.95,.12),(1,5)]:
            # Slope down to the verge facing the track, below the camera sightline.
            y=h-(h+.45)*smooth((t-.77)/.23)-drop
            row.append(np.array([l+t*(r-l),y+noise(-.08,.08),z+noise(-.5,.5)]))
        if z>151:
            for j,c in enumerate(['basalt','shale','moss','turf','turf','turf','moss']):
                face(c,[prev[j],row[j],row[j+1]])
                face(c,[prev[j],row[j+1],prev[j+1]])
        prev=row
        if h<0: continue
        outcrop(l+.3,h-1.6,z,noise(1.7,3.4),noise(1.6,2.1),noise(2.1,4.3))
        outcrop(l-noise(1,5),-3,z,noise(1,3),noise(.6,2.1),noise(1,3))
        if z>203:
            outcrop(r-.6,-2.5,z,noise(1,2.4),noise(1,2.2),noise(1.7,3))
        for t in [.22,.80]:
            x=l+(r-l)*t
            if (x+455)**2+(z-250)**2<53: continue
            if rand.random()<.65:
                outcrop(x,h-.16,z,noise(.6,1.2),noise(.35,.68),noise(.6,1.3),True)
    save('Beacon meadow')
    # Beacon with a stepped gallery, lantern and striped masonry.
    frame(np.array([-455.,1.62,250.]),np.array([1.,0.,0.]))
    for h,k,r,t,c in [(0,2,6,6,'slate'),(2,7,5,4.4,'white'),(7,12,4.4,3.8,'coral'),
                      (12,17,3.8,3.2,'white'),(17,22,3.2,2.6,'coral'),(22,23,4,4,'ink'),
                      (23,23.2,4,2.4,'cream'),(23.2,26.8,2.4,2.4,'lemon'),(26.8,30,3.3,.01,'coral')]:
        beam(c,pt(0,h,0),pt(0,k,0),r,t,20)
    for j in range(12):
        x,z=2.4*cos(j*tau/12),2.4*sin(j*tau/12)
        beam('ink',pt(x,23,z),pt(x,27,z),.14)
        face('stone',[pt(0,2,0),pt(6*cos((j+1)*tau/12),2,6*sin((j+1)*tau/12)),pt(2.5*x,2,2.5*z)])
        if j%3==0:
            for h in [4.5,14.5,19.5]:
                a=pt(x,h,z)
                b=pt(x*(5.2-.114*h)/2.4,h,z*(5.2-.114*h)/2.4)
                beam('ink',a,b,.55,n=10)
                beam('sky',b,b+np.array([x,0,z])*.04,.40,.01,10)
    save('Lighthouse')
    rail=path+8*right
    def berth(x):
        return np.array([x,*[np.interp(x,rail[36:,0],rail[36:,k]) for k in (1,2)]])
    fleet()

source=Path(__file__).with_name('sunset.py')
exec(compile(source.read_text(),str(source),'exec'))
assert len(P)==1800
for start in range(960,1750,60):
    end=min(start+60,1750)
    if start>=1060 and end<=1350: continue
    for s in (-1,1):
        for i in range(start,end):
            if s==1 and 1542<=i<1664:
                # Reserve the former palm seeds so buildings beyond the pier stay put.
                if i>=1640 and i%14==2:
                    for _ in range(12): rng.random()
                continue
            if 1060<=i<1350: continue
            ground(i,s)
            # Facades follow the local tangent. Scale to fit on inside bends.
            if i>=1350 and i%20==10 and s==-1:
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
        if 1060<=i<1350: continue
        for s in [-1,1]:
            if s==1 and 1542<=i<1664: continue
            if s==1 and 1382<=i<1542: continue
            if i%18==6:
                frame(P[i]+R[i]*s*10.6,-R[i]*s)
                box('slate',0,2.7,0,.16,5.5,.16)
                box('slate',0,5.5,.65,.31,.2,1.69)
                box('cream',0,5.38,1.14,.32,.13,.86)
                box('lemon',0,1.05,0,.2,.29,.2)
                box(paints[(i//18)%7],.78,3.43,0,1.28,1.83,.07)
                box('white',.78,2.8,0,1.31,.16,.08)
        # Keep the district palette stable when removing parasols from driving lanes.
        if i in (1525,1653,1660,1667):
            if i!=1525: rng.uniform(18,23)
            rng.choice(paints)
            rng.uniform(1.7,2.4)
            rng.uniform(2.2,2.7)
        if 1382<=i<1542:
            if i==1469:
                frame(P[i]+R[i]*21-up*1.29,-R[i])
                station()
            elif i in (1441,1483):
                parasol(i,18)
        elif i>=1350 and not 1538<=i<=1668:
            if i%43==9:
                frame(P[i]+R[i]*20,-R[i])
                station()
            elif i%43 not in range(4,15) and i%7==1:
                parasol(i,rng.uniform(18,23))
    save('Promenade '+str(start))
for i in [1391,1430,1490,1525,1603,1643,1699]:
    distance=rng.uniform(112,155)
    yacht(i,180 if i==1603 else distance)
save('Regatta Sunset')
pier(1574)
seafront()
coaster()
midway()
midway_trim()
pier_regatta()
for module in ['gelato','marina','bandstand','port','highrise','industrial','median']:
    source=Path(__file__).with_name(module+'.py')
    exec(compile(source.read_text(),str(source),'exec'))
harbor()
promenade()
festival()
port()
highrise()
industrial()
campus_median()
(root/'road/coast_boxes.json').write_text(json.dumps(boxes))
print(len(boxes),'buildings',sum(len(o.data.polygons) for o in bpy.context.scene.objects),'polygons')
bpy.ops.export_scene.gltf(filepath=str(root/'coast.glb'),export_format='GLB',export_yup=True)
