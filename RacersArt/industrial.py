"""Dockside factories and the freight gate. Uses coast.py's atlas and mesh helpers."""


def industrial():
    # The grade down to the worksite road starts at the race barrier.
    def ramp(x,t):
        i=1242+x
        a=edge(i,1,9.34,.04)
        b=np.array([-328.-x,.415,7.4])
        return a*(1-t)+b*t

    for start in range(1060,1350,50):
        for i in range(start,min(1350,start+50)):
            for s in (-1,1):
                if s==1 and 1236<=i<1248:
                    x=i-1242
                    face('slate',[ramp(x,0),ramp(x,1),ramp(x+1,1),ramp(x+1,0)])
                    continue
                def verge(j,d):
                    # Stitch both verges to the sloping exit, fading into the yard.
                    p=edge(j,s,d,.04)
                    if s==1 and abs(j-1242)<14:
                        f=(14-abs(j-1242))/8
                        p=(1-f)*p+f*ramp(j-1242,(d-9.34)/25.66)
                    return p
                for a,b,c in [(9.34,14,'stone'),(14,32,'granite'),(32,35,'granite')]:
                    face(c,[verge(i,a),verge(i,b),verge(i+1,b),verge(i+1,a)],s<0)
                p,q=verge(i,35),verge(i+1,35)
                face('basalt',[p,p-up*12,q-up*12,q],s<0)
                if i%23==1:
                    frame(edge(i,s,11.4,0),-s*R[i])
                    box('ink',0,3.8,0,.2,7.8,.2)
                    box('lemon',0,1.1,0,.32,2.4,.32)
                    box('ink',0,1.7,0,.35,.33,.35)
                    beam('slate',pt(0,7.5,0),pt(0,8.35,2.3),.14)
                    box('slate',0,8.35,2.4,.74,.34,1.6)
                    box('cream',0,8.15,2.4,.58,.14,1.37)
        save('Dockside apron '+str(start))

    for x in (-5,0,5):
        for i in (range(0,24,4) if x==0 else [0]):
            beam('lemon' if x==0 else 'white',ramp(x,i/26),ramp(x,(i+2)/26 if x==0 else 1),.115)
    frame(ramp(0,.39),np.array([0.,0.,1.]))
    # Port entrance, suspended anchor emblem and striped bollards.
    for s in (-1,1):
        box('slate',s*5.7,3.7,0,.66,8.2,.75)
        for k in range(5):
            box('lemon' if k%2 else 'ink',s*5.7,.32+k*.53,0,.9,.51,1.15)
        for j in range(4):
            panel('cream',s*(2.5+j*.84),7.49,.81,.41,1.21)
    box('ocean',0,7.54,0,12.4,2.48,1.51)
    box('lemon',0,8.92,0,12.78,.31,1.7)
    box('ink',0,7.6,0,3.45,3.38,1.73)
    panel('white',0,7.83,.9,.22,1.94)
    panel('white',0,8.27,.9,1.53,.21)
    for s in (-1,1):
        beam('white',pt(0,6.81,.94),pt(s,7.25,.94),.13)
        beam('white',pt(s,7.25,.94),pt(s*1.08,7.59,.94),.13)
    save('Freight gate')

    def mill(w,h,wall,trim):
        # Three north-light roof monitors, recessed shutters and loading canopy.
        for j in range(3):
            a=w*(j/3-.5)
            b=a+w/3
            face(wall,[pt(a,h,0),pt(b,h,0),pt(b,h+3,0)])
            face(wall,[pt(a,h,-14),pt(b,h,-14),pt(b,h+3,-14)],True)
            face('slate',[pt(a,h,0),pt(b,h+3,0),pt(b,h+3,-14),pt(a,h,-14)])
            face(0,[pt(b,h,0),pt(b,h,-14),pt(b,h+3,-14),pt(b,h+3,0)])
            beam(trim,pt(a,h,.1),pt(b,h+3,.1),.22,n=4)
            x=(a+b)*.5
            box('cream',a,.5*h,.17,.48,h+.6,.53)
            panel('ink',x,2.58,.08,4.87,5.2)
            for k in range(7):
                panel('shale',x,.5+.68*k,.1,4.57,.61)
            for dx in [-2.4,2.4]:
                box('lemon',x+dx,.65,.87,.28,1.5,.28)
        box('slate',0,5.27,1.1,w,.36,2.66)
        box(trim,0,5.5,2.37,w,.45,.26)
        panel(1,0,(h+5.9)/2,.06,w-.9,h-6.46)

    def works(w,h,wall,trim):
        for f in range(0,h,8):
            panel(2,0,f+3.99,.1,w-.5,7.62)
            box('slate',0,f,.35,w+.57,.4,.92)
        for k in (-2,-1,0,1,2):
            box(trim,k*w*.235,h*.5,.53,.42,h,1.13)
        box('ink',0,h,-7,w+.7,.69,14.7)
        box(wall,0,h+1.6,-7,w*.6,3,7)
        for k in (-1,1):
            box(trim,k*w*.17,h+3.38,-7,w*.2,.87,4)
        box(trim,0,4.33,1.32,w+.54,.47,3.37)

    # Break the skyline between the tower blocks to reveal the cranes.
    for s,sites in [
        (1,[(1073,21,16,'white','ocean'),(1101,23,11,'cedar','honey'),
            (1154,16,10,'granite','lemon'),(1183,25,11,'wood','cream'),
            (1212,18,8,'slate','reef'),(1265,20,10,'cream','ocean'),
            (1311,20,11,'cedar','lemon')]),
        (-1,[(1075,23,24,'granite','reef'),(1104,23,11,'wood','lemon'),
             (1164,25,10,'granite','honey'),(1195,25,24,'cedar','honey'),
             (1225,26,12,'wood','cream'),(1256,23,10,'granite','coral'),
             (1294,22,10,'cedar','lemon'),(1333,17,16,'white','ocean')])]:
        for i,w,h,wall,trim in sites:
            frame(edge(i,s,17,0),-R[i]*s)
            box(wall,0,h/2-2,-7,w,h+4,14)
            boxes.append([pt(0,h/2-2,-7).round(3).tolist(),Z.round(5).tolist(),[w-.6,h+3,13]])
            for side in (-1,1):
                face(1,[pt(side*(w*.5+.03),y,z) for y,z in [(3,-1),(3,-13),(h-.65,-13),(h-.65,-1)]],side<0)
            (works if h%8==0 else mill)(w,h,wall,trim)
            save('Quayside '+str(i))

    for i,s in [(1129,1),(1134,-1),(1288,1)]:
        frame(edge(i,s,21,0),-R[i]*s)
        for x,h in [(-4,16),(4,21)]:
            for a,b,r,t,c in [(-2,1,3.84,3.84,'slate'),(1,h-4,3.36,3.36,'cream'),
                              (h-4,h-1,3.36,3.36,'coral'),(h-1,h,3.36,3.36,'cream'),
                              (h,h+1.8,3.36,.1,'shale')]:
                beam(c,pt(x,a,0),pt(x,b,0),r,t,16)
            beam('ink',pt(x,h+1.8,0),pt(x,h+3,0),.32)
            for k in (3,8,12):
                beam('basalt',pt(x,k,0),pt(x,k+.24,0),3.48,n=16)
            beam('honey',pt(x,0,3.57),pt(x,h,3.57),.22)
        box('slate',0,12.32,3.65,13,.44,1.66)
        box('lemon',0,13.69,4.42,13,.13,.13)
        for k in range(-6,7,2):
            box('lemon',k,13,4.42,.12,1.34,.13)
        save('Silos '+str(i))
    frame(P[1131],-F[1131])
    for s in (-1,1):
        box('slate',s*14,5,0,.62,11,2.8)
        box('honey',0,10+s,0,31,.32,3.1)
        beam('coral',pt(-16,10,s*.54),pt(16,10,s*.54),.49,n=10)
        for j in range(15):
            h=9 if j%2 else 11
            beam('lemon',pt(-15+j*2,h,s*1.47),pt(-13+j*2,20-h,s*1.47),.19,n=4)
    save('Pipe bridge')
