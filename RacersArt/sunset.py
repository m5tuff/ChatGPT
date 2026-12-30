"""Sunset Pier details, executed in coast.py's atlas and mesh context."""

def garden(x,y,z,length,depth):
    box('stone',x,y+.32,z,length,.64,depth)
    for j in range(int(length*1.6)):
        a=x-length*.5+.35+j*.62
        b=z+sin(j*3.5)*depth*.21
        bouquet(a,y+.58,b,j)

def bouquet(x,y,z,j):
    p=pt(x,y,z)
    beam(['fern','spring','lime'][j%3],p,p+up*.62,.58,.23,5)
    for k in range(3):
        q=p+up*(.44+.19*cos(j+k))+X*.24*(k-1)+Z*.23*sin(k*2)
        beam(['rose','lemon','white','lilac','coral'][j%5],q,q+.31*up,.21,.05,5)

def hotel_garden(w,h):
    garden(0,h+.25,-.6,w-.3,1.34)
    for s in [-1,1]:
        garden(s*w*.49,h+.25,-6,1.2,9)
        for k in range(11):
            bouquet(s*w*.49,h+.84,-2-k*.75,k)
    for j in range(13):
        for k in range(2+j%4):
            p=pt(-w*.5-.25,h+.6-k*.47,-.5-j*.95)
            beam('spring' if k%2 else 'fern',p,p+up*.64,.28,.66,6)
            if k==0: bouquet(-w*.5,h+.81,-.5-j*.95,j)
    for x in [-4,4]:
        beam('cedar',pt(x,h,-5),pt(x,h+3.9,-5),.09)
        for k in range(12):
            a,b=[pt(x+3*cos(t),h+3,-5+3*sin(t)) for t in (k*pi/6,(k+1)*pi/6)]
            face('coral' if k%2 else 'white',[a,pt(x,h+4,-5),b])

def wheel_garden():
    for j in range(92):
        a,b=j*tau/92,(j+1)*tau/92
        for radius,c in [(11.65,'stone'),(10.3,'cream')]:
            beam(c,pt(radius*cos(a),1.2,radius*sin(a)),pt(radius*cos(b),1.2,radius*sin(b)),.26,n=5)
        bouquet(11*cos(a),1.24,11*sin(a),j)
    save('Pier garlands')
    # A separate bulb batch uses the same emissive finish as the arcade.
    for j in range(144):
        a=j*tau/144
        box('cream',14*cos(a),18+14*sin(a),1.35,.30,.30,.16)
    for j in range(16):
        a=(j+.5)*tau/16
        for k in range(3,14):
            box('cream',k*cos(a),18+k*sin(a),1.24,.25,.25,.18)
    save('Pier bulbs')

def seafront():
    for i in range(1535,1660,14):
        frame(P[i]-R[i]*10.2,R[i])
        garden(0,0,0,5,1.5)
        for x in [-3.6,3.6]:
            box('cedar',x,.57,-2,1.8,.22,.68)
            box('wood',x,.93,-2.36,1.8,.68,.13)
            for s in [-.67,.67]: box('ink',x+s,.25,-2,.12,.55,.57)
    for side in [-1,1]:
        for i in range(1556,1627,14):
            # All pier posts and planting share the existing palm islands.
            frame(P[i]+R[i]*(12.3 if side==1 else -9),-F[i])
            if side==1:
                for j in range(9): bouquet(cos(j*.698),.59,sin(j*.698),j)
            x=-side*.98
            beam('ink',pt(x,0,0),pt(x,6,0),.12)
            beam('honey',pt(x,5.9,0),pt(x,6.65,0),.26,.4)
            beam('ink',pt(x,6.65,0),pt(x,7,0),.49,.04)
            box('ink',x-side,5.52,0,2.4,.11,.11)
            box('blue',x-side,4.1,0,1.68,2.72,.08)
            panel('mark',x-side,4.1,.05,1.66,1.66)
    save('Pier boulevard')

def coaster():
    # The junior ride shares the existing 18 m terrace with the front stalls.
    # Interpolate between deck ribs so every support rests on the sloping planks.
    def deck(t,s=0):
        i=1587+(8.1+s/1.45)*cos(t)
        d=12.9+(3.15+s)*sin(t)
        k=int(i)
        return terrace(k,d)*(k+1-i)+terrace(k+1,d)*(i-k)
    def rail(t,s=0):
        hill=(.5+.5*sin(t))**2
        return deck(t,s)+up*(1.12+hill*(3.95+2.45*cos(3*t+1.17)))
    frame(terrace(1587,13),-R[1587])
    for j in range(96):
        a,b=j*tau/96,(j+1)*tau/96
        for s in [-.54,.54]:
            beam('coral',rail(a,s),rail(b,s),.15,n=7)
        beam('lemon',rail(a,-.68),rail(a,.68),.086,n=4)
        if j%4==0:
            p=deck(a)
            beam('white',p,rail(a),.145)
            beam('blue',p,p+.5*up,.28,.19)
            for s in [-1,1]:
                beam('honey',rail(a)-.62*up,rail(a,.54*s),.08)
    # Open cars with padded seats, a lap bar and paired running wheels.
    for j,paint in enumerate(['coral','lemon','mint','blue']):
        t=1.63+j*.137
        tangent=rail(t-.01)-rail(t+.01)
        tangent[1]=0
        frame(rail(t),tangent/np.linalg.norm(tangent))
        box(paint,0,.49,0,1.31,.58,1.52)
        box('cream',0,.82,0,1.34,.1,1.55)
        box('blue',0,1,-.54,1.19,.47,.23)
        box('ink',0,1.1,.38,1.24,.09,.09)
        for side in [-1,1]:
            box(paint,side*.6,.98,.38,.09,.28,.1)
            for z in [-.45,.45]:
                beam('ink',pt(side*.45,.18,z),pt(side*.7,.18,z),.19,.08,8)
    save('Pier roller coaster')

def azur_suites(w,h):
    # Recessed amber windows under projecting white reveals on the west wall.
    for floor in range(round((h-5.5)/3.45)):
        y=5.5+floor*3.45
        box('stone',-w*.5,y,-6.5,.42,.18,12.9)
        for k in range(5):
            z=-1.52-k*2.48
            box('ink',-w*.5,y+1.71,z-1.22,.31,3.44,.14)
            if (k*3+floor*7)%11 in [0,2,3,7]:
                box('honey',-w*.5-.07,y+1.56,z,.055,2.77,2.26)
                box('cream',-w*.5-.11,y+2.6,z,.055,.18,1.31)
                box('cedar',-w*.5-.12,y+.61,z,.05,.97,2.27)
                box('slate',-w*.5-.15,y+1.6,z,.08,3.15,.095)
    for k in range(21):
        a,b=[w*(t/21-.5) for t in (k,k+1)]
        color='coral' if k%2 else 'white'
        face(color,[pt(a,2.99,3.3),pt(b,2.99,3.3),pt(b,3.84,1.98),pt(a,3.84,1.98)])
        panel(color,(a+b)*.5,2.81,3.3,b-a,.36)

def pier_regatta():
    # Keep the racing pier clear. The boats are beyond the offshore edge.
    for x,z,paint,scale in [(-186,337,'blue',1.18),(-130,374,'coral',.92),(-90,292,'mint',.82)]:
        frame(np.array([x,-3.,z]),np.array([-.8,0.,-.6]))
        def bow(u,v,w=0):
            return pt(u*scale,v*scale,w*scale)
        for k in range(8):
            a,b=k*pi/4,(k+1)*pi/4
            def hull(t,h,r):
                return bow(6*r*cos(t),h,1.8*r*sin(t))
            for low,high,r,s,c in [(-.6,.9,.68,1,paint),(.9,1.3,1,1.04,'white')]:
                face(c,[hull(a,low,r),hull(a,high,s),hull(b,high,s),hull(b,low,r)])
            face('wood',[bow(0,1.3),hull(b,1.3,1.04),hull(a,1.3,1.04)])
        beam('slate',bow(0,1),bow(0,16),.12)
        for side in [-1,1]:
            apex=bow(0,15 if side==1 else 12)
            for a,b,c in [(0,.14,paint),(.14,.69,'white'),(.69,.78,paint),(.78,1,'cream')]:
                def sail(t,u):
                    return bow(side*u,2.1,0)*(1-t)+apex*t
                strip=[sail(a,.25),sail(a,5.6),sail(b,5.6),sail(b,.25)]
                if b==1: strip.pop()
                for flip in [False,True]: face(c,strip,flip)
        face('coral',[bow(0,16),bow(-2,15.6),bow(0,15.1)])
    for x,y,z in [(-222,42,183),(-212,40,189),(-229,43,222)]:
        frame(np.array([x,y,z]),np.array([-.8,0.,-.6]))
        beam('white',pt(0,0,-.8),pt(0,0,.7),.12,.28)
        for s in [-1,1]:
            elbow=pt(s*1.32,.68,0)
            beam('white',pt(0,0,0),elbow,.24,.18)
            beam('white',elbow,pt(s*2.7,.35,-.3),.18,.05)
    save('Pier regatta')

def midway_trim():
    # Low brass rail and enamel panels along the carousel platform.
    frame(P[1600]+25*R[1600],-R[1600])
    for j in range(32):
        a,b=j*tau/32,(j+1)*tau/32
        def rim(t,h,r=6.9):
            return pt(r*cos(t),h,r*sin(t))
        beam('lemon',rim(a,1.73),rim(b,1.73),.095)
        beam('honey',rim(a,.8),rim(a,1.73),.069)
        beam('coral',rim(a,6.32,7.14),rim(b,6.32,7.14),.28)
        beam('lemon',rim(a,6.06,7.14),rim(b,6.06,7.14),.085)
    save('Midway crown')
    for j in range(32):
        a=j*tau/32
        beam('cream',rim(a,6.31,7.35),rim(a,6.31,7.63),.18,.075)
    for side in [-1,1]:
        for i in range(1556,1627,14):
            frame(P[i]+R[i]*(12.3 if side==1 else -9),-F[i])
            x=-side*.98
            beam('cream',pt(x,6.02,0),pt(x,6.57,0),.31,.42)
    save('Midway lamps')
