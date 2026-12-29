"""Sunset Pier amphitheater, using the waterfront mesh batches and palette."""

def festival():
    # The existing continuous midway fence is the audience-side track boundary.
    # Loft the extension from its outside edge to a rounded timber landing.
    level = 1.06
    def deck(i,v):
        t=(i-1622)/42
        near=terrace(i,0)
        far=terrace(1622,18)*(1-t)+np.array([-137.,level,233.])*t
        far[2]+=14*sin(pi*t)**.65
        p=near*(1-v)+far*v
        p[1]=near[1]+(level-near[1])*min(1,v*3,t*12)
        return p
    def rail(a,b):
        seawall(a,b)
        beam('ocean',a+.36*up,b+.36*up,.39,n=4)
        beam('cream',a+up,b+up,.095)
        beam('coral',a,a+1.12*up,.13)
    for i in range(1622,1664):
        for j in range(14):
            a,b=j/14,(j+1)/14
            face('plank',[deck(i,a),deck(i,b),deck(i+1,b),deck(i+1,a)])
        rail(deck(i,1),deck(i+1,1))
    for j in range(14):
        a,b=j/14,(j+1)/14
        rail(deck(1664,b),deck(1664,a))
    save('Festival pier')

    # Local +Z points from the stage through the crowd to the carousel axle.
    origin=np.array([-159.,level,228.])
    front=edge(1600,1,25,0)-origin
    front[1]=0
    front/=np.linalg.norm(front)
    frame(origin,front)
    box('ink',0,1,0,26,2,12)
    box('slate',0,2,0,26.4,.32,12.4)
    for y,c in [(.4,'mint'),(1.7,'rose')]:
        box(c,0,y,0,26.2,.17,12.16)
    box('ink',0,7,-4.3,19,10,.5)
    # Peaked canopy with striped fabric and a lit fascia.
    for j in range(-10,10):
        a,b=j*1.41,(j+1)*1.41
        def ridge(x,z): return pt(x,15.9-abs(x)*.20,z)
        z,w=-7,6.6
        cloth=[ridge(a,z),ridge(a,w),ridge(b,w),ridge(b,z)]
        face(['rose','coral','melon','lemon','white'][j%5],cloth)
        face('plum',[p-.14*up for p in cloth],True)
        face('ink',[ridge(a,w)-up*.8,ridge(b,w)-up*.8,ridge(b,w),ridge(a,w)])
        box('cream',(a+b)/2,15.5-abs(a+b)*.1,6.7,.45,.28,.18)
    for side in (-1,1):
        for z in [-5.7,5.25]:
            x=side*12.3
            for dx in [-.48,.48]:
                beam('slate',pt(x+dx,2,z),pt(x+dx,13.4,z),.14)
            for j in range(10):
                dx=.48*(-1)**j
                beam('stone',pt(x+dx,2+j*1.14,z),pt(x-dx,3.14+j*1.14,z),.09,n=4)
        x=side*10.65
        box('ink',x,6.55,3.6,2.7,8.8,2.2)
        for j in range(3):
            y=3.7+j*2.85
            for z,r,c in [(4.7,1.14,'slate'),(4.82,.94,'mint'),(4.92,.8,'ink'),(5.04,.36,'slate')]:
                beam(c,pt(x,y,z),pt(x,y,z+.13),r,.05 if r==.36 else r*.82,n=14)
        for j in range(5):
            box('slate',side*13.9,.215+j*.43,5-j,1.7,.43*(j+1),1)
    beam('slate',pt(-12,12.5,4),pt(12,12.5,4),.15)
    for j in range(-5,6):
        x=j*1.94
        beam('ink',pt(x,12.5,4),pt(x,11.7,4.7),.53,n=10)
    # DJ booth, meters and turntables.
    box('ink',0,3.13,2.2,8,2,2.3)
    box('mint',0,4.15,2.2,8.3,.16,2.48)
    for j in range(23):
        h=.4+1.1*(.5+.5*sin(j*4.4))
        box(['rose','lemon','mint'][j%3],(j-11)*.32,2.35+h/2,3.38,.22,h,.08)
    for x in [-2,2]:
        beam('ink',pt(x,4.24,2.2),pt(x,4.29,2.2),.9,.08,16)
    save('Sunset Live')
    panel('LIVE',0,7,-4,18.3,9.3)
    for j in range(-5,6):
        x=j*1.94
        beam(['lemon','mint','rose'][j%3],pt(x,11.7,4.7),pt(x,11.61,4.78),.48,.02,n=10)
    save('Festival LEDs')
    # Groups leave a center aisle and open space at the edges of the dance floor.
    crowd=random.Random(626)
    def fan(x,z,y,h,sign,shirt):
        def p(a,b,d): return pt(x+a*h,y+b*h,z+d*h*sign)
        beam(shirt,p(0,.15,0),p(0,.68,0),.21*h,.16*h)
        beam('cream',p(0,.68,0),p(0,.95,0),.21*h,.205*h,8)
        beam(shirt,p(0,.93,0),p(0,1.09,0),.25*h,.04*h,8)
        for s in [-1,1]:
            box('ink',x+s*.083*h,y+.82*h,z+.196*h*sign,.048*h,.078*h,.05*h)
            beam('ink',p(.1*s,0,0),p(.1*s,.24,0),.078*h,n=4)
            end=p(.33*s,crowd.choice([.42,.84,.99]),.13)
            beam(shirt,p(.14*s,.57,0),end,.066*h,n=4)
            beam('cream',end,end+.10*h*up,.08*h,.04*h,n=5)
    fan(0,.34,2.16,3.47,1,'blue')
    save('Festival host')
    for row in range(6):
        for col in range(-5,6):
            if not col or crowd.random()<.13: continue
            fan(col*1.58+crowd.uniform(-.24,.24),10+row*2.28+crowd.uniform(-.4,.4),
                0,crowd.uniform(1.55,2.06),-1,crowd.choice(paints))
    save('Promenade festival audience')
