"""Moored craft. Executed by coast.py to share its material atlas and mesh batches."""


def fleet():
    # Local +X points toward the quay. Vary hull lengths and regatta colors.
    for x, length, accent, trim in [
        (-397, 8.5, 'coral', 'lemon'),
        (-377, 10, 'blue', 'aqua'),
        (-357, 9.2, 'lemon', 'coral'),
        (-337, 11, 'mint', 'blue'),
        (-317, 8.7, 'rose', 'plum'),
        (-297, 10.4, 'ocean', 'lemon'),
    ]:
        width, deck = .321*length, .17*length
        tangent = berth(x+1) - berth(x)
        tangent[1] = 0
        tangent /= np.linalg.norm(tangent)
        offshore = np.cross(tangent, up)
        # Swing the stern 30 degrees around the fixed bow, leaving both quay cleats in place.
        bow = berth(x) + offshore * 2.25
        bow[1] = -3
        angle = -pi/6
        stern = offshore*cos(angle) + tangent*sin(angle)
        frame(bow + stern*length, tangent*cos(angle) - offshore*sin(angle))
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
            start = pt(length*.82,deck+.14,end*width*.54)
            cleat = bow + offshore*(length*.18) + tangent*(end*width*.54)
            post = berth(float(cleat[0]+end*2.35)) - offshore*.22
            beam('ink',post,post+up*.78,.21)
            beam('lemon',post+up*.58,post+up*.8,.32)
            middle = (start+post)*.5
            beam('cream',start,middle,.065)
            beam('cream',middle,post+up*.5,.065)
            for a in [-.63,-.26,.11,.48]:
                p = pt(length*a,deck,width*end)
                beam('ink',p,p-up*1.17,.23)
                beam('white',p-up*.46,p-up*.65,.24)

        # Low wheelhouse, foredeck hatch, stern well and cushioned benches.
        box('white',0,deck+.38,0,length*.79,.76,width*1.41)
        box('slate',0,deck+1,0,length*.69,.51,width*1.25)
        for a in [-.34,-.14,.14,.34]:
            box('white',length*a,deck+1,0,.11,.52,width*1.27)
        box('white',0,deck+1.32,0,length*.76,.2,width*1.37)
        box(accent,-1,deck+1.46,0,1.31,.1,1.87)
        box('slate',length*.6,deck+.08,0,1.18,.16,1.38)
        box('wood',-length*.64,deck+.06,0,length*.39,.12,width*1.28)
        for side in (-1,1):
            box('white',-length*.65,deck+.34,side*width*.57,length*.4,.65,.82)
            box(accent,-length*.65,deck+.72,side*width*.57,length*.39,.13,.8)

        mast = .16*length
        top = deck+2.01*length
        boom = deck+2.65
        beam('white',pt(mast,deck,0),pt(mast,top,0),.14,.075)
        beam('slate',pt(mast,boom,0),pt(-length*.79,boom,-.25*length),.093)
        beam('slate',pt(mast,top-.24,0),pt(length*.95,deck,0),.041)
        for side in (-1,1):
            beam('cream',pt(mast,top-.2,0),pt(-.3*length,deck,side*width),.029)

        # The mainsail and jib swell on a curved grid to catch the light
        # and retain a readable silhouette in the overhead view.
        for side in [-1,1]:
            def cloth(u,v):
                reach = (1-v)*length
                span = .93 if side < 0 else .69
                x0 = mast+side*(.14+u*reach*span)
                y0 = boom+.12+v*(top-boom-1.42)
                z0 = -reach*(.18*sin(pi*u)+(.25 if side < 0 else .035)*u)
                return pt(x0,y0,z0)
            rows = [0,.055,.23,.265,.415,.56,.61,.8,.85,.998]
            stripes = [trim,accent,'white',accent,'white',trim,accent,'white',accent]
            for a,b,color in zip(rows,rows[1:],stripes):
                if side > 0 and a in (.055,.265,.61):
                    color = 'cream'
                for j in range(6):
                    u,w = j/6,(j+1)/6
                    patch = [cloth(u,a),cloth(w,a),cloth(w,b),cloth(u,b)]
                    face(color,patch)
                    face(color,patch,True)
        flag = [pt(mast,top,0),pt(mast-2.53,top-.45,.47),pt(mast,top-.91,0)]
        face(accent,flag)
        face(accent,flag,True)
        save('Regatta sloop '+str(-x))
