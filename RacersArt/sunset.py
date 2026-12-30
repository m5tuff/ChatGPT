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
    # Rooftop lounge, trailing bougainvillea, guests and parasols.
    for j in range(7):
        x=(j/6-.5)*(w-1.6)
        for k in range(2+j%3):
            p=pt(x+.24*sin(k*2),h+.75-.52*k,.24)
            beam('fern' if k%2 else 'spring',p,p+up*.84,.44,.69)
            if k%2==0:
                bouquet(x,h+.68-.52*k,.52,j)
                bouquet(x+.47,h+.9-.52*k,.39,j)
    for x in [-w*.24,w*.24]:
        box('wood',x,h+1.23,-4,3.68,.17,1.4)
        for side in (-1,1):
            a=x+side*1.11
            box('cream',a,h+.71,-4.88,1,.28,.96)
            box('ocean',a,h+1.28,-5.34,1.02,1.28,.2)
            beam('rose' if side>0 else 'ocean',pt(a,h+.81,-4.82),pt(a,h+1.87,-4.82),.32,.42)
            beam('peach',pt(a,h+1.78,-4.82),pt(a,h+2.36,-4.82),.23,.33,8)
            beam('cedar',pt(a,h+2.19,-4.82),pt(a,h+2.52,-4.82),.38,.21,8)
            for s in (-1,1):
                beam('peach',pt(a+.31*s,h+1.68,-4.82),pt(a+.49*s,h+1.41,-4.06),.11)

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
    # Layered flower border and dark planting bed inside the wheel island.
    for j in range(64):
        a,b=j*tau/64,(j+1)*tau/64
        face('fern',[pt(r*cos(t),1.39,r*sin(t)) for r,t in
                     [(10.3,a),(10.3,b),(11.64,b),(11.64,a)]])
        bouquet(10.65*cos(a),1.54,10.65*sin(a),j//3)
    save('Pier garlands')
    # Continuous white enamel rim, brass spoke trim and navy feet.
    def spoke(t,r,z):
        return pt(r*cos(t),18+r*sin(t),z)
    for k in range(80):
        a,b=k*tau/80,(k+1)*tau/80
        beam('white',spoke(a,14.48,1.24),spoke(b,14.48,1.24),.27,n=6)
        beam('cream',spoke(a,13.69,1),spoke(b,13.69,1),.093,n=4)
    for s in (-1,1):
        for d in (-1,1):
            box('slate',s*7.36,1.38,d*4.29,1.99,.64,1.95)
            box('lemon',s*7.36,1.72,d*4.29,1.88,.13,1.81)
            beam('blue',pt(s*7.36,1.72,d*4.29),pt(0,18,d),.93,.48,8)
    for j in range(16):
        a=(j+.5)*tau/16
        x,y=14*cos(a),18+14*sin(a)
        for side in (-1,1):
            offset=X*(-sin(a)*side*.24)+up*(cos(a)*side*.24)
            beam('lemon',spoke(a,2,1)+offset,spoke(a,13.8,1)+offset,.11,n=5)
        # Recessed cabin windows, roof moulding and a white lap rail.
        box('white',x,y-.78,1.535,3.04,.135,.12)
        box('cream',x,y-.09,1.53,3.16,.09,.13)
        box('slate',x,y-2.24,0,2.38,.14,2.48)
        for side in (-1,1):
            box('white',x+side*1.29,y-.42,1.39,.097,.69,.1)
            panel('cream',x+side*1.22,y-1.11,1.49,.18,.11)
        panel('sky',x-.49,y-.43,1.25,.84,.51)
        panel('ocean',x+.49,y-.43,1.25,.84,.51)
        # Front enamel panels catch a vertical glint even under the overhang.
        paint=['coral','blue','mint','plum','coral','ocean','lemon','blue'][j%8]
        panel('cab_'+paint,x,y-1.48,1.50,2.95,1.31)
        panel('white',x,y-.88,1.59,3.04,.17)
        panel('cream',x,y-2.09,1.59,2.91,.094)
        box(paint,x,y+.095,1.55,3.27,.41,.19)
        box('white',x,y+.32,0,3.24,.099,3.09)
        for side in (-1,1):
            box('cream',x+side*1.41,y-1.41,1.51,.069,1.1,.09)
        # Chamfered ivory pinstripes down both faces of the spoke.
        for side in (-1,1):
            offset=X*(-sin(a)*side*.28)+up*(cos(a)*side*.28)
            beam('cream',spoke(a,2.6,1.19)+offset,spoke(a,13.61,1.19)+offset,.073,n=4)
    for z,w,c in [(2.25,4.52,'honey'),(2.64,4.29,'lemon'),(2.92,3.86,'blue')]:
        box(c,0,18,z,w,w,.51)
    panel('mark',0,18,3.19,3.86,3.86)
    for x in (-1,1):
        for y in (-1,1): box('cream',2*x,18+2*y,2.95,.16,.16,.13)
    save('Pier enamel')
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
    # Cascading stone terraces and hanging gardens facing the pier.
    for n in range(3,round((h-5.5)/3.45),3):
        level=5.5+3.45*n
        box('white',0,level,1.15,w+.4,.36,2.64)
        box('wood',0,level-.16,2.47,w+.25,.13,.14)
        box('cream',0,level+1.23,2.28,w,.105,.12)
        for j in range(13):
            box('slate',w*(j/12-.5),level+.72,2.28,.071,1.02,.08)
        for side in [-1,1]:
            garden(side*(w*.5-2),level+.17,1.97,4,.83)
    for row in range(round((h-5.5)/3.45)):
        y=5.5+row*3.45
        box('slate',0,y,.27,w,.16,.35)
        for j in range(6):
            if (5*row+j*3)%11 in [1,3,7]:
                x=w*(j-2.5)*.16
                panel('honey',x,y+1.68,.145,w*.144,3.06)
                panel('cream',x,y+2.7,.16,w*.09,.24)
                panel('cedar',x,y+.56,.17,w*.144,.78)
                box('slate',x,y+1.68,.19,.085,3.24,.085)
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
    # Gilded rim scallops and blue enamel carousel rosettes.
    for j in range(24):
        a,b=j*tau/24,(j+1)*tau/24
        m=(a+b)*.5
        beam('lemon',rim(a,6.12,7.36),rim(m,5.75,7.36),.065)
        beam('lemon',rim(m,5.75,7.36),rim(b,6.12,7.36),.065)
        beam('blue',rim(m,6.28,7.24),rim(m,6.28,7.48),.275,.21,8)
    # Kiosk shutters and the gelato display around the counter.
    frame(P[1563]+21*R[1563],-F[1563])
    for j in range(12):
        t=tau*j/12
        if j%2:
            face('lemon',[pt(2.2*cos(a),y,2.2*sin(a)) for a,y in
                           [(t,.32),(t,1.27),(t+tau/12,1.27),(t+tau/12,.32)]])
        beam('cream',pt(2.08*cos(t),1.39,2.08*sin(t)),pt(2.08*cos(t),3.2,2.08*sin(t)),.058)
    for j in range(5):
        x=(j-2)*.62
        p=pt(x,1.39,1.88-.15*x*x)
        beam('honey',p,p+.52*up,.05,.22)
        beam(['rose','cream','mint','lemon','blush'][j],p+.52*up,p+.84*up,.26,.09,8)
    # Three-star marquee on the arcade, clear of the driving envelope.
    frame(terrace(1578,6.4),-R[1578]*.866025-F[1578]*.5)
    box('lemon',0,5.21,2.5,6.15,2.15,.42)
    box('coral',0,5.21,2.75,5.92,1.91,.16)
    for x in [-1.76,0,1.76]:
        for j in range(10):
            def star(k):
                t=k*tau/10+pi/2
                r=.87 if k%2==0 else .44
                return pt(x+r*cos(t),5.21+r*sin(t),2.85)
            face('lemon',[pt(x,5.21,2.85),star(j),star(j+1)])
    # Striped canvas shades, staggered prize shelves and boxed prizes.
    for i,paint in [(1578,'coral'),(1586,'ocean'),(1594,'rose'),(1601,'lemon')]:
        frame(terrace(i,6.4 if i<1600 else 11),-R[i]*.866025-F[i]*.5)
        for j in range(11):
            a,b=(j-5.5)*.64,(j-4.5)*.64
            cloth=paint if j%2==0 else 'white'
            face(cloth,[pt(a,3.21,3.84),pt(b,3.21,3.84),pt(b,4.13,2.94),pt(a,4.13,2.94)])
            box(cloth,(a+b)*.5,3.01,3.84,.64,.41,.14)
        box('ink',0,2.02,2.24,6.14,1.58,.22)
        box('blue',0,.72,2.28,6.46,1.4,.4)
        box('lemon',0,1.4,2.55,6.66,.19,.68)
        for j in range(7):
            x=(j-3)*.84
            c=paints[(j+i)%7]
            box(c,x,1.79,2.67,.66,.56,.52)
            box('cream',x,1.79,2.96,.14,.56,.06)
            box(c,x,2.14,2.67,.74,.15,.61)
            beam('lemon',pt(x,2.2,2.67),pt(x,2.47,2.67),.076,.22)
            box('lemon',x,.76,2.51,.29,.45,.09)
    save('Midway crown')
    for j in range(15):
        for y in (4.22,6.2):
            box('cream',(j-7)*.4,y,2.89,.12,.12,.12)
    frame(P[1600]+25*R[1600],-R[1600])
    for j in range(32):
        a=j*tau/32
        beam('cream',rim(a,6.31,7.35),rim(a,6.31,7.63),.18,.075)
    for side in [-1,1]:
        for i in range(1556,1627,14):
            frame(P[i]+R[i]*(12.3 if side==1 else -9),-F[i])
            x=-side*.98
            beam('cream',pt(x,6.02,0),pt(x,6.57,0),.31,.42)
    save('Midway lamps')
