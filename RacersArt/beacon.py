"""Coastal details batched with landmarks.py, in metres with Y up."""
rng=np.random.default_rng(325)
rand=rng.uniform
def crag(x,y,z,r,h,m):
    # Irregular shoulders, with a sloping eroded cap.
    n=7
    a=np.arange(n)*2*pi/n+rand(0,1)
    rad=r*rng.uniform(.78,1.17,n)
    sx,sz=rand(-.27,.27)*r,rand(-.27,.27)*r
    v=[]
    f=[]
    for j,(scale,t) in enumerate([(1,0),(.88,.65),(.62,.95),(.36,1)]):
        for k in range(n):
            radius=rad[k]*scale*rand(.88,1.12)
            v.append((x+radius*cos(a[k])+sx*t,y+h*(t+rand(-.09,.09)*t),z+radius*sin(a[k])+sz*t))
            if j:
                p=j*n+k
                q=j*n+(k+1)%n
                f.extend([(p-n,p,q),(p-n,q,q-n)])
    f.append(tuple(range(4*n-1,3*n-1,-1)))
    shape(v,f,m)
def shrub(x,y,z,r):
    # Interlocking domes with folded leaf tips. Reserve faceted crags for stone.
    for j in range(4):
        u,v,w=x+.52*r*cos(j*2.4),y-.16*r,z+.52*r*sin(j*2.4)
        top=rand(.64,1.28)*r
        ring=[(u+r*.68*cos(a),v+top*.47,w+r*.68*sin(a)) for a in np.arange(6)*pi/3]
        shape(ring+[(u,v+top,w),(u,v-.46*r,w)],
              [(k,6,(k+1)%6) for k in range(6)]+[(k,(k+1)%6,7) for k in range(6)],
              rng.choice(['pine','fern','moss','lime']))
        for k in range(4):
            a=k*2.4+j
            d=np.array([cos(a),0,sin(a)])*r
            side=np.array([-d[2],0,d[0]])*.18
            base=np.array([u,v+top*.67,w])
            mid=base+.44*d+[0,r*.35,0]
            shape([base,mid+side,base+d*.88+[0,r*.25,0],mid-side,mid+[0,.14*r,0]],
                  [(0,1,4),(1,2,4),(2,3,4),(3,0,4)],rng.choice(['lime','moss','fern']))

frame((160,-3,215),-2.22)
for j in range(40):
    a=j*pi/20
    r=rand(12.1,14.7)
    x,z=r*cos(a),r*sin(a)
    crag(x,-2,z,rand(2,4.3),rand(4.1,6.3),rng.choice(['granite','slate','chalk','stone']))
    for k in range(2):
        t=rand(1.16,1.54)
        crag(x*t,-1,z*t,rand(.47,2.7),rand(1.35,3.37),rng.choice(['slate','granite']))
    if j%2==0: shrub(x*.8,3.76,z*.8,rand(.43,1.23))
# Keeper's cottage on the right, with a contrasting tile roof.
box(8.35,5.58,-1,4.25,3.2,5.1,'white')
for side in [-1,1]:
    beam((8.35,8.67,-1),(8.35+side*2.52,7,-1),.29,'scarlet',5.81)
    for z in [-3.56,1.56]:
        shape([(6.22,7,z),(10.48,7,z),(8.35,8.56,z)],[(0,1,2) if z>0 else (2,1,0)],'cream')
box(8.35,5.3,1.61,1.13,2.56,.18,'iron')
box(9.78,8,-2.61,.64,2.32,.68,'stone')
for z in (-2.4,.39): box(6.18,5.91,z,.18,1.3,1.04,'glass')
for x in (7.02,9.68):
    box(x,5.88,1.59,.78,1.05,.14,'glass')
    box(x,5.32,1.76,.97,.15,.38,'wood')
    box(x,5.88,1.71,.086,1.05,.09,'cream')
    box(x,5.89,1.71,.78,.09,.09,'cream')
for z in np.arange(-3.75,1.95,.57):
    for side in (-1,1):
        beam((8.35,8.85,z),(8.35+side*2.52,7.18,z),.13,'red',sides=6)
box(9.78,9.2,-2.61,.91,.26,.88,'iron')
save('Beacon reef')

# Layered headlands stop short of the racing surface and the channel.
frame((0,0,0))
for x,z,h,r in [(233,119,38,38),(254,133,26,34),(289,142,17,34),(328,149,10,26),(215,145,14,21)]:
    crag(x,-6,z,r,h+6,'slate')
    for j in range(22):
        a=j*2*pi/22
        px,pz=x+.79*r*cos(a),z+.79*r*sin(a)
        top=rand(.38,.93)*h
        crag(px,-6,pz,r*.31,top+6,rng.choice(['slate','granite','stone']))
        shrub(px,top-.87,pz,r*.096)
    for j in range(10):
        shrub(x+rand(-.48,.48)*r,h-1,z+rand(-.48,.48)*r,rand(2,4))
save('Capri headlands')
for x,y,z in [(223,39,127),(199,29,132),(246,27,147),(218,16,159),(283,18,144)]:
    frame((x,y,z),-.8)
    # Terraced plinth follows the rock instead of exposing a flat party wall.
    box(0,-6,0,14.4,11.9,8,'stone')
    for floor in (-8,-4):
        box(0,floor,0,16,.47,10,'ivory')
        box(0,floor+1.86,0,14.65,3.54,8.35,'glass')
        for j in range(-7,8,2):
            box(j,floor+2,4.24,.24,3.8,.26,'cream')
        for side in (-1,1):
            for z in range(-4,5,2):
                box(side*7.36,floor+2,z,.24,3.8,.28,'cream')
        for j in range(10):
            shrub(j*1.52-6.84,floor+.19,4.91,.73)
    for x1 in (-6,0,6):
        crag(x1,-25,4,5,rand(14,19),'granite')
        shrub(x1,-8,5,1.9)
    for k in [0,1]:
        box(0,4*k,0,18,.65,11,'white')
        box(0,4*k+2,0,15,3.6,8,'glass')
        for q in range(-7,8,2): box(q,4*k+2,4.03,.22,4,.35,'cream')
        box(0,4*k+1,5.26,17,.15,.13,'iron')
    box(0,8,0,17,.66,10,'white')
    for j in range(9): shrub(j*1.6-6,8.2,-2,.87)
    for floor in (0,4):
        for j in range(-8,9):
            box(j,floor+.71,5.26,.085,.93,.1,'iron')
        for side in (-1,1):
            box(side*7.52,floor+2,0,.12,3.3,7.52,'glass')
            for z in range(-4,5,2):
                box(side*7.58,floor+2,z,.24,4,.21,'cream')
            box(side*5.5,floor+.55,4.84,4.25,.56,.81,'wood')
            for j in range(7):
                box(side*(3.74+j*.57),floor+.94,4.9,.61,.48,.68,'fern' if j%2 else 'moss')
    save('Clifftop villa '+str(x))


# Use the same mascot artwork on alternating gold and blue pennants.
gold=cloth.copy()
gold.name='goldflag'
gold_canvas=flag_art("#efa309","#ffd64a")
goldfile=Path(cache.name)/'bay_gold.png'
gold_canvas.save(goldfile)
next(node for node in gold.node_tree.nodes if node.type=='TEX_IMAGE').image=bpy.data.images.load(str(goldfile))
materials['goldflag']=gold
for j,i in enumerate([77,88,98,106,114,122,130,138]):
    local(i)
    banner(-1,widths[i]-7)
    if j%2: slots[-1]='goldflag'
    if i in (88,114,130): banner(1,widths[i]-7)
    save('Rally Beacon '+str(i))

for start in (75,99,123):
    frame((0,0,0))
    for i in range(start,start+24):
        right=np.cross(path[i+1]-path[i-1],[0,1,0])
        right/=np.linalg.norm(right)
        for side in (-1,1):
            x,y,z=path[i]+right*side*(widths[i]+rand(2.94,4.52))
            if i%4==0:
                crag(x,y-1.42,z,rand(.65,1.42),rand(1.7,2.52),'granite')
            else:
                shrub(x,y-.42,z,rand(.65,1.16))
                color=rng.choice(['rose','white','sun','red'])
                for j in range(6):
                    a,b=x+rand(-.55,.55),z+rand(-.54,.54)
                    beam((a,y+.43,b),(a,y+rand(.79,1.4),b),.22,color,sides=5,top=.11)
    save('Beacon gardens '+str(start))

frame((0,0,0))
for i in range(32):
    x=rand(134,177)
    z=rand(176,187)
    crag(x,-3.9,z,rand(1.7,4.7),rand(3.9,8.4),'granite' if i%2 else 'stone')
    if i%3==0: shrub(x,1,z,1.9)
save('East breakers')

# Stepped basalt ledges below the hilltop houses.
frame((199,0,149),-.85)
for i in range(-5,6):
    h=21-abs(i)*2.1
    crag(i*3,-5,-5,6,5+h,'granite' if i%2 else 'stone')
    shrub(i*3,h-.98,-4,2.4)
save('Falls ledge')
frame((199,0,149),-.85)
for i in range(18):
    x=rand(-4.2,4.2)
    a=(x,20-rand(0,1.6),-4)
    for y,z in [(18,.1),(15,2),(4,2.8),(.2,4.3)]:
        b=(x+rand(-.25,.25),y,z)
        beam(a,b,rand(.48,1.08),rng.choice(['white','shine','cream']),.37)
        a=b
    crag(x,-3,rand(3,6),1.3,4,'white')
save('Beacon falls')

# Timber service landing steps down from the cottage to a floating dock.
frame((160,-3,215),-2.22)
for j in range(36):
    h=max(1.05,4.24-max(0,j-14)*.29)
    x=9.7+j*.528
    box(x,h,4,.51,.22,2.48,'sand' if j%4 else 'wood')
    if j%4==0:
        for side in (-1,1):
            z=4+side*1.14
            beam((x,-1,z),(x,h+1.24,z),.29,'wood',sides=8)
            box(x,h+1.23,z,.32,.17,.32,'white')
            if j:
                beam((x-2.112,prev+1,z),(x,h+1,z),.091,'beam')
        prev=h
for j in range(19):
    box(27,1.08,-1.7+j*.5,3.74,.22,.47,'sand' if j%3 else 'wood')
for x in (25.38,28.62):
    for z in (-1.68,1.4,4.3,7.3):
        beam((x,-1,z),(x,2.19,z),.38,'wood',sides=8)
        box(x,2.13,z,.44,.28,.44,'cream')
# Moored skiff and its bow line.
beam((30.74,.04,.22),(30.74,.82,.22),1.83,'glass',5.51,sides=10,top=2.62)
beam((30.74,.81,.22),(30.74,.93,.22),2.68,'white',8,sides=10)
beam((30.74,.94,.22),(30.74,.97,.22),2.19,'wood',6.9,sides=10)
for z in (-1,1.5): box(30.74,1,z,2.17,.23,.49,'cream')
beam((30.74,.92,3.78),(28.62,1.92,4.3),.084,'sand')
# Path, picket fence and low windswept trees.
box(8.43,4.12,3.28,1.64,.14,3.35,'sand')
for j in range(17):
    a=.34+j*.119
    p=(10.9*cos(a),4.97,10.9*sin(a))
    box(p[0],4.63,p[2],.18,1.33,.18,'cream')
    if j: beam(prev,p,.15,'cream')
    prev=p
for x,z,s in [(-8,2,1.3),(-9,4,.8),(9,-5,1.15)]:
    beam((x,3.85,z),(x-.64,7*s,z),.45,'wood',sides=7,top=.24)
    shrub(x-.64,7*s-.35,z,1.6*s)
    shrub(x+.24,6*s,z,1.2*s)
save('Keepers landing')

# Mark the channel with paired port and starboard buoys.
for j,(x,z) in enumerate([(136,252),(171,267)]):
    frame((x,-3,z))
    color='red' if j==0 else 'mint'
    drum(-.24,.81,1.1,color,.75,12)
    drum(.57,.48,.77,'white',.52,12)
    drum(1.05,1.12,.52,color,.22,12)
    drum(2.17,.32,.24,'sun')
    save('Channel marker '+str(j))

# Jagged, planted ledges overlooking the stretch between the road and sea.
frame((0,0,0))
for i in range(3):
    for j in range(13):
        x,z=124+j*2.7+rand(-1,1),182-i*3.1+rand(-1.4,1.4)
        h=rand(1.7,4.5)+i*.55
        crag(x,-3.6,z,rand(1.85,3.26),h+3.6,rng.choice(['granite','slate','stone']))
        shrub(x,h-.41,z,rand(1.01,2.1))
for j in range(19):
    a=rand(.24,2.72)
    x,z=160+rand(17,21)*cos(a),215-rand(15.7,22)*sin(a)
    crag(x,-4.8,z,rand(1.53,3.21),rand(2.4,5.3),'chalk' if j%4 else 'granite')
save('Beacon tide pools')

# Fill the inside verge with banks of deep green leaves and hibiscus.
frame((0,0,0))
for j in range(40):
    x,z=rand(94,114),rand(138,146)
    y=.2+.09*(x-94)
    crag(x,-2,z,rand(.82,1.85),2+y,'stone' if j%6==0 else 'pine')
    shrub(x,y-.27,z,rand(.76,1.51))
    for k in range(3):
        a,b=x+rand(-.73,.73),z+rand(-.7,.7)
        beam((a,y+.58,b),(a,y+1.27,b),.096,'moss')
        crag(a,y+1.15,b,.22,.33,['rose','sun','scarlet','cream'][j%4])
save('Beacon hibiscus')
frame((103,.3,146),1.16)
banner(1,0)
vertices[:]=[((x-11.1)*1.92,y*1.84+(3.45 if y>1 else 0),z) for x,y,z in vertices]
save('Beacon standard')

# Pale, split outcrops break the island's circular silhouette on the seaward side.
frame((160,-3,215),-2.22)
for j in range(12):
    a=.52+j*.204
    r=rand(16,19)
    x,z=r*cos(a),r*sin(a)
    h=rand(4.5,8.2)
    crag(x,-2,z,rand(1.9,3.8),h,'ivory' if j%3==0 else 'chalk')
    crag(x*1.17,-2,z*1.17,rand(1.6,2.4),h*.61,'granite')
    if j%3==1: shrub(x,h-2.42,z,1.08)
save('Beacon stacks')

# Layer large hibiscus blooms on the raised bank beside the near banner.
frame((0,0,0))
for j in range(19):
    x,z=rand(117,126),rand(134,143)
    y=rand(2.6,4.2)
    crag(x,-1,z,2.1,y+1,'granite' if j%3 else 'pine')
    shrub(x,y-.22,z,1.38)
    for k in range(6):
        base=np.array([x+rand(-.72,.72),y+rand(.72,1.35),z+rand(-.84,.84)])
        beam(base-[0,1.13,0],base,.065,'fern')
        color=['red','rose','cream','sun'][j%4]
        for a in np.arange(5)*2*pi/5+k:
            ray=np.array([.6*cos(a),.8*cos(a),sin(a)])
            side=np.array([-.6*sin(a),-.8*sin(a),cos(a)])
            mid=base+.23*ray+[-.05,.05,0]
            shape([base,mid+side*.155,base+.345*ray+[-.12,.11,0],mid-side*.155],
                  [(0,1,2),(0,2,3)],color)
        beam(base,base+[-.18,.16,0],.115,'sun',sides=5)
save('Beacon flower bank')
