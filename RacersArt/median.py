"""University greenway. Loaded by coast.py, with maples planted by island.py."""
def campus_median():
    openings=json.loads((root/'road/crossings.json').read_text())
    def profile(i):
        t=min(1,min(i-698,899-i)/12)
        for a,b in openings:
            t=min(t,max(0,a-i,i-b)/5)
        return t*t*(3-2*t)
    def rim(i,d,h):
        return edge(i,1,d*profile(i),h)
    for i in range(698,899):
        if not (profile(i) or profile(i+1)): continue
        for a,b,h,k,c in [(-1.65,-1.65,0,.24,'stone'),(-1.65,-1.45,.24,.24,'white'),
                          (-1.45,1.45,.21,.21,'spring'),(1.45,1.65,.24,.24,'white'),
                          (1.65,1.65,.24,0,'stone')]:
            face(c,[rim(i,a,h),rim(i,b,k),rim(i+1,b,k),rim(i+1,a,h)])
        if profile(i)==1 and profile(i-1)==1 and profile(i+1)==1 and i%17 in range(3,14):
            frame(P[i],-F[i])
            for side in (-1,1):
                x=side*.82
                for z in (-.28,.28):
                    beam('fern',pt(x,.18,z),pt(x,.54,z),.51,.49)
                    beam('spring',pt(x,.54,z),pt(x,.72,z),.49,.02)
                    for dx in (-.22,.1,.29):
                        p=pt(x+dx,.65,z+rng.uniform(-.18,.18))
                        beam(['rose','white','lemon','lilac'][i//17%4],p,p+up*.15,.15,.025,5)
        if i%45==0: save('Greenway '+str(i))
    for i in [708,889]:
        frame(P[i],-F[i])
        box('slate',0,.86,0,.13,1.38,.13)
        box('blue',0,1.65,0,1.5,.95,.15)
        for side in (-1,1):
            a=pt(side*.57,1.42,.09)
            beam('white',pt(side*.12,1.89,.09),a,.063)
            beam('white',pt(side*.21,1.42,.09),a,.063)
            beam('white',pt(side*.57,1.78,.09),a,.063)
    save('Greenway splitter')
