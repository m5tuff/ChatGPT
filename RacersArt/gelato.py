"""Concession row. Executed by coast.py in the waterfront atlas and mesh context."""


def concessions():
    def globe(x, y, z, radius, paint):
        rings = [(-.98,.08),(-.65,.76),(0,1),(.65,.76),(.98,.08)]
        for (h,r),(k,s) in zip(rings,rings[1:]):
            beam(paint,pt(x,y+h*radius,z),pt(x,y+k*radius,z),radius*r,radius*s,10)

    def stall(i,label,paint,accent):
        frame(terrace(i,6.4 if 1578<=i<=1594 else 11),-R[i]*.866025-F[i]*.5)
        # Enamel counters with a scoop display below a scalloped awning.
        box('slate',0,.08,0,6.45,.42,4.35)
        box(paint,0,.8,0,6.3,1.14,4.2)
        box('cream',0,1.38,0,6.7,.18,4.6)
        box('ink',0,2.38,-1.88,6.26,2,.29)
        for side in (-1,1):
            box('white',2.99*side,2.39,0,.28,2.11,4.19)
            box(accent,2.99*side,2.4,2.16,.33,2.2,.23)
        for j,c in enumerate(['cream','rose','mint','lemon','blush','cedar']):
            box('white',-.44*j,1.54,1.65,.42,.18,.84)
            box(c,-.44*j,1.66,1.65,.37,.09,.75)
        box('slate',1.8,1.75,1.63,.88,.57,.67)
        box('sky',1.8,1.81,1.98,.67,.23,.05)
        for j in range(11):
            a,b=(j-5.5)*.64,(j-4.5)*.64
            c=paint if j%2==0 else 'white'
            for z,t,h in [(-2.44,-.38,3.54),(3.1,-.38,3.07)]:
                face(c,[pt(a,h,z),pt(a,4.22,t),pt(b,4.22,t),pt(b,h,z)],z>0)
            box(c,(a+b)*.5,2.94,3.1,.64,.27,.11)
            face(c,[pt(a,2.81,3.16),pt((a+b)*.5,2.59,3.16),pt(b,2.81,3.16)])
        box('cream',0,3.84,2.46,5.08,1.35,.27)
        panel(label,0,3.84,2.61,4.94,1.21)
        for x in range(-4,5):
            globe(.68*x,3.98,-1.2,.35,'lemon' if x%2 else 'cream')
            globe(.66*x,2.4,-1.52,.27,paints[x%7])
        # Oversized signs distinguish the shops from a kart or from above.
        if label=='GELATO':
            beam('honey',pt(0,4,-.3),pt(0,6.05,-.3),.2,1.03,12)
            beam('cream',pt(0,5.91,-.3),pt(0,6.1,-.3),1.09,n=12)
            globe(-.49,6.51,-.3,.81,accent)
            globe(.49,6.51,-.3,.81,'cream')
            globe(0,7.44,-.3,.83,paint)
            globe(.21,8.29,-.3,.24,'coral')
        elif label=='SPLASH':
            beam('mint',pt(0,4.05,-.3),pt(0,6.84,-.3),.84,1.24,10)
            box('cream',0,6.92,-.3,2.57,.26,2.57)
            beam('coral',pt(0,7,-.3),pt(.73,8.64,-.3),.16)
            globe(-.78,7.11,.61,.52,'lemon')
        else:
            box('blue',0,4.44,-.3,3.7,.94,2.48)
            beam('slate',pt(-.72,4.8,-.3),pt(-1,6.51,-.3),.23)
            globe(-1,6.69,-.3,.84,'coral')
            for x,c in [(.4,'lemon'),(1.25,'mint')]:
                globe(x,4.89,-.3,.35,c)

    for args in [(1569,'GELATO','rose','mint'),(1578,'ARCADE','blue','lemon'),
                 (1586,'SPLASH','coral','blue'),(1594,'ARCADE','ocean','lemon'),
                 (1601,'GELATO','melon','lilac'),(1608,'SPLASH','mint','blue'),
                 (1615,'ARCADE','plum','lemon')]:
        stall(*args)

    for i,c in [(1573,'lemon'),(1605,'coral'),(1612,'ocean'),(1619,'rose')]:
        frame(terrace(i,6.2),-R[i])
        box('white',0,.83,0,1.66,.14,1.35)
        beam('cedar',pt(0,-.17,0),pt(0,3.5,0),.09)
        for s in (-1,1):
            box('white',s*1.22,.44,0,.68,.14,1.2)
            box(c,s*1.49,.77,0,.12,.65,1.2)
            for z in (-.45,.45):
                box('slate',s*1.22,.17,z,.49,.61,.09)
        for j in range(12):
            p,q=[pt(2.23*cos(a),2.64,2.23*sin(a)) for a in (j*tau/12,(j+1)*tau/12)]
            color=c if j%2 else 'white'
            face(color,[pt(0,3.51,0),q,p])
            face(color,[p,q,(p+q)*.5-up*.29])
    for i in [1599,1612]:
        frame(terrace(i,14),-R[i])
        box('cream',0,.35,0,2.22,1.08,3.61)
        for j in (-1,0,1):
            globe(0,1.13,j,1.04,'spring' if j else 'fern')
            for s in (-1,1):
                globe(s*.49,1.99,j,.23,'rose' if j else 'lemon')
    save('Gelato gardens')
