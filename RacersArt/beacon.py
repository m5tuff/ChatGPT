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
    for j in range(4):
        crag(x+rand(-.56,.56)*r,y-.35*r,z+rand(-.53,.53)*r,r*.71,rand(.91,1.6)*r,rng.choice(['moss','pine','fern','lime']))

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
    box(0,-5,0,15,11,9,'cream')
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

# Gulls with swept, tapering wings and dark tips.
frame((0,0,0))
for x,y,z,s in [(130,28,173,.76),(135,29,181,.56),(145,27,178,.53),(124,25,206,1.28)]:
    beam((x-.3*s,y,z-.43*s),(x+.42*s,y,z+.59*s),s*.32,'white',sides=6,top=s*.08)
    for side in (-1,1):
        a=(x,y,z)
        for k,(d,h) in enumerate([(.79,.34),(1.36,.28),(1.86,.04)]):
            b=(x-d*s*side*.75,y+s*h,z+d*s*side*.62)
            beam(a,b,s*[.42,.34,.2][k],'iron' if k==2 else 'white',.11*s,top=s*[.34,.2,.012][k])
            a=b
save('Beacon gulls')

# Use the same mascot artwork on alternating gold and blue pennants.
gold=cloth.copy()
gold.name='goldflag'
pixels=np.asarray(canvas).copy()
pixels[pixels[:,:,0]<180]=[245,164,9]
goldfile=Path(cache.name)/'bay_gold.png'
Image.fromarray(pixels).save(goldfile)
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
