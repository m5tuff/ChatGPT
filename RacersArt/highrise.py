"""Dockside construction site. Executed in coast.py's atlas and mesh context."""


def highrise():
    site = np.array([-295., .3, -12.])
    front = np.array([0., 0., 1.])
    frame(site, front)
    box('slate', 0,-3,0,90,6,44)
    box('stone', 0,-.17,0,89.95,.36,43.95)
    # Wharf coping, rubber fenders and cargo apron.
    box('cream', 0,0,-21.6,90,.5,.75)
    for i in range(-43,44,5):
        box('ink',i,-1.7,-21.9,1.52,4,.9)
        box('lemon',i,.11,-21.6,2.4,.34,.8)
    box('slate',0,.055,16,89,.06,7)
    for i in range(-42,43,7):
        box('cream',i,.105,16,3,.04,.16)
    for z in (-16,-10,-4):
        for x in (-35,32):
            box('honey', x,.08,z,13,.1,.23)
            for k in range(4):
                box('slate' if k%2 else 'cedar',x,.47+k*.77,z+2,11-k,.71,2.95)
            for dx in (-2.9,2.9):
                box('sun',x+dx,1.55,z+2,.28,3.2,3.14)
    # Temporary portacabins, paired walkways and hard hats' safety fence.
    for x in (-37,28,37):
        box('white',x,1.6,7,8,3.2,4.7)
        box('ocean',x,3.3,7,8.35,.33,5)
        box('mint',x-2.8,1.4,9.42,1.5,2.8,.12)
        box('slate',x+1,1.9,9.42,4,1.4,.12)
    for x in range(-42,43,3):
        if -39 <= x <= -27: continue
        box('lemon' if x%2 else 'ink',x,.59,21,3,1.15,.66)
    save('Port worksite')

    # Offset concrete lift shaft breaks the silhouette of the unfinished crown.
    tower = site + np.array([-9.,0.,0.])
    frame(tower,front)
    box('stone',-3,33.5,-1,10,67,8)
    for y in range(42,67,4):
        for x in (-5.6,-1.2):
            box('ink',x,y,3.04,2.5,2.9,.18)
    for x in range(-7,2,2):
        for z in (-4.65,2.65):
            box('cedar',x,68,z,.14,3,.14)
    # Eight complete floors. Rotate the billboard-like glass strips onto each facade.
    box('slate',0,16,0,25.9,32,21.9)
    for dx,dz,w,d in ((0,1,26,11),(0,-1,26,11),(1,0,22,13),(-1,0,22,13)):
        frame(tower,np.array([float(dx),0.,float(dz)]))
        for y in (8,24):
            for side in (-1,1):
                panel(2,side*w*.25,y,d,w*.5,16)
        for x in (-.48,0,.48):
            box('white',x*w,16,d,.48,32,.48)
    frame(tower,front)
    for y in range(0,32,4):
        box('white',0,y+.18,0,26.8,.36,22.8)
    # Exposed floors and two-storey steel outriggers.
    for y in range(32,61,4):
        box('stone',0,y,0,27,.56,23)
        if y in (32,48,60):
            box('honey',0,y-.42,0,27.7,.35,23.7)
        if y in (44,52,60):
            for s in (-1,1):
                box('lemon',0,y+1.19,s*11.3,27,.15,.17)
                box('lemon',s*13.3,y+1.19,0,.17,.15,22.6)
                for x in (-13,0,13):
                    box('honey',x,y+.69,s*11.3,.16,1.27,.16)
    for side in (-1,1):
        for x in (-12,-6,0,6,12):
            h = 32 + (2 if x<=0 else 0)
            box('slate',x,32+h*.5,side*10,.76,h,.76)
        for z in (-4,4):
            box('slate',side*12,48,z,.76,32,.76)
        for y in range(32,60,8):
            for x in (-12,6):
                beam('honey',pt(x,y,side*10),pt(x+6,y+8,side*10),.28,n=4)
            beam('honey',pt(12*side,y,-4),pt(12*side,y+8,4),.28,n=4)
    for x in (-12,-6,0):
        box('slate',x,64,0,.58,.67,21)
    # Construction hoist and blue safety mesh around unfinished corner.
    for x in (4,7):
        box('lemon',x,30,11.8,.38,60,.49)
    for y in range(2,59,3):
        box('honey',5.5,y,11.8,3.3,.25,.35)
    box('coral',5.5,47,13,4,4,2.5)
    box('ink',5.5,47.5,14.28,3.45,1.3,.1)
    box('ocean',-7,37,11.55,13,9,.17)
    box('sky',-13.55,37,0,.17,9,23)
    save('Port rising tower')

    # Hammerhead crane with triangular lattice jib, operator cab and suspended beam.
    frame(site+np.array([14.,0.,0.]),front)
    box('stone',0,1,0,7,2,7)
    for s in (-1,1):
        for t in (-1,1):
            box('lemon',s*1.65,37,t*1.65,.5,74,.5)
        for i in range(18):
            y = 4*i
            a = 1.65*(-1)**i
            beam('honey',pt(a,y,1.65*s),pt(-a,y+4,1.65*s),.26,n=4)
            beam('lemon',pt(1.65*s,y,a),pt(1.65*s,y+4,-a),.26,n=4)
    box('slate',0,73.4,0,6,1.1,5.1)
    box('lemon',0,74.5,0,6,1.1,5.15)
    box('cream',-2,76.8,1.97,3.23,3.5,2.9)
    box('ocean',-2,77,1.97,3.4,2.1,3)
    box('lemon',-2,78.8,1.97,3.8,.42,3.25)
    for s in (-1,1):
        box('lemon',-16,75,1.2*s,68,.49,.42)
        for x in range(-50,18,4):
            for end in (x,x+4):
                beam('honey',pt(end,75,1.2*s),pt(x+2,77.55,0),.21,n=4)
        beam('lemon',pt(0,75,1.4*s),pt(0,85,0),.35,n=4)
    box('lemon',-16,77.55,0,68,.44,.44)
    for x in (-49,-28,17):
        beam('slate',pt(x,77.55,0),pt(0,85,0),.12,n=4)
    for x in range(11,18,2):
        box('slate',x,73.9,0,1.84,3.7,3)
        box('white',x,72.8,0,1.85,.54,3.1)
    for x in (-49,-45,15):
        box('coral',x,76.27,0,1.8,2.8,2.7)
    box('coral',0,85,0,1.1,1,1.1)
    box('ink',-42,74.5,0,3.2,.9,3)
    for s in (-1,1):
        box('slate',-42+s*.7,63,0,.14,23,.14)
        beam('ink',pt(-42,51,0),pt(-42+s*3,47,0),.12,n=4)
    box('lemon',-42,51.4,0,1.9,1.9,1.35)
    box('coral',-42,47,0,10,1.05,1.2)
    save('Port lattice crane')
