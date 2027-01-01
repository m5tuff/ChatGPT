"""Pinecrest Mills. Built in the shared Y-up landmark frame."""
rng=np.random.default_rng(744)
rand=rng.uniform

def carve(rows,m,n=14):
    # Horizontal sections (centre x, height, centre z, width and depth radii).
    v=[(x+r*cos(a),y,z+d*sin(a)) for x,y,z,r,d in rows
       for a in np.arange(n)*2*pi/n]
    f=[tuple(range(n)),tuple(range(len(v)-1,len(v)-n-1,-1))]
    for j in range(len(rows)-1):
        for i in range(n):
            p=j*n+i
            q=j*n+(i+1)%n
            f.append((p,p+n,q+n,q))
    shape(v,f,m)

def oval(x,y,z,r,h,d,m,n=12):
    carve([(x,y+h*sin(a),z,r*cos(a),d*cos(a)) for a in np.linspace(-1.48,1.48,9)],m,n)

def fern(x,y,z,r):
    # Folded leaves. Keep the dense road edge light enough for WebGL.
    for j in range(10):
        a=j*2.4
        reach=r*(1-.055*j)
        tip=y+r*(.55+.079*j)
        dx,dz=cos(a)*reach,sin(a)*reach
        mid=np.array([x+.63*dx,tip+.05*r,z+.63*dz])
        w=np.array([-dz,0,dx])*.24
        shape([(x,y,z),mid-w,(x+dx,tip,z+dz),mid+w,mid+[0,.14*r,0]],
              [(0,4,1),(1,4,2),(2,4,3),(3,4,0)],rng.choice(['pine','fern','moss','lime']))

def bloom(x,y,z,r,m):
    carve([(x,y-r,z,.4*r,.4*r),(x,y,z,r,r),(x,y+.8*r,z,.61*r,.61*r)],m,5)

fox=(127,21.4,-74)
frame(fox,-.57)
crag(0,-6,0,4.7,6,'granite')
oval(0,-.38,0,3.35,.58,2.82,'moss')
for i in range(26):
    a=rand(0,2*pi)
    x,z=cos(a)*4.4,sin(a)*4.4
    crag(x,-6,z,rand(.84,1.85),rand(2,4.7),'stone')
    fern(x,-2.56,z,rand(1.05,1.68))
    for j in range(4):
        bloom(x+rand(-.65,.65),rand(-1.58,-1.16),z+rand(-.6,.6),.32,rng.choice(['violet','azure','rose']))
save('Fox garden')

frame(fox,-.57)
carve([(.38,0,0,1.35,.96),(.48,.88,0,1.39,1.12),(.26,1.78,0,1.21,.95),
       (-.42,2.89,0,1.02,.85),(-.72,3.92,0,.68,.67)],'chalk')
oval(-.87,2.66,0,.78,1.07,.89,'ivory')
for s in (-1,1):
    oval(.71,1.11,s*.72,1.03,1.09,.61,'chalk')
    oval(.22,.25,s*.84,.78,.29,.45,'chalk')
    carve([(-1.2,.25,s*.54,.33,.31),(-.94,1.25,s*.56,.31,.29),
           (-.75,2.34,s*.55,.57,.45),(-.74,2.85,s*.54,.21,.23)],'ivory')
    for j in range(-1,2):
        oval(-1.38,.26,s*.54+j*.2,.45,.26,.18,'ivory',8)
# Plume curling up against the haunch.
carve([(1.3,.14,0,.39,.45),(1.72,.52,0,.62,.68),(1.89,1.37,0,.56,.58),
       (1.51,2.04,0,.43,.45),(1.29,2.72,0,.04,.05)],'chalk')
oval(-.96,4.18,0,1.31,1.16,1.16,'ivory',18)
for s in (-1,1):
    carve([(-.84,4.66,s*.72,.66,.48),(-.67,5.22,s*.81,.52,.31),
           (-.72,5.78,s*.94,.25,.18),(-.84,6.17,s*1.04,.04,.04)],'ivory')
    shape([(-1.42,5,s*.8),(-.57,5,s*1.19),(-.85,5.97,s*1.1)],[(0,1,2) if s>0 else (2,1,0)],'stone')
    oval(-1.6,4.31,s*.88,.42,.265,.14,'iron')
    beam((-2,4.55,s*.8),(-1.14,4.68,s*1.02),.23,'ivory',sides=7)
    beam((-1.15,3.94,s*.76),(.16,3.67,s*1.11),.89,'ivory',sides=8,top=.04)
beam((-1.41,3.76,0),(-2.59,3.96,0),1.42,'ivory',sides=10,top=.64)
oval(-2.61,4.1,0,.22,.17,.34,'beam')
# Carved lower jaw and split ruff below the ears.
for s in (-1,1):
    beam((-2.54,3.83,s*.21),(-1.72,3.59,s*.47),.065,'stone',sides=6)
    for j in range(3):
        beam((-.68,3.75-.28*j,s*.61),(.27-.12*j,3.55-.42*j,s*.92),.69,'ivory',sides=7,top=.04)
    beam((-1.16,4.41,s*1.04),(-.84,4.54,s*1.08),.09,'rock',sides=6,top=.025)
for j in range(15):
    a=j/14
    x=.25+1.35*a
    y=2.76-.94*a
    for k in range(3):
        oval(x+.19*sin(6*j+k),y+.09*sin(2*j+k),.39+.22*k,.28,.19,.27,('moss','fern','lime')[(j+k)%3],6)
    if j%3==0:
        bloom(x,y+.21,.74,.1,'cream')
for x,y,z,r in [(-.08,4.84,0,.34),(1.58,1.83,.36,.48),(.93,2.09,.87,.35),(.43,2.43,.36,.56),(-1,5.24,.05,.51)]:
    for j in range(8):
        oval(x+rand(-r,r),y+rand(-.1,.1),z+rand(-r,r),r*.57,.16,r*.56,rng.choice(['fern','moss','lime']),7)
save('Pinecrest guardian')

frame(fox,-.57)
for s in (-1,1):
    oval(-1.66,4.32,s*.957,.26,.167,.105,'shine')
    for j in range(32):
        def cog(i,r):
            return (.71+r*cos(i*pi/16),1.29+r*sin(i*pi/16),s*1.35)
        r=.59 if j%4<2 else .45
        shape([cog(j,.28),cog(j,r),cog(j+1,r),cog(j+1,.28)],[(0,1,2,3) if s>0 else (3,2,1,0)],'shine')
    oval(.71,1.29,s*1.35,.135,.135,.05,'shine')
    beam((-4,3.25,.25),(-4+s*.42,3.7,.28),.07,'azure',sides=7,top=.24)
    oval(-4+s*.19,3.19,.25,.18,.12,.08,'azure')
save('Guardian light')

frame((96,19.5,-119),-.18)
box(0,1.7,0,13,11,10,'cream')
box(0,-.7,0,13.4,6,10.45,'stone')
for x in (-6.4,-3.2,0,3.2,6.4):
    box(x,4.7,5,.29,5.1,.35,'beam')
    box(x,4.7,-5,.29,5.1,.35,'beam')
for z in (-5,5):
    shape([(-6.5,7,z),(6.5,7,z),(0,12,z)],[(0,1,2) if z>0 else (2,1,0)],'cream')
    box(0,7,z,13.6,.37,.45,'wood')
    box(0,9,z,2.1,2,.26,'wood')
    box(0,9,z,1.55,1.56,.31,'iron')
    for x in (-4.8,-1.6,1.6,4.8):
        box(x,4.8,z,1.61,2.53,.3,'iron')
        box(x,4.8,z,.12,2.53,.36,'wood')
        box(x,4.8,z,1.61,.14,.36,'wood')
for s in (-1,1):
    for j in range(13):
        z=j*.94-5.64
        beam((0,12,z),(s*7.6,6.4,z),.46,'red' if j%3 else 'scarlet',.95)
    beam((0,12,6.2),(s*7.6,6.4,6.2),.51,'wood',.31)
# Shutters, gable timbers and a row of terracotta ridge tiles.
for s in (-1,1):
    beam((s*5.7,7.25,5.17),(s*2.7,9.52,5.17),.25,'wood')
    for x in (1.4,3.8):
        box(s*x,7.85,5.1,.19,1.65,.18,'wood')
    box(s*1.12,9,5.21,.43,1.63,.15,'wood')
for j in range(13):
    beam((0,12.19,j-6.3),(0,12.19,j-5.36),.48,'scarlet',sides=8)
for j in range(8):
    box(-4,10.36+j*.4,1,1.53,.37,1.62,'stone' if j%2 else 'slate')
box(-4,10,1,1.41,7,1.51,'stone')
box(-4,13.5,1,1.85,.56,1.9,'beam')
# Flower boxes and projecting timber brackets below the mill windows.
for x in (-4.8,-1.6,1.6):
    box(x,3.32,5.38,2.1,.42,.71,'wood')
    for s in (-1,1):
        beam((x+s*.72,2.6,5),(x+s*.72,3.26,5.62),.17,'beam')
    for j in range(9):
        u=x+(j-4)*.21
        oval(u,3.61,5.43,.24,.21,.23,'fern',6)
        bloom(u,3.8+.08*cos(j*4),5.58,.14,['rose','cream','sun'][j%3])
# Timber fascia, slatted shutters, leaded attic and copper roof flashing.
for s in (-1,1):
    beam((0,11.86,6.37),(s*7.54,6.3,6.37),.19,'sand',.18)
    beam((0,11.51,5.29),(s*5.61,7.23,5.29),.23,'beam')
    for j in range(6):
        box(s*1.12,8.35+j*.25,5.31,.45,.07,.07,'beam')
    for x in (-4.8,-1.6,1.6,4.8):
        box(x+s*.87,4.8,5.22,.14,2.7,.22,'wood')
        box(x,4.8+s*1.29,5.21,1.83,.12,.19,'wood')
        for j in range(2):
            box(x+s*.43,5.08+j*.58,5.16,.65,.49,.06,'glass')
for y in (8.63,9.37):
    for x in (-.37,.37):
        box(x,y,5.21,.55,.57,.07,'slate')
for j in range(9):
    box(-6+j*1.5,6.75,5.67,.29,.45,1.04,'beam')
# Recessed leaded windows with lamplight just inside the glazing.
for x in (-4.8,-1.6,1.6,4.8):
    for s in (-1,1):
        for j in range(2):
            box(x+s*.43,4.5-j*.56,5.17,.65,.46,.07,'sun' if j else 'sand')
for y in (8.63,9.37):
    for x in (-.37,.37):
        box(x,y,5.26,.49,.5,.05,'sand' if y>9 else 'sun')
save('Watermill')

# Set the paddles clear of the window boxes and turn the entire rim as one.
frame((96,18.35,-119),-.18)
def wheel(i,r,z):
    r*=.91
    return (5+r*cos(i*pi/10),3.7+r*sin(i*pi/10),z+.75)
for i in range(20):
    beam(wheel(i,4.7,8.35),wheel(i,4.7,8.6),.21,"sand",sides=6)
    for z in (5.8,8.2):
        beam(wheel(i,4.7,z),wheel(i+1,4.7,z),.46,'wood',.41)
        if i%2==0:
            beam(wheel(i,0,z),wheel(i,4.7,z),.34,'beam',.31)
    beam(wheel(i,4.6,5.6),wheel(i,4.6,8.4),.84,'wood',.19)
beam((5,3.7,4),(5,3.7,9.45),1.46,'beam',sides=12)
beam((5,3.7,9.45),(5,3.7,9.75),.77,'sun',sides=10)
for j in range(10):
    beam(wheel(j*2,1.38,8.35),wheel(j*2+2,1.38,8.35),.24,'wood')
    oval(*wheel(j*2,1.38,8.52),.105,.105,.08,'sand',6)
for j in range(10):
    beam(wheel(j*2,3.9,8.19),wheel(j*2+1,4.6,8.19),.19,'beam',.21)
    beam(wheel(j*2,3.9,8.19),wheel(j*2-1,4.6,8.19),.19,'beam',.21)
    beam(wheel(j*2,1.01,8.23),wheel(j*2,1.01,8.52),.28,'iron',sides=8)
for k in range(20):
    beam(wheel(k,4.93,8.39),wheel(k+1,4.93,8.39),.11,'sand',.11)
save('Watermill wheel', (5,3.7,7.75))

# The waterfall feeds two open culverts at the road beyond the tunnel.
from mill_channel import channel_x
crossing=path[526]
assert abs(crossing[0]-96)<.5
inlet,outlet=crossing[2]-11,crossing[2]+11
def level(z):
    return 18.76-.017*(z-inlet)

frame((0,0,0))
for x in (94.25,97.75):
    def rim(z,a,r):
        return (x+r*cos(a),level(z)+.44+r*sin(a),z)
    for j in range(24):
        a,b=j*pi/12,(j+1)*pi/12
        def sleeve(z,w,r,m):
            shape([rim(z,a,r),rim(z,b,r),rim(w,b,r),rim(w,a,r)],[(0,1,2,3)],m)
        sleeve(outlet,inlet,1.29,'iron')
        sleeve(inlet,outlet,1.54,'slate')
        for z,s in [(inlet,-1),(outlet,1)]:
            sleeve(z-.52*s,z,1.64,'granite')
            shape([rim(z,a,1.29),rim(z,a,1.64),rim(z,b,1.64),rim(z,b,1.29)],
                  [tuple(range(4))[::s]],'chalk')
    # Pipe crown sits below the lowest edge of the road slab.
    assert level(inlet)+.44+1.64 < crossing[1]-.3
box(96,20.99,crossing[2],13,.22,20.6,'granite')
for x in (90.9,101.1):
    box(x,17,crossing[2],3.72,7.88,21.1,'stone')
box(96,17,crossing[2],12,1.35,21,'slate')
box(96,19.1,crossing[2],.32,3.8,21,'slate')
save('Mill storm drains')

frame((0,0,0))
for x in (94.25,97.75):
    shape([(x+s*1.21,level(z),z) for s,z in [(-1,outlet),(1,outlet),(1,inlet),(-1,inlet)]],[(0,1,2,3)],'shine')
# Two short drops below the mill. Their steep faces pick up the waterfall
# shader while the shelves downstream retain the rippling pool surface.
pools=[(-88,14.7),(-94,14.95),(-95.25,15.08),(-95.64,16.42),
       (-96.2,16.51),(-100,16.62),(-100.4,17.86),(-101.5,17.94),
       (-109,18),(-114,18.05),
       (-126,18.07),(-136,18.1),(-149,18.13),(-159,18.16),(-175,18.2),
       (-190,18.25),(outlet,level(outlet))]
source=[(inlet,level(inlet)),(-224,18.89),(-227,19.2),(-231,30),
        (-234,31),(-241,43),(-245,43.2)]
for section in (pools,source):
    for (z,y),(w,h) in zip(section,section[1:]):
        def edge(d,v,k):
            r=3 if d in (inlet,outlet) else 4.65
            return (channel_x(d)+k*r/3,v,d)
        for k in range(-3,3):
            shape([edge(z,y,k),edge(z,y,k+1),edge(w,h,k+1),edge(w,h,k)],[(0,1,2,3)],'shine')
save('Mill stream')
frame((0,0,0))
for section in (pools,source):
    for (z,y),(w,h) in zip(section,section[1:]):
        for t in np.arange(0,1,1/max(1,np.ceil(abs(z-w)/2.6))):
            d=z+(w-z)*t
            v=y+(h-y)*t
            for side in (-1,1):
                x=channel_x(d)+side*rand(5.9,6.65)
                r=rand(2.4,3.46) if abs(d-crossing[2])>15 else 2
                crag(x,10,d,r,v-8.7,'granite')
                shrub(x,v+.49,d,rand(.6,1.24))
# Abutments on the two mountain shoulders, beyond the waterfall lip.
for x in (55,137):
    for j in range(10):
        crag(x+rand(-4,4),32,rand(-275,-259),rand(9,14),rand(30,37),'granite')
for j in range(55):
    x,z=rand(103,106),rand(-100,-93)
    fern(x,17.1,z,rand(.75,1.71))
save('Mill banks')

frame((101,19.65,-98.5),-.24)
for s in (-1,1):
    for j in range(7):
        box(s*8.46,-5.24+j*.72,0,3.3,.7,4.2,"stone" if j%2 else "granite")
    box(s*8.46,-.57,0,3.62,.21,4.43,"chalk")
for i in range(-9,9):
    h=1.6-.026*i*i
    k=1.6-.026*(i+1)**2
    beam((i,h,0),(i+1,k,0),.43,'wood',3.3)
    beam((i,h-.38,1.48),(i+1,k-.38,1.48),.31,'beam',.32)
    beam((i,h+1.62,1.53),(i+1,k+1.62,1.53),.11,'sand',.31)
    for z in (-1.53,1.53):
        if i%2==0:
            box(i,h+.54,z,.23,2.13,.25,'beam')
            box(i,h+1.63,z,.27,.15,.29,'sun')
        for d in (-.43,.67,1.42):
            beam((i,h+d,z),(i+1,k+d,z),.23,'wood',.26)
save('Mill footbridge')

frame((96,57.5,-267),-.08)
# Span the saddle with wider masonry arches and footings below the ridge.
rot=rot @ np.diag([1.25,1,1])
box(0,1,0,72,1.65,4.4,'slate')
box(0,2,0,72,.38,4.8,'chalk')
for i in range(-3,4):
    x=i*10
    box(x,-18,0,1.94,37,4,'granite')
    box(x,-3,0,2.42,.66,4.34,'stone')
    if i==3: break
    for j in range(12):
        def arch(k):
            a=k*pi/12
            return (x+5-4.14*cos(a),-4.1+4.64*sin(a),0)
        a,b=arch(j),arch(j+1)
        beam(a,b,.72,'chalk',4.26)
        for z in (-2,2):
            shape([(a[0],a[1],z),(b[0],b[1],z),(b[0],1,z),(a[0],1,z)],
                  [(0,1,2,3) if z>0 else (3,2,1,0)],'granite')
    if i%2==0:
        box(x,5.7,0,.16,7.1,.16,"iron")
        shape([(x,4.3,0),(x+2.55,4.3,0),(x+2.55,8.94,0),(x,8.94,0)],[(0,1,2,3)],"cloth")
for z in (-2,2):
    box(0,3.25,z,72,.19,.19,'wood')
    for i in range(-35,36,2):
        box(i,2.7,z,.2,1.2,.23,'stone')
save('Mill viaduct')

for i in (377,392,421):
    local(i)
    banner(1,widths[i]-7)
    if i!=377: banner(-1,widths[i]-7)
    save('Mill standard '+str(i))

frame((0,0,0))
def verge(i,s,d,h):
    right=np.cross(path[i+1]-path[i-1],[0,1,0])
    return path[i]+right/np.linalg.norm(right)*s*(widths[i]+d)+[0,h,0]

lamps=[]
for s in (-1,1):
    for i in range(354,443):
        for a,b,h,k,m in [(-.68,-.52,.022,.022,'white'),(-.4,.51,.025,.11,'red' if i%4<2 else 'cream'),(.51,.55,.11,0,'stone')]:
            shape([verge(i,s,a,h),verge(i,s,b,k),verge(i+1,s,b,k),verge(i+1,s,a,h)],
                  [tuple(range(4))[::s]],m)
        if i%6==0:
            x,y,z=verge(i,s,2.77,0)
            box(x,y+.39,z,.22,2.6,.22,'wood')
            if i%12==0:
                box(x,y+1.66,z,.69,.15,.69,'iron')
                lamps.append((x,y+2,z))
                beam((x,y+2.31,z),(x,y+2.66,z),1.01,'iron',sides=6,top=.15)
                for dx in (-.26,.26):
                    for dz in (-.26,.26):
                        box(x+dx,y+2,z+dz,.052,.74,.052,'iron')
            if (s==1 and i<400) or (s==-1 and i<414):
                for h in (.48,1.08):
                    beam(verge(i,s,2.77,h),verge(i+6,s,2.77,h),.18,'wood')
        if i<410:
            for j in range(3):
                x,y,z=verge(i,s,rand(3.21,5),-.34)
                fern(x,y,z,rand(.65,1.08))
                for k in range(3):
                    bloom(x+rand(-.4,.4),y+.69,z+rand(-.4,.4),.16,rng.choice(['rose','violet','cream','sun']))
            for j in range(3):
                x,y,z=verge(i,s,-rand(.8,4),.034)
                shape([(x-.11,y,z),(x,y,z+.055),(x+.08,y+.02,z),(x,y,z-.06)],[(0,1,2,3)],'rose')
save('Mill verge')
frame((0,0,0))
for x,y,z in lamps:
    box(x,y,z,.51,.6,.51,'sun')
# Warm pools of light mark the first bend inside the tunnel.
for i in (446,454,462,470):
    x,y,z=path[i]
    box(x,y+10.47,z,1.82,.29,1.32,'sun')
lights=[(95.47,23.38,-76.3,1.0),(121.5,21.26,-76.15,.84)]
for x,y,z,r in lights:
    beam((x,y-.61*r,z),(x,y+.47*r,z),.58*r,'sun',top=.77*r)
save('Mill lanterns')

# Blue and lilac hydrangeas with overlapping bracts around the guardian.
def hydrangea(x,y,z,r):
    fern(x,y-.35*r,z,1.18*r)
    palette=rng.choice([['violet','plum','violet'],['azure','violet','azure'],['rose','plum','rose']])
    for j in range(10):
        a=j*2.4
        d=r*(.14+.055*j)
        bloom(x+d*cos(a),y+r*(1.17-.065*j),z+d*sin(a),.31*r,rng.choice(palette))

frame(fox,-.57)
for j in range(17):
    a=j*.34
    x,z=3.63*cos(a),3.12*sin(a)
    hydrangea(x,-1.15,z,rand(.65,1.08))
for j in range(36):
    a=j*2.4
    bloom(2.77*cos(a),-.13,2.26*sin(a),rand(.18,.37),rng.choice(['lime','fern','moss']))
save('Guardian hydrangeas')

# Cluster stones in the stream and around the two bridge landings.
frame((0,0,0))
for i in range(33):
    z=rand(-110,-93)
    x=channel_x(z)+rng.choice([-1,1])*rand(2.6,4.8)
    crag(x,14,z,rand(.44,1.46),rand(2.67,4.21),'granite')
for s in (-1,1):
    for j in range(12):
        x,z=102+s*rand(6.6,8.72),-100+s*1.97+rand(-2.2,2.2)
        crag(x,14,z,rand(1.05,1.89),rand(4.32,5.5),'slate')
        fern(x,18.55,z,rand(.81,1.34))
for i in range(365,430,3):
    x,y,z=verge(i,-1,rand(3.35,4.9),-.49)
    hydrangea(x,y,z,rand(.57,.98))
save('Mill shallows')

# Flowering ledge over the arch with trailing vines between the blocks.
frame(path[443])
for j in range(44):
    a=rand(.14,3)
    x=12.4*cos(a)
    y=3+9.85*sin(a)
    shrub(x,y,1.43,rand(.76,1.39))
    if j%3==0: hydrangea(x,y+.67,1.74,.77)
    if j%2==0:
        for k in range(rng.integers(5,13)):
            bloom(x+.16*sin(k),y-.24*k,1.85,.38-.018*k,rng.choice(['moss','pine','fern']))
save('Tunnel garden')

# Loose drifts of blossom and dense planting at alternating lantern feet.
frame((0,0,0))
for s,i in [(-1,372),(1,378),(-1,390),(1,408),(-1,414),(1,426)]:
    for j in range(7):
        x,y,z=verge(i+j//2-1,s,rand(1.33,2.25),-.16)
        fern(x,y,z,rand(.39,.68))
        if j%3==0: hydrangea(x,y+.13,z,rand(.42,.63))
    for j in range(23):
        k=i+rng.integers(-2,3)
        p=verge(k,s,-rand(.8,2.36),.047)
        p+=rand(0,1)*(path[k+1]-path[k])
        a=rand(0,pi)
        u=np.array([cos(a),0,sin(a)])*rand(.064,.151)
        v=np.cross(u,[0,1,0])*.58
        shape([p-u,p+v,p+u,p-v],[(0,1,2,3)],rng.choice(['rose','rose','cream']))
save('Blossom banks')

# Break up the bare grass ribbon with low sprays and white daisies.
frame((0,0,0))
for s in (-1,1):
    for i in range(368,437):
        if sin(i*.51+s)+cos(i*.22)<.12: continue
        for j in range(3):
            x,y,z=verge(i,s,rand(.88,2.46),-.12)+rand(0,1)*(path[i+1]-path[i])
            r=rand(.24,.57)
            fern(x,y,z,r)
            if j%2==0:
                bloom(x,y+r*1.12,z,.126,'cream')
                bloom(x,y+r*1.12+.071,z,.067,'sun')
# Lantern-side sprays of kniphofia and daisies along the camera-facing bank.
for s in (-1,1):
    for i in [364,367,369,372,376,380,386,393,401]:
        for j in range(5):
            x,y,z=verge(i,s,rand(.78,2.13),-.16)+rand(-1,1)*(path[i+1]-path[i])
            h=rand(.63,.98)
            fern(x,y,z,.49)
            beam((x,y,z),(x,y+h,z),.045,'pine')
            if j<3:
                for k in range(3):
                    bloom(x,y+h+.13*k,z,.16-.025*k,['scarlet','red','sun'][k])
            else:
                for a in range(6):
                    bloom(x+.12*cos(a*pi/3),y+h,z+.12*sin(a*pi/3),.093,'white')
                bloom(x,y+h+.08,z,.095,'sun')
save('Mill wildflowers')

# Paired illuminated chevrons lead into the tunnel's left bend.
for i in (416,433):
    local(i)
    x=-widths[i]-2.08
    for side in (-1,1):
        box(x+side*1.02,1.28,0,.15,3.8,.17,'iron')
    box(x,3.23,0,3.58,2.12,.26,'iron')
    box(x,3.23,-.145,3.42,1.97,.055,'beam')
    save('Mill bend '+str(i))
    local(i)
    for shift in (-.68,.68):
        for side in (-1,1):
            beam((x+shift-.35,3.23+.82*side,-.228),(x+shift+.38,3.23,-.228),.41,'sun',.08)
    save('Mill arrows '+str(i))


# Plant the high bank facing the mill. These overhanging sprays frame the
# stream, with a second layer of small blue blossoms near the retaining rock.
frame((0,0,0))
for x,y,z,r in [(92,22.4,-75,2.1),(94,21.5,-74.7,1.78),(95.6,21.25,-76.3,1.1)]:
    crag(x,12,z,r*1.35,y-12,'granite')
    crag(x,y-.8,z,r,1.11,'moss')
    for j in range(8):
        a=j*2.4
        fern(x+.61*r*cos(a),y-.31,z+.64*r*sin(a),rand(.69,1.17))
for j in range(18):
    x=91.6+.23*j
    z=-74.7+.66*sin(j*1.69)
    y=22.51-.25*(x-92)
    fern(x,y-.26,z,.89)
    for k in range(2):
        a=rand(0,6.28)
        bloom(x+.36*sin(a),y+.79,z+.36*cos(a),.31,'violet')
save('Pinecrest overlook')

# Fold each petal back from the golden centre. Vary tilt and hue per spray.
def floret(p,r,colour):
    a=rand(0,2*pi)
    u=np.array([cos(a),sin(a)*.78,-sin(a)*.625])
    v=np.array([-sin(a),cos(a)*.78,-cos(a)*.625])
    up=np.cross(u,v)
    for j in range(5):
        d=(u*cos(j*2*pi/5)+v*sin(j*2*pi/5))*r
        w=np.cross(up,d)*.33
        mid=p+d*.67+up*r*.2
        shape([p,mid-w,p+d+up*r*.13,mid+w],[(0,1,2,3)],colour)
    shape([p+r*(u*.26*cos(j*pi/3)+v*.26*sin(j*pi/3)+up*.14) for j in range(6)],
          [tuple(range(6))],'sun')

frame((0,0,0))
for j in range(22):
    a=j*2.4
    x=91.6+.18*j
    z=-74.6+.65*sin(a)
    y=23.23-.22*(x-92)
    for k in range(12):
        b=a+2.4*k
        p=np.array([x+.081*k/2*cos(b),y+.49-k*.043,z+.081*k/2*sin(b)])
        floret(p,.166,rng.choice(['azure','violet','violet','white']))
for i in range(8):
    shoulder=np.array([91.9,22.7,-75.5])
    tip=np.array([91.7+.34*i,25.9-i*.28,-75+1.23*sin(i*1.46)])
    beam(shoulder,tip,.22,'beam',sides=6,top=.08)
    for j in range(6):
        a=j*2.4
        end=tip+np.array([.84*cos(a),rand(-.21,.57),.67*sin(a)])
        beam(shoulder*.3+tip*.7,end,.07,'wood',sides=5,top=.024)
        bloom(*end,.48,'plum')
        for k in range(23):
            b=k*2.4
            d=.5*np.sqrt(k/23)
            p=end+[cos(b)*d,.47-.018*k,sin(b)*d+.32]
            floret(p,rand(.13,.25),rng.choice(['ivory','rose','rose','white'] if k<9 else ['plum','rose','rose']))
save('Mill cherry sprays')

# Lantern and bridge cap posts with gold finials.
frame((0,0,0))
for x,y,z,r in lights:
    box(x,y-2.67,z,.27,4.5,.27,'wood')
    for h in (-.66,.47):
        box(x,y+h*r,z,.96*r,.13*r,.96*r,'iron')
    for s in (-1,1):
        for t in (-1,1):
            beam((x+s*.29*r,y-.64*r,z+t*.29*r),
                 (x+s*.39*r,y+.45*r,z+t*.39*r),.08*r,'iron')
    beam((x,y+.52*r,z),(x,y+.98*r,z),1.25*r,'iron',top=.14*r)
    oval(x,y+1.01*r,z,.11,.14,.11,'sun',7)
for z in (-95.55,-100.25):
    for x in (100.85,103.3):
        crag(x,13,z,.59,3.55 if z>-98 else 4.93,'slate')
save('Mill lamps and ledges')
