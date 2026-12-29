"""Moored craft. Executed by coast.py to share its material atlas and mesh batches."""


def fleet():
    # center, half-length, half-beam, freeboard, livery, vessel, bow direction
    for x, length, width, deck, accent, kind, sign in [
        (-395, 8, 3.2, 1.65, 'coral', 'Trawler', 1),
        (-373, 10, 3.45, 1.85, 'mint', 'Cruiser', -1),
        (-347, 12.5, 4.25, 2.45, 'blue', 'Ferry', 1),
        (-322, 8.6, 3.25, 1.65, 'lemon', 'Trawler', -1),
        (-301, 10.1, 3.5, 1.85, 'rose', 'Cruiser', 1),
    ]:
        tangent = berth(x+1) - berth(x)
        tangent[1] = 0
        tangent /= np.linalg.norm(tangent)
        offshore = np.cross(tangent, up)
        origin = berth(x) + offshore * (width + 2.25)
        origin[1] = -3
        frame(origin, offshore*sign)
        profile = [(-1, .6), (-.89, .93), (-.62, 1), (.41, 1),
                   (.69, .86), (.88, .54), (1, .07)]
        outline = profile + [(a,-b) for a,b in reversed(profile)]

        def ring(y, scale):
            return [pt(length*a*scale,y,width*b*scale) for a,b in outline]

        lower = ring(-.58,.81)
        for h, scale, c in [(.29,.92,'ink'),(.54,.94,'white'),
                            (deck-.24,1,accent),(deck-.13,1.02,'ink'),
                            (deck,1.02,'white'),(deck,.93,'white')]:
            upper = ring(h,scale)
            for i in range(len(upper)):
                face(c,[lower[i-1],lower[i],upper[i],upper[i-1]])
            lower = upper
        for i in range(len(upper)):
            face('peach',[pt(0,deck,0),upper[i-1],upper[i]])
            beam('white',upper[i],upper[i]+up*.65,.05,n=4)
            beam('white',upper[i-1]+up*.65,upper[i]+up*.65,.055,n=4)

        # Cleats, lines and capped bollards follow the actual seawall.
        for end in (-1,1):
            start = pt(end*length*.49,deck+.14,-sign*width*.85)
            post = berth(float(start[0]+end*sign*2)) - offshore*.22
            beam('ink',post,post+up*.78,.21)
            beam('lemon',post+up*.58,post+up*.8,.32)
            middle = (start+post)*.5
            beam('cream',start,middle,.065)
            beam('cream',middle,post+up*.5,.065)
            for a in [-.63,-.26,.11,.48]:
                p = pt(length*a,deck,width*end)
                beam('ink',p,p-up*1.17,.23)
                beam('white',p-up*.46,p-up*.65,.24)

        def cabin(dx,y,w,d,h):
            box('white',dx,y+h*.23,0,w,h*.46,d)
            box('slate',dx,y+h*.69,0,w*.985,h*.47,d*.975)
            for i in range(6):
                box('cream',dx+w*(i/5-.5),y+h*.69,0,.115,h*.46,d)
            box('white',dx,y+h*.96,0,w+.39,h*.12,d+.42)
            box(accent,dx,y+h*1.04,0,w+.09,.13,d+.1)

        if kind == 'Ferry':
            cabin(-1.35,deck,16.3,6.52,2.52)
            cabin(2,deck+2.6,7.8,5.51,2.26)
            for z in (-1.75,1.75):
                box('coral',-5,deck+4,z,1.94,3.04,1.68)
                box('cream',-5,deck+4.97,z,2,.47,1.74)
                box('ink',-5,deck+5.52,z,2.14,.42,1.86)
            mast, roof = .4, deck+5
        elif kind == 'Trawler':
            cabin(1.7,deck,4.91,4.39,2.67)
            for i in range(3):
                for j in range(2):
                    box(['wood','ocean','honey'][i],-2-i*1.49,deck+.47,j*1.85-.92,1.39,.94,1.68)
            for z in (-2.23,2.23):
                beam('lemon',pt(-4,deck,z),pt(-6,deck+4.8,z),.14)
            beam('lemon',pt(-6,deck+4.8,-2.36),pt(-6,deck+4.8,2.36),.16)
            mast, roof = 1.7, deck+2.78
        else:
            cabin(-.2,deck,10.6,4.95,1.9)
            cabin(-1.1,deck+2,5.2,3.94,1.45)
            for a in [-7,6.45]:
                for z in (-.87,.87):
                    box('white',a,deck+.29,z,2.12,.58,1.39)
                    box('aqua',a,deck+.6,z,1.92,.1,1.18)
            mast, roof = -1.6, deck+3.51

        beam('white',pt(mast,roof-.18,0),pt(mast,roof+3,0),.13,.061)
        box('cream',mast,roof+1.23,0,.32,.24,2.31)
        box('coral',mast-.76,roof+2.59,0,1.52,.72,.07)
        box('lemon',mast,roof+3.06,0,.24,.21,.24)
        save('Harbor '+kind+' '+str(-x))
