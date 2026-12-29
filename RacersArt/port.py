"""Outer container terminal, generated with the waterfront's shared atlas."""


def port():
    south=np.array([0.,0.,1.])
    east=np.array([1.,0.,0.])
    frame(np.array([0.,.3,0.]),south)
    # Continuous apron around the north and west sides of the hotel district.
    for x1,x2,end in [(-480,-450,72),(-450,-432,45),(-432,-409,31),
                      (-409,-384,20),(-384,-361,14),(-361,-340,10)]:
        box('slate',(x1+x2)/2,-2.8,(end-34)/2,x2-x1,5,end+34)
        box('stone',(x1+x2)/2,-.3,(end-34)/2,x2-x1,.6,end+34)
    for x,z,d in [(-410,-34,south),(-480,19,east)]:
        frame(np.array([x,.3,z]),d)
        span=140 if x==-410 else 106
        for rail in [2,17]:
            box('ink',0,.03,rail,span,.06,.36)
        box('lemon',0,.05,.4,span,.1,.79)
        for k in range(4,span,7):
            box('ink',k-span/2,-1.7,-.18,1.3,3.55,.56)
            box('cream',k-span/2,.27,1,.75,.66,.75)
    save('Port seawalls')

    def crate(x,y,z,c):
        box(c,x,y+1.35,z,8,2.7,3.3)
        box('cream',x-2.7,y+1.86,z+1.66,1.58,.43,.045)
        for dx in [-3.76,3.76]:
            box('slate',x+dx,y+1.35,z,.12,2.74,3.36)

    def crane(x,z,d,offset):
        frame(np.array([x,.3,z]),d)
        # Double rail bogies, splayed portal legs and striped head beams.
        for s in [-1,1]:
            for k in [2,17]:
                box('ink',s*7,1.1,k,5.2,2.15,2.05)
                box('honey',s*7,2.5,k,5.6,.74,2.47)
                beam('honey',pt(s*7,2.6,k),pt(s*3,34,k),1.46,n=4)
                beam('white',pt(s*5,18,k),pt(s*3,24,19-k),.51,n=4)
            box('honey',s*5,18,9.5,1.55,1.67,16.9)
            # Crown and paired suspension stays.
            beam('coral',pt(s*3,34,2),pt(s*2,53,6),1.1,n=4)
            beam('honey',pt(s*3,34,17),pt(s*2,53,6),1.1,n=4)
            for k in [-32,-17,29]:
                beam('ink',pt(s*2,53,6),pt(s*3,36,k),.144,n=4)
            for h in [33.7,36.1]:
                box('honey',s*3,h,-1,1.13,.86,68)
            for i in range(17):
                h=34 if i%2 else 36
                beam('coral',pt(s*3,h,-35+4*i),pt(s*3,70-h,-31+4*i),.38,n=4)
        box('white',0,53,6,6,1.38,1.85)
        box('coral',0,54.35,6,.83,1.48,.83)
        for k in [-35,2,17,32]:
            box('honey',0,34,k,7.4,1.8,1.42)
        box('slate',0,37.4,26,8.5,3.18,10)
        box('white',0,39.17,26,8.9,.45,10.48)
        box('ocean',0,31.9,19,4.59,3.5,5)
        box('sky',0,32,19,4.89,1.69,5.22)
        box('ink',0,33,offset,7,.96,4.4)
        for s in [-1,1]:
            beam('slate',pt(2.84*s,33,offset),pt(2.84*s,18,offset),.14,n=4)
        box('lemon',0,18,offset,8.47,.72,3.69)
        crate(0,14.95,offset,'coral')
        save('Dock crane '+str(x))

    crane(-370,-34,south,-12)
    crane(-418,-34,south,-5)
    crane(-480,23,east,-16)

    def freighter(x,z,d,name):
        frame(np.array([x,-3,z]),d)
        # Rounded stern and raked bow, layered waterline stripe.
        edge=[(-40,5),(-36,8),(25,8),(35,5),(41,0)]
        edge+=[(a,-b) for a,b in reversed(edge[:-1])]
        for y,r,c in [(-1,.9,'coral'),(1.7,.96,'ink'),(5.3,1,'cream'),(5.8,1,'slate')]:
            ring=[pt(a*r,y,b*r) for a,b in edge]
            if y>-1:
                for j in range(len(ring)):
                    face(paint,[last[j-1],last[j],ring[j],ring[j-1]])
            last,paint=ring,c
        for j in range(len(ring)):
            face('slate',[pt(0,5.8,0),ring[j-1],ring[j]])
        box('white',-29,9,0,9,7.5,12)
        box('ink',-29,13,0,10,1.8,14)
        box('cream',-29,14,0,10.6,.65,14.54)
        box('coral',-35,12,-2,3,7,3.58)
        box('slate',-35,15.7,-2,3.3,1.38,3.82)
        box('white',-29,17,0,.32,6,.32)
        box('white',-29,18,0,.33,.28,4)
        for i in range(6):
            for j in range(4):
                for h in range(1+(2*i+j)%2):
                    crate(-19+i*8.46,5.81+h*2.83,(j-1.5)*3.58,paints[(i*3+j+h)%7])
        save(name)

    freighter(-393,-48,south,'Northern freighter')
    freighter(-495,20,east,'Western freighter')

    # Freight sheds, apron markings and container yards.
    frame(np.array([0.,.3,0.]),south)
    for i in range(6):
        x=-447+i*8.6
        for j in range(3):
            for h in range(1+(i+j)%3):
                crate(x,.03+h*2.8,-11+j*3.76,paints[(i+2*j+3*h)%7])
    for x,z in [(-426,16),(-369,3),(-447,31)]:
        box('slate',x,4,z,27,8,12)
        for k in [-9,0,9]:
            box('honey',x+k,3.3,z+6,7.2,6.6,.24)
            box('ink',x+k,2.94,z+6.16,6.23,5.91,.12)
            box('sky',x+k,4.52,z+6.26,5.67,1,.12)
        for s in [-1,1]:
            face('white',[pt(x-14,10,z),pt(x-14,8,z+6.7*s),
                          pt(x+14,8,z+6.7*s),pt(x+14,10,z)],s<0)
            face('ocean',[pt(x+s*13.5,8,z-6),pt(x+s*13.5,10,z),
                          pt(x+s*13.5,8,z+6)],s<0)
    for i in range(11):
        box('cream',-457,.03,-10+i*7, .36,.06,3.7)
    save('Freight sheds')
