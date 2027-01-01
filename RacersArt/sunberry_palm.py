"""Shared palm geometry. Run directly to bake a single tree for Beach Track."""
from math import cos, sin, tau, hypot
from pathlib import Path
from random import Random

def bark(cells,distant,x,y,z,sections,tile,n=7):
    """Continuous taper with ridged roots, bent spines and cylindrical UVs."""
    v,f,u,normals=cells.setdefault((int(x//48),int(z//48)),([],[],[],[]))
    if distant:
        if n<5: return
        n=5 if n>=7 else 3
        sections=[sections[0],sections[-1]]
    else:
        n=max(n,12) if n>=7 else 7
    for j,(dx,h,dz,r) in enumerate(sections):
        for k in range(n+1):
            a=k*tau/n
            rr=r*(1+sin(5*a+j*.24)*(.25 if not j else .088))
            i=len(v)
            v.append((x+dx+rr*cos(a),-z-dz-rr*sin(a),y+h))
            normals.append((cos(a),-sin(a),.08))
            u.append(((tile%4+.03+.94*k/n)/4,(.025+.95*j/(len(sections)-1))/4))
            if k*j:
                f.append((i-n-1,i-n-2,i-1,i))

def palm(cells,distant,x,y,z,s,r):
    a=r.uniform(0,tau)
    dx,dz=cos(a)*s,sin(a)*s
    bend=r.uniform(.65,1.77)
    height=r.uniform(5.5,6.8)
    spine=[]
    # Bow towards the water, taper through the shaft, flare under the crown.
    for j in range(13):
        t=j/12
        lean=bend*(t*t+.14*sin(t*tau))
        rad=.33-.16*t+.12*t**10+.095*(1-t)**14+.016*(j%2)
        spine.append((dx*lean,(-1+(height+1)*t)*s,dz*lean,rad*s))
    if distant:
        v,f,u,normals=cells.setdefault((int(x//48),int(z//48)),([],[],[],[]))
        # Keep the trunk bent when the camera crosses a visibility boundary.
        for j in range(0,13,4):
            px,h,pz,rad=spine[j]
            for k in range(7):
                i=len(v)
                t=k*tau/6
                v.append((x+px+rad*cos(t),-z-pz-rad*sin(t),y+h))
                normals.append((cos(t),-sin(t),.1))
                u.append(((2.03+.94*k/6)/4,(.025+.95*j/12)/4))
                if j*k: f.append((i-7,i-8,i-1,i))
    else:
        bark(cells,distant,x,y,z,spine,14,9)
    x+=dx*bend
    z+=dz*bend
    y+=height*s
    if not distant:
        for j in range(5):
            angle=a+j*tau/5
            size=s*(.21+.035*sin(3*j))
            bark(cells,distant,x+.29*s*cos(angle),y-(.39+.13*cos(3*j))*s,z+.29*s*sin(angle),
                 [(0,h*size,0,w*size) for h,w in [(-1.25,0),(-.76,.86),(.35,1),(1.2,0)]],12,5)
    v,f,u,normals=cells.setdefault((int(x//48),int(z//48)),([],[],[],[]))
    # Golden-angle spiral, mature outer fronds weeping below new upright growth.
    # Near ribbons have folded blades with varying roll and a twisting central rib.
    for j in range(18):
        t=j/17
        angle=a+j*2.4+r.uniform(-.11,.11)
        reach=r.uniform(3.9,4.8)*s*(1-.39*t**6)
        pitch=.17+1.39*t+r.uniform(-.12,.12)
        bend=r.uniform(1.62,2.1)-.97*t**5
        twist=r.uniform(-.51,.51)
        width=s*r.uniform(.88,1.14)*(1-.29*t**4)
        if distant and j in (2,6,9,13,16): continue
        rows,cols=(3,1) if distant else (7,2)
        for row in range(rows+1):
            t=row/rows
            d=reach*(sin(pitch)-sin(pitch-bend*t))/bend
            h=reach*(cos(pitch-bend*t)-cos(pitch))/bend
            for col in range(cols+1):
                w=(2*col/cols-1)*width
                roll=twist*(t-.2)
                drop=(.48*abs(w) if not distant else .18*width)*sin(t*3.14)
                side=w*cos(roll)+.45*twist*d*t
                px=d*cos(angle)-side*sin(angle)
                pz=-d*sin(angle)-side*cos(angle)
                i=len(v)
                v.append((x+px,-z+pz,y+h-drop+w*sin(roll)))
                normals.append((px-.9*w*sin(angle),pz-.9*w*cos(angle),2.6*s+h*.65))
                u.append(((.005+.99*col/cols)/4,(2.005+.99*t)/4))
                if row*col: f.append((i-cols-2,i-cols-1,i,i-1))

def bake(path):
    # The origin sits inside one cell so coconuts and fronds share the mesh.
    groups = {}
    palm(groups, False, 10, 0, 10, 1, Random(437))
    (verts, faces, uvs, normals), = groups.values()
    phases = Random(87)
    with path.open("w") as out:
        for i, (x, y, z) in enumerate(verts):
            # One wind phase per folded ribbon (8 rows, 3 vertices each).
            if i == 0 or (len(verts)-i) % 24 == 0:
                color = f"{phases.random():.4f} {phases.random():.4f} 1"
            print(f"v {x-10:.6f} {z:.6f} {-y-10:.6f} {color}", file=out)
        for u, v in uvs:
            print(f"vt {u:.6f} {v:.6f}", file=out)
        for x, y, z in normals:
            r = hypot(x,y,z)
            print(f"vn {x/r:.6f} {z/r:.6f} {-y/r:.6f}", file=out)
        for face in faces:
            print("f", *(f"{i+1}/{i+1}/{i+1}" for i in face), file=out)


if __name__ == "__main__":
    bake(Path(__file__).resolve().parents[1]/"GodotRacers/tracks/sunberry_palm.obj")
