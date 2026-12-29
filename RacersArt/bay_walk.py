"""Bay Walk planting, café terraces and lighting. Uses the landmarks Y-up frame."""
rng=np.random.default_rng(774)
rand=rng.uniform

def spray_bed(x,y,z,r,flowers):
    fern(x,y,z,r)
    for k in range(4):
        a=k*2.4
        # Small folded flower heads, with one fan of petals per stem.
        u,v,w=x+.43*r*cos(a),y+r*rand(.88,1.3),z+.43*r*sin(a)
        points=[(u+.3*r*cos(t),v+.12*r*sin(t+a),w+.3*r*sin(t)) for t in np.arange(6)*pi/3]
        shape(points+[(u,v+.23*r,w),(u,v-.18*r,w)],
              [(j,6,(j+1)%6) for j in range(6)]+[(j,(j+1)%6,7) for j in range(6)],rng.choice(flowers))

def standard(x,y,z,w,h):
    shape([(x-w/2,y,z),(x+w/2,y,z),(x+w/2,y+h,z),(x-w/2,y+h,z)],[(0,1,2,3)],'cloth')

# Glass arcade with projecting planters, porcelain piers and a planted roof.
local(790)
for s in (-1,1):
    standard(s*16,6.51,-2.67,2.64,5.73)
    for j in range(7):
        spray_bed(s*16+rand(-1.6,1.6),14.05,rand(-1,1),.74,['sun','rose'])
for j in range(48):
    x=-14+j*.59
    if 5<x<10: continue
    r=rand(.54,1.07)
    spray_bed(x,12.37,-2,r,['sun','cream','rose'])
    if j%7==0:
        for k in range(7):
            bloom(x+.15*sin(k),12.65-k*.26,-2.84,.36-.028*k,rng.choice(['moss','lime','fern']))
save('Sky garden')
local(790)
for j in range(-13,14,2):
    box(j,9.04,-2.66,.47,.19,.16,'sun')
save('Arcade lights')

# Plant only the solid part of the central island, leaving both tips tapered.
frame((0,0,0))
for i in range(759,787):
    transform(i)
    first=len(vertices)
    width=min(1,(i-757)/5,(788-i)/5)
    for s in (-1,1):
        for k in range(2):
            spray_bed(s*width*rand(.48,1),.19,k*.53-.25,rand(.39,.73)*width,
                      ['sun','cream','scarlet','rose'] if i%7<4 else ['violet','rose','cream'])
    vertices[first:]=list(np.array(vertices[first:])@rot.T+origin)
origin=np.zeros(3)
rot=np.eye(3)
save('Bay flower island')

# Walkable depth behind the planter and railing, with a return on the near end.
from terraces import TERRACES

def balcony_edge(a,b,y,flowers):
    a,b=np.array(a),np.array(b)
    length=np.linalg.norm(b-a)
    def pos(t,h):
        return a+(b-a)*t+[0,y+h,0]
    for h in (.56,1.12):
        beam(pos(0,h),pos(1,h),.086,'iron')
    for t in np.linspace(0,1,int(length/1.45)+2):
        beam(pos(t,.1),pos(t,1.14),.078,'iron')
    if not flowers: return
    bays=max(1,round(length/4.5))
    for j in range(bays):
        left,right=(j+.06)/bays,(j+.94)/bays
        beam(pos(left,.45),pos(right,.45),.64,'ivory',.65)
        span=length*(right-left)
        dx,dz=(span,.74) if a[2]==b[2] else (.74,span)
        box(*pos((left+right)/2,.79),dx,.12,dz,'white')
        palette=['cream','sun','rose'] if j%2 else ['sun','scarlet','cream']
        for t in np.linspace(left+.025/bays,right-.025/bays,7):
            spray_bed(*pos(t,.83),rand(.52,1.04),palette)
        if j%2==0:
            for k in range(7):
                x,h,z=pos(left+.14/bays,.87-.215*k)
                if a[2]==b[2]: z-=.44
                else: x-=np.sign(x)*.44
                bloom(x+.085*sin(k),h,z+.06*cos(k),.31-.025*k,rng.choice(['moss','lime','fern']))

for i,(side,w,levels,storey,decks) in TERRACES.items():
    local(i)
    s=-side
    for level in decks:
        y=level*storey
        near=-w/2-2.6
        far=w/2+.24
        box(s*22.48,y-.09,(near+far)/2,3.54,.48,far-near,'white')
        box(s*30.12,y-.09,near+1.4,11.74,.48,2.8,'white')
        box(s*22.67,y-.38,(near+far)/2,3,.12,far-near-.28,'sand')
        balcony_edge((21.18*s,0,near+.45),(21.18*s,0,far),y,True)
        balcony_edge((21.18*s,0,near+.45),(35.65*s,0,near+.45),y,True)
        balcony_edge((21.18*s,0,far),(24*s,0,far),y,False)
        balcony_edge((35.65*s,0,near+.45),(35.65*s,0,-w/2),y,False)
    save('Garden gallery '+str(i))

# Benches, market parasols, flower boxes and illuminated bollards.
frame((0,0,0))
for s in (-1,1):
    for i in [750,756,762,768,774,780,785]:
        transform(i)
        first=len(vertices)
        if i in (750,780):
            banner(s,4)
        elif i in (762,774):
            cafe(s)
        else:
            x=s*11.48
            box(x,.57,0,1.58,.87,4.74,'wood')
            for h in (.28,.55,.84):
                box(x,h,0,1.62,.23,4.79,'sand')
            for j in range(10):
                for a in (-.37,.37):
                    spray_bed(x+a,.97,j*.45-2,.66,['violet','azure','cream'] if s>0 else ['sun','red','cream'])
        for j in range(first,len(vertices)):
            vertices[j]=np.array(vertices[j])+[s*4,0,0]
        x=s*13.99
        for y,h,d in [(.22,.25,.49),(.7,.93,.35),(1.54,.12,.43)]:
            beam((x,y-h/2,2.88),(x,y+h/2,2.88),d,'iron',sides=8)
        for k in (-1,1):
            box(x+.16*k,1.28,2.88,.046,.54,.07,'iron')
        # Fallen petals on the outer asphalt.
        for j in range(8):
            x=s*rand(8.7,10.26)
            z=rand(-2.2,2.2)
            y=.074-.028*z
            shape([(x-.14,y,z),(x,y+.03,z+.1),(x+.11,y,z),(x,y,z-.1)],[(0,1,2,3)],'rose')
        vertices[first:]=list(np.array(vertices[first:])@rot.T+origin)
origin=np.zeros(3)
rot=np.eye(3)
save('Bay cafe terraces')
frame((0,0,0))
for i in [750,756,762,768,774,780,785]:
    transform(i)
    for s in (-1,1):
        p=origin+rot@[s*13.99,1.28,2.88]
        beam(p-[0,.24,0],p+[0,.24,0],.31,'sun',sides=8)
origin=np.zeros(3)
rot=np.eye(3)
save('Terrace lights')

# Bicycle parking on the plaza, facing down the avenue.
local(754)
for x,c in [(-14.35,'scarlet'),(-15.27,'azure')]:
    for z in (-.79,.79):
        def rim(a):
            return (x,.64+.51*cos(a),z+.51*sin(a))
        for j in range(16):
            p=rim(pi*j/8)
            beam(p,rim(pi*(j+1)/8),.102,'iron',sides=6)
            if j%2==0: beam((x,.64,z),p,.024,'slate')
    for a,b in [(0,1),(0,2),(1,2),(1,3),(2,3),(3,4),(3,5)]:
        points=[(x,.64,-.79),(x,1.31,-.42),(x,.57,-.06),(x,1.29,.57),(x,.64,.79),(x,1.59,.49)]
        beam(points[a],points[b],.089,c,sides=6)
    box(x,1.4,-.42,.26,.12,.43,'iron')
    box(x,1.6,.49,.79,.087,.09,'iron')
# Map kiosk with a route drawn across parks and water.
box(-16.1,1.52,4.6,2.54,2.9,.34,'iron')
box(-16.1,1.76,4.4,2.25,2.12,.1,'shine')
for x,y in [(-16.6,2),(-15.7,1.4)]:
    oval(x,y,4.33,.44,.51,.04,'lime',8)
for j in range(15):
    def route(k):
        return (-16.1+.86*cos(k*2*pi/15),1.76+.74*sin(k*2*pi/15)+.15*sin(k*6*pi/15),4.25)
    beam(route(j),route(j+1),.101,'white')
oval(-16.1,2.39,4.16,.14,.14,.07,'red')
save('Bay cycle hire')

# Fabric awnings with a scalloped edge and a brass rail.
for i,s in [(774,-1),(773,1)]:
    local(i)
    for j in range(-5,5):
        c='scarlet' if j%2 else 'cream'
        beam((s*23,3.64,j),(s*18.6,2.9,j),.12,c,.99)
        box(s*18.6,2.76,j,.11,.29,.99,c)
    box(s*18.65,2.58,-.5,.1,.09,10,'sand')
    save('Bay canopy '+str(i))
