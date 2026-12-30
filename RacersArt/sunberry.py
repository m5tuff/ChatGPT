"""Sunberry finish arch and waterfront. Local x is right in the front view."""
from math import sin, cos, pi
import numpy as np
from PIL import Image, ImageDraw, ImageFont
from banner_mark import stamp


def build(face, box, paint, origin, forward, right, posts):
    def pt(x,y,z):
        return origin-right*x+forward*z+np.array([0,y,0])

    def block(m,x,y,z,w,h,d):
        box(m,pt(x,y,z),forward,d,h,w)

    def sheet(m,points):
        for i in range(1,len(points)-1):
            face(m,[points[0],points[i],points[i+1]],[(0,0)]*3)

    def plate(m,outline,z,depth):
        a,b=([pt(x,y,d) for x,y in outline] for d in (z,z-depth))
        sheet(m,a)
        sheet(m,b[::-1])
        for i in range(len(a)):
            face(m,[a[i-1],b[i-1],b[i],a[i]])

    def beam(m,a,b,w,z,d):
        x,y=a
        u,v=b
        t=w*.5/np.hypot(u-x,v-y)
        dx,dy=(v-y)*t,(x-u)*t
        plate(m,[(x+dx,y+dy),(u+dx,v+dy),(u-dx,v-dy),(x-dx,y-dy)],z,d)

    def tube(m,a,b,r,r2=None,n=10):
        a,b=pt(*a),pt(*b)
        axis=(b-a)/np.linalg.norm(b-a)
        u=np.cross(axis,[0,1,0] if abs(axis[1])<.9 else [1,0,0])
        u/=np.linalg.norm(u)
        v=np.cross(axis,u)
        ring=[u*cos(2*pi*i/n)+v*sin(2*pi*i/n) for i in range(n)]
        A=[a+r*t for t in ring]
        B=[b+(r if r2 is None else r2)*t for t in ring]
        for i in range(n):
            face(m,[A[i-1],A[i],B[i],B[i-1]])
        sheet(m,B)
        sheet(m,A[::-1])

    for m,c in dict(alloy='444764',midnight='15152e',indigo='102f89',ice='bad6ff',
                    pearl='fff5de',saffron='ffa521',wood='975430',deck='d8a164',
                    leaf='477908',lime='c2e123',coral='ff4827',petal='ffce18').items():
        paint(m,c,.38)
    for m,c,g in [('neon','ff520b',1.12),('bulb','ffba49',1.25),('signal','ff0011',.58),
                  ('diode','ff6341',.85),('azure','148bff',1.8)]:
        paint(m,c,glow=g)

    # Build each casting as a convex profile with a true bevel on both faces.
    def casting(m,outline,depth,lip=.055,edge='alloy'):
        p=np.array(outline,dtype=float)
        if np.sum(p[:,0]*np.roll(p[:,1],-1)-p[:,1]*np.roll(p[:,0],-1))<0:
            p=p[::-1]
        delta=np.roll(p,-1,axis=0)-p
        normal=np.column_stack((-delta[:,1],delta[:,0]))/np.linalg.norm(delta,axis=1)[:,None]
        bisector=normal+np.roll(normal,1,axis=0)
        inner=p+lip*bisector/(normal*bisector).sum(axis=1)[:,None]
        plate(edge,p,depth-lip,2*(depth-lip))
        for f in (-1,1):
            rim=[pt(x,y,f*(depth-lip)) for x,y in p]
            cap=[pt(x,y,f*depth) for x,y in inner]
            sheet(m,cap[::f])
            for i in range(len(p)):
                face(edge,[rim[i-1],rim[i],cap[i],cap[i-1]][::f])

    def casing(m,x,y,w,h,d,r,edge='alloy'):
        a,b=x-w/2,x+w/2
        c,e=y-h/2,y+h/2
        casting(m,[(a+r,c),(b-r,c),(b,c+r),(b,e-r),(b-r,e),(a+r,e),(a,e-r),(a,c+r)],
                d,r*.46,edge)

    paint('champagne','ffce69',.24,glow=.22)
    paint('enamel','182e63',.31)
    paint('brass','de8117',.3,glow=.16)
    paint('rim','8594b4',.33)
    paint('spark','fff1a4',glow=1.6)
    paint('strip','ff1003',glow=.85)
    paint('gilt','ff9b0a',.26,glow=.45)
    paint('flame','ff4820',glow=1.5)
    paint('crown','d4e531',.43,glow=.13)
    paint('newleaf','94b811',.56,glow=.1)
    paint('Grid bloom','ffffff')
    paint('sunlit','ffda83',glow=.62)
    paint('hibiscus','f31332',.47,glow=.12)
    paint('tangerine','ff811a',.52,glow=.22)
    paint('underside','204117',.63)
    def glow(x,y,z,w,h,angle=0):
        for f in (-1,1):
            face('Grid bloom',[pt(x+u*w*cos(angle)-v*h*sin(angle),
                                  y+v*h*cos(angle)+u*w*sin(angle),f*z)
                               for u,v in [(-.5,-.5),(.5,-.5),(.5,.5),(-.5,.5)]])

    # Map the entire panel in one planar projection to preserve the type across the bevel.
    title=Image.new('RGB',(2220,368))
    draw=ImageDraw.Draw(title)
    for y in range(368):
        t=y/368
        draw.line((0,y,2220,y),(9,39+int(35*(1-t)),122+int(54*(1-t))))
    for s in (-1,1):
        for dx,c in [(0,'#0064bd'),(68,'#0784e4')]:
            draw.polygon([(1110+s*(x-dx),y) for x,y in [(1090,0),(1037,0),(923,154),(984,125)]],c)
    font=ImageFont.truetype('/usr/share/fonts/truetype/dejavu/DejaVuSans-BoldOblique.ttf',153)
    for y,c in [(204,'#041336'),(197,'#071953'),(189,'#bbbcdc'),(183,'#ffffff')]:
        draw.text((1277,y),'GODOT KART GP',font=font,fill=c,anchor='mm')
    stamp(title,396,182,253)
    paint('Title','ffffff',image=title)
    crest=Image.new('RGB',(256,480),'#103699')
    stamp(crest,128,156,187)
    draw=ImageDraw.Draw(crest)
    for s in (-1,1):
        for i in range(4):
            x=128+s*(91-18*i)
            y=271+30*i
            draw.polygon([(x,y),(x+s*6,y+32),(x-s*12,y+46),(x-s*16,y+17)],'#fff6de')
            draw.polygon([(x-s*41,y+24),(x-s*18,y+28),(x-s*12,y+46),(x-s*33,y+39)],'#ffda82')
    draw.polygon([(108,290),(148,290),(140,335),(116,335)],'white')
    draw.rectangle((125,334,131,356),'white')
    draw.rectangle((108,354,148,362),'white')
    paint('Laurels','ffffff',image=crest)

    def decal(m,x,y,z,w,h,s=1):
        face(m,[pt(x+s*a*w/2,y+b*h/2,z) for a,b in [(-1,-1),(1,-1),(1,1),(-1,1)]])

    block('midnight',0,6.34,0,16.9,1.29,1.45)
    block('alloy',0,5.67,0,16.8,.18,1.64)
    block('rim',0,5.59,0,16.8,.045,1.69)
    for s in (-1,1):
        x=s*9.67
        def shell(m,points,d,r=.055,edge='alloy'):
            casting(m,[(s*a,b) for a,b in points],d,r,edge)
        shell('alloy',[(8.46,0),(10.9,0),(10.68,1.34),(10.52,1.49),(8.85,1.49),(8.67,1.3)],1.26,.105,'rim')
        # Brushed aluminium corner covers, with enamel inlays and brass studs.
        shell('rim',[(8.52,.05),(8.88,.05),(9.05,1.43),(8.89,1.43),(8.71,1.28)],1.285,.035,'ice')
        for f in (-1,1):
            for y in (.22,1.18):
                tube('midnight',(s*8.81,y,1.285*f),(s*8.81,y,1.30*f),.052,n=6)
        casing('midnight',x,2.88,1.86,3.54,.96,.13)
        casing('indigo',x,2.93,1.4,2.99,1.03,.089,'blue')
        shell('midnight',[(10.28,1.33),(11.24,1.33),(10.67,4.56),(10.24,4.56)],.76)
        casing('alloy',x,4.49,2.31,.29,1.09,.084,'rim')
        casing('neon',x,4.51,1.85,.126,1.12,.048,'brass')
        block('spark',x,4.52,0,1.64,.045,2.26)
        glow(x,4.52,1.15,2.5,.52)
        block('azure',x-s*.857,2.98,0,.065,2.55,1.94)
        shell('enamel',[(8.55,4.54),(10.82,4.54),(10.73,5.14),(9.18,6.98),(6.92,6.98)],1,.085)
        shell('brass',[(9.12,4.82),(10.42,4.82),(8.99,6.6),(7.81,6.6)],1.05,.05,'champagne')
        shell('pearl',[(9.16,4.89),(10.27,4.89),(8.94,6.53),(7.97,6.53)],1.07,.028,'champagne')
        shell('midnight',[(4.26,5.8),(7.44,5.8),(6.06,7.53),(4.26,7.53)],.765)
        for f in (-1,1):
            decal('Laurels',x,2.92,f*1.04,1.27,2.69,f)
            beam('strip',(s*10.83,1.5),(s*10.48,4.07),.132,f*.85,.04)
            beam('bulb',(s*10.83,1.5),(s*10.48,4.07),.061,f*.88,.02)
            # Faceted racing checks stay inside the angled shoulders.
            for j in range(2):
                for i in range(5-j):
                    a,b=4.62+i*.545,5.91+j*.53
                    corners=[pt(s*(a+u*.545),b+v*.53,.795*f) for u,v in [(0,0),(1,0),(1,1),(0,1)]]
                    center=pt(s*(a+.225),b+.305,.87*f)
                    for k in range(4):
                        m=(('ice','pearl','rim','pearl') if (i+j)%2 else ('enamel','alloy','midnight','alloy'))[k]
                        sheet(m,[corners[k-1],corners[k],center])
            for a,b in [((8.86,6.83),(7.33,6.83)),((7.33,6.83),(6.14,7.61)),((6.14,7.61),(4.5,7.61))]:
                for mat,width,z in [('midnight',.42,1.015),('strip',.269,1.075),('flame',.137,1.097),('spark',.038,1.122)]:
                    beam(mat,(s*a[0],a[1]),(s*b[0],b[1]),width,z*f,.024)
            # Let the light piping roll around the outside of each shoulder.
            beam('brass',(s*9.02,6.51),(s*10.34,4.87),.086,f*1.092,.024)
            for dx in (-.68,.68):
                for h in (1.69,4.17):
                    tube('brass',(x+dx,h,1.032*f),(x+dx,h,1.063*f),.047,n=6)
            # Suspended aimable spots under the truss.
            u=s*7.19
            tube('alloy',(u,5.64,0),(u,5.24,0),.083)
            tube('midnight',(u,5.31,0),(u-s*.12,5.13,f*.36),.24,.317,12)
            tube('brass',(u-s*.12,5.13,f*.36),(u-s*.134,5.11,f*.39),.175,.15,12)
        glow(s*10.66,2.81,.94,.75,3.82,s*.134)
        glow(s*7.07,5.08,.46,.54,.5)
        glow(s*8.85,3.03,1.1,.2,2.92)
        glow(s*8.01,6.83,1.16,2.86,1.12)
        glow(s*5.89,7.61,1.17,1.82,.81)
        glow(s*6.71,7.23,1.17,2.44,1.09,-s*.58)
        # Trussed lamps and stitched cloth with a rolled free edge.
        casing('alloy',s*8.65,7.21,2.27,.14,.42,.045)
        for off in (-.58,.58):
            block('midnight',s*(8.63+off),7.36,0,.112,.44,.25)
            beam('midnight',(s*(8.63+off),7.21),(s*(9.6+off),6.08),.09,.24,.46)
        casing('midnight',s*8.63,7.88,1.75,.79,.38,.105)
        for off in (-.386,.386):
            casing('neon',s*(8.63+off),7.88,.689,.526,.414,.055,'champagne')
            for i in range(3):
                for j in range(2):
                    block('spark',s*(8.63+off+.205*(i-1)),7.78+j*.207,0,.164,.158,.86)
            glow(s*(8.63+off),7.88,.455,1.79,1.47)
        tube('wood',(5.34*s,7.36,0),(5.72*s,9.44,0),.067)
        tube('brass',(5.72*s,9.37,0),(5.74*s,9.51,0),.13,.098)
        tube('champagne',(5.74*s,9.51,0),(5.75*s,9.58,0),.098,.023)
        def flag(i,j):
            t=i/24
            return pt(s*(5.68+1.68*t-.048*j),9.33-.251*j+.12*sin(t*6.6)-.12*t,
                      .244*sin(t*7.8+.21*j)+.065*sin(t*15))
        for i in range(24):
            for j in range(4):
                face('midnight' if (i//4+j)%2 else 'pearl',[flag(i,j),flag(i+1,j),flag(i+1,j+1),flag(i,j+1)])
        # Snow-streaked summit with two smaller peaks set into the crown.
        plate('enamel',[(0,7.63),(s*3.13,7.63),(s*1.53,8.4),(0,8.95)],.84,1.68)
        for f in (-1,1):
            def facet(m,points,d):
                sheet(m,[pt(s*a,b,f*d) for a,b in points])
            facet('blue',[(0,8.91),(2.42,7.84),(.37,7.84)],.871)
            facet('rim',[(0,8.91),(1.96,7.96),(.48,8.42)],.893)
            facet('ice',[(0,8.91),(1.28,8.26),(.49,8.49),(.74,8.17)],.917)
            facet('ice',[(1.53,8.36),(2.63,7.87),(1.52,8.19)],.938)
            # Faceted snow on the frontal ridge catches the skylight.
            facet('ice',[(0,8.87),(.03,8.52),(.47,8.44)],.955)
            facet('pearl',[(0,8.87),(.47,8.44),(1.24,8.21)],.958)
            facet('rim',[(.47,8.44),(.65,8.14),(1.24,8.21)],.959)
        for a,b in [((0,8.96),(1.35,8.33)),((1.35,8.33),(1.54,8.42)),((1.54,8.42),(3.13,7.64))]:
            for m,width,d in [('brass',.21,.96),('champagne',.12,.99),('spark',.032,1.01)]:
                beam(m,(s*a[0],a[1]),(s*b[0],b[1]),width,d,2*d)
    for m,w,b,t,z,r,e in [('midnight',5.93,5.49,7.89,1.14,.073,'alloy'),
                          ('gilt',5.87,5.55,7.85,1.23,.049,'champagne'),
                          ('indigo',5.57,5.81,7.65,1.26,.034,'enamel')]:
        casting(m,[(-w,t),(w,t),(w-1.29,b),(1.29-w,b)],z,r,e)
    for f in (-1,1):
        coords=[(-4.25,5.84),(4.25,5.84),(5.49,7.61),(-5.49,7.61)]
        face('Title',[pt(f*x,y,f*1.274) for x,y in coords],[(.5+x/11,(y-5.84)/1.77) for x,y in coords])
        # Beaded gold profile in front of the navy casting. The central line
        # and amber corners pick up light even underneath the arch's cap.
        for s in (-1,1):
            beam('gilt',(s*5.747,7.789),(s*4.38,5.655),.238,1.287*f,.013)
            beam('champagne',(s*5.813,7.821),(s*4.433,5.627),.05,1.309*f,.013)
            beam('brass',(s*5.634,7.762),(s*4.309,5.668),.046,1.31*f,.013)
            beam('sunlit',(s*5.742,7.785),(s*5.43,7.292),.082,1.32*f,.012)
        beam('champagne',(-5.788,7.804),(5.788,7.804),.067,1.326*f,.013)
        beam('gilt',(-4.39,5.651),(4.39,5.651),.157,1.305*f,.02)
        beam('spark',(-4.27,5.683),(4.27,5.683),.036,1.333*f,.02)
    for s in (-1,1):
        glow(s*5.645,7.71,1.38,1.48,.65)
        glow(s*4.437,5.74,1.38,1.41,.63)
        glow(s*1.94,5.684,1.39,3.54,.59)
        glow(s*1.12,8.42,1.051,2.99,.53,-s*.435)
    block('neon',0,5.694,0,8.45,.077,2.47)
    block('spark',0,5.696,0,8.34,.031,2.48)
    glow(0,5.69,1.38,10,.69)
    casing('midnight',0,4.87,4.74,1.02,.424,.118,'rim')
    for s in (-1,1):
        for a,b in [((2.3,5),(2.58,5.15)),((2.58,5.15),(2.63,5.62))]:
            beam('midnight',(s*a[0],a[1]),(s*b[0],b[1]),.058,.09,.15)
    # Small cable tethers, a gold perimeter and visor separations above the lamps.
    for f in (-1,1):
        for i in range(-2,3):
            block('alloy',i*.89,5.3,f*.535,.82,.057,.168)
        for x in [-2.235,2.235]:
            for y in [4.52,5.21]:
                tube('brass',(x,y,.42*f),(x,y,.46*f),.047,n=6)
    for i in range(-2,3):
        x=i*.89
        block('midnight',x,5.43,0,.12,.38,.35)
        for f in (-1,1):
            tube('alloy',(x,4.87,.42*f),(x,4.87,.49*f),.441,.425,24)
            tube('midnight',(x,4.87,.49*f),(x,4.87,.61*f),.405,.356,24)
            tube('signal',(x,4.87,.61*f),(x,4.87,.625*f),.289,n=28)
            for n,r in [(1,0),(7,.082),(13,.163),(19,.239)]:
                for j in range(n):
                    a=j*2*pi/n
                    u,v=x+r*cos(a),4.87+r*sin(a)
                    tube('diode',(u,v,.625*f),(u,v,.64*f),.022,n=5)

    # Thin inlaid borders along the chequered timing stripe.
    for z in (-.39,1.09):
        block('brass',0,.025,z,15.73,.018,.079)
        block('bulb',0,.036,z,15.73,.009,.038)

    # Timber coping, double ropes and a continuous return to the rail.
    block('deck',-11.53,-.42,-10,5.6,1.04,78)
    block('deck',12,-.55,-18,5,1.1,68)
    for i in range(-48,29,2):
        block('wood',-11.84,.11,i,4.88,.015,.027)
    for i in range(-48,29,3):
        block('wood',-11.26,.62,i,.27,1.19,.27)
        block('deck',-11.26,1.23,i,.3,.11,.3)
        if i==27: break
        for h in (.59,1.04):
            def rope(t):
                return (-11.26,h-.22*sin(pi*t),i+3*t)
            for k in range(5):
                tube('wood',rope(k/5),rope((k+1)/5),.05,n=6)
    for j in range(6):
        z=-9-j*7
        x=-12.55
        tube('wood',(x,0,z),(x,2.58,z),.055)
        for k in range(12):
            def edge(a,h):
                return pt(x+1.62*cos(a*pi/6),h,z+1.62*sin(a*pi/6))
            m='pearl' if k%2 else ('red' if j%2 else 'saffron')
            sheet(m,[edge(k,2.22),edge(k+1,2.22),pt(x,2.87,z)])
            face(m,[edge(k,2.22),edge(k+1,2.22),edge(k+1,2.04),edge(k,2.04)])
        for d in (-.88,.88):
            block('wood',x,.55,z+d,1.9,.13,.69)
            block('ice',x,.65,z+d,1.86,.11,.61)
            for sign in (-1,1):
                block('wood',x+sign*.73,.3,z+d,.11,.57,.69)

    # Low, folded leaf blades and five-petal flowers. Keep the kerbs clear.
    rng=np.random.default_rng(108)
    def bed(x,z,length):
        block('alloy',x,.39,z,1.64,.76,length)
        block('underside',x,.835,z,1.55,.09,length-.1)
        if z>0:
            # Illuminated vertical badges along the promenade approach.
            for f in (-1,1):
                b=z+f*length/2
                block('rim',x,.46,b,1.78,.86,.23)
                block('midnight',x,.46,b+f*.115,.33,.79,.05)
                block('brass',x,.46,b+f*.15,.21,.76,.045)
                block('spark',x,.47,b+f*.184,.083,.58,.035)
                face('Grid bloom',[pt(x+u,.47+v,b+f*.21) for u,v in
                                   [(-.61,-.77),(.61,-.77),(.61,.77),(-.61,.77)]])
        block('ice',x,.76,z,1.71,.12,length+.04)
        block('saffron',x,.36,z,1.66,.102,length+.01)
        for i in range(int(length*4)):
            a,b=x+rng.uniform(-.44,.44),z+rng.uniform(-length*.45,length*.45)
            y=rng.uniform(1.14,1.54)
            root=pt(a,.87,b)
            for k in range(7):
                angle=i+k*2*pi/7
                d=pt(cos(angle),0,sin(angle))-origin
                side=pt(-sin(angle),0,cos(angle))-origin
                peak=pt(a,y-.11,b)+d*.31
                tip=pt(a,.945,b)+d*.69
                for sign in (-1,1):
                    edge=peak+(side*sign*.18)-[0,.12,0]
                    m='underside' if k%3==1 else ('leaf' if sign<0 else 'lime')
                    face(m,[root,edge,tip,peak])
            # Cup each blossom around a golden central disk. Two-tone lobes
            # retain a rounded silhouette even when backlit from the seafront.
            c=pt(a,y+.085,b)
            hue,highlight=(('hibiscus','coral'),('tangerine','petal'),('petal','sunlit'))[i%3]
            for k in range(5):
                angle=k*2*pi/5+i
                p=c+.276*pt_offset(angle)
                side=pt_offset(angle+pi/2)*.14
                nose=.077*pt_offset(angle)
                face(hue,[c,p-side,p+nose-side*.56,p])
                face(highlight,[c,p,p+nose+side*.56,p+side])
                sheet(highlight,[p,p+nose-side*.56,p+nose+side*.56])
            tube('petal',(a,y+.07,b),(a,y+.145,b+.085),.094,.071,7)

    def pt_offset(angle):
        return pt(cos(angle),.43+.75*sin(angle),-.66*sin(angle)+.35)-origin

    for s in (-1,1):
        bed(9.68*s,2.55,2.89)
        for z in (2.1,-15,-28,-41):
            x=s*(11.41 if z>0 else 10.79)
            posts.append(pt(x,1.7,z))
            tube('midnight',(x,0,z),(x,5.42,z),.115,.075)
            tube('alloy',(x,0,z),(x,1.03,z),.23,.17)
            tube('saffron',(x,.91,z),(x,1.02,z),.19)
            tube('midnight',(x,5.11,z),(x,5.28,z),.29,.34,6)
            tube('bulb',(x,5.28,z),(x,5.72,z),.29,.43,6)
            tube('midnight',(x,5.72,z),(x,6.03,z),.55,.09,6)
            for k in range(6):
                a=k*pi/3
                tube('midnight',(x+.29*cos(a),5.24,z+.29*sin(a)),(x+.43*cos(a),5.75,z+.43*sin(a)),.03,n=5)
            block('wood',x+s*.74,4.97,z,1.68,.084,.085)
            block('indigo',x+s*.85,3.8,z,1.1,2.21,.04)
            tube('brass',(x+s*1.45,4.97,z),(x+s*1.66,4.97,z),.107,.046)
            for side in (-1,1):
                u=x+s*.85
                sheet('brass',[pt(u-.55*side,2.71,z),pt(u+.55*side,2.71,z),pt(u+.55*side,2.29,z)])
                sheet('champagne',[pt(u-.55*side,2.71,z+.02),pt(u+.55*side,2.43,z+.02),pt(u+.55*side,2.29,z+.02)])
            for f in (-1,1):
                decal('Laurels',x+s*.85,3.8,z+f*.03,1.1,2.2,f)
        for z in (-9,-21,-34):
            bed(s*9.76,z,3.9)

    bed(9.68,6.73,3.52)
    # Glass storefronts on the land side with deep canvas awnings.
    paint('lagoon','2363a1',.19)
    for i in range(5):
        z=-8-10*i
        h=[12,8,15,10,7][i]
        block('lagoon',18,h*.5,z,7,h,9.96)
        for j in range(0,h,3):
            block('pearl',17.85,j+.15,z,7.6,.33,10)
        for j in range(5):
            block('alloy',14.39,h*.5,z+j*2-5,.27,h,.14)
        for j in range(14):
            a=z-4.2+j*.6
            m='pearl' if j%2 else 'red'
            beam(m,(14.28,3.75),(12.48,3),.115,a,.6)
            block(m,12.48,2.91,a-.3,.1,.25,.6)
        for j in range(6):
            block('wood',14.05,h*.5,z-4.9+j*.21,.48,h,.13)
        block('pearl',17.9,h,z,7.93,.36,10.06)
        block('leaf',15.17,h+.4,z,1.17,.54,8.7)

    # Arched pinnate fronds sweep into the upper corners of the establishing shot.
    def palm(x,z,height,radius):
        posts.append(pt(x,1.65,z))
        tube('wood',(x,0,z),(x,height,z),.31,.155,9)
        for j in range(1,int(height*3)):
            tube('Endgrain',(x,j/3,z),(x,j/3+.046,z),.33-.15*j/(height*3),n=9)
        for k in range(16):
            angle=k*2.4
            reach=radius*(.86+.14*cos(k*1.7))
            rise=height*.24*(1+(k%4)*.23)
            def frond(t,d=0,h=0):
                return pt(x+reach*t*cos(angle)-d*sin(angle),
                          height+rise*t*(1-1.42*t)-h,
                          z+reach*t*sin(angle)+d*cos(angle))
            for j in range(10):
                t=j*.09
                w=.135*radius*sin((t+.12)*pi)**.66
                for s in (-1,1):
                    face(('leaf','lime','underside','leaf','lime')[(k+s)%5],
                         [frond(t),frond(t+.09),frond(t+.196,s*w*.86,.31),
                          frond(t+.052,s*w,.225)])
        if z>0:
            # Mature fronds droop below the young, stiff upper crown.
            # Fold each leaflet around a midrib to give it a lit edge.
            for k in range(7):
                angle=(0 if x<0 else pi)+(k-3)*.318
                reach=radius*(.86+.13*cos(k*4))
                fall=1.8+.77*sin(1.7*k)
                for j in range(13):
                    t=.069*j
                    def leaf(u,w,h):
                        return pt(x+reach*u*cos(angle)-w*sin(angle),
                                  height+1.79*u*(1-u)-fall*u*u-h,
                                  z+reach*u*sin(angle)+w*cos(angle))
                    for s in (-1,1):
                        span=radius*.113*sin(pi*(t+.089))**.81
                        tip=leaf(t+.171,s*span*.87,.39)
                        shoulder=leaf(t+.065,s*span,.27)
                        rib=leaf(t+.089,s*span*.56,.093)
                        m=('leaf','newleaf','crown','lime')[(k+s+1)%4]
                        face(m,[leaf(t,0,0),leaf(t+.07,0,0),tip,rib])
                        face('newleaf' if s==1 else 'leaf',[leaf(t,0,0),rib,tip,shoulder])

    palm(-11.86,8.2,9.85,5.42)
    palm(12.1,2.4,8.43,4.13)
    for i in range(4):
        palm(11.45,-11.2-i*10,7.36+.7*sin(i*4),3.24)

    # A red-hulled day sailer between the promenade and the distant fleet.
    x,z=-38,-26
    tube('wood',(x,-2.62,z),(x,5.63,z),.039)
    for s in (-1,1):
        for j in range(7):
            def sail(t):
                return pt(x+s*(.1+2.58*(1-t)),-2.27+7.54*t,z)
            def mast(t):
                return pt(x+s*.115,-2.27+7.54*t,z)
            face('coral' if j in (1,4) and s<0 else 'pearl',
                 [mast(j/7),sail(j/7),sail((j+1)/7),mast((j+1)/7)])
    plate('red',[(x-3.08,-2.4),(x+3.08,-2.4),(x+2.1,-3.22),(x-2,-3.22)],z+.61,1.22)
    block('pearl',x,-2.36,z,6.2,.12,1.28)
    block('wood',x,-2.25,z,5.4,.085,.65)
    block('pearl',x+.6,-2.13,z,.92,.28,.66)
    block('lagoon',x+.6,-2.08,z+.34,.77,.1,.036)
    for u in (-2.4,-1.7,-1.,1.,1.7,2.4):
        tube('wood',(x+u,-2.32,z+.57),(x+u,-1.955,z+.57),.028,n=5)
    tube('pearl',(x-2.45,-1.955,z+.57),(x+2.45,-1.955,z+.57),.033,n=5)
    for side in (-1,1):
        tube('midnight',(x+2.69*side,-2.3,z),(x+.08*side,5.28,z),.019,n=5)
    sheet('red',[pt(x,5.63,z),pt(x+.86,5.45,z),pt(x,5.22,z)])
