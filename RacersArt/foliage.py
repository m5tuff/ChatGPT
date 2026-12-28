"""Cutout atlas for Sunberry. Tile origin at the base of each bough."""
from math import cos,sin,pi
from PIL import Image,ImageDraw
from random import Random

def paint(filename):
    brush=Random(125).uniform
    atlas=Image.new("RGBA",(2048,2048))
    for k,color in enumerate([(135,187,43),(246,120,56),(255,145,187),(48,132,81),
                              (121,176,29),(145,115,255),(255,196,47),(255,116,137),
                              (83,155,33),(185,201,52),(74,140,51),(56,122,93)]):
        page=Image.new('RGBA',(512,512))
        draw=ImageDraw.Draw(page)
        def point(p):
            return 256+5*p.real,497-4.9*p.imag
        def tone(rgb,l):
            return tuple(min(255,int(n*l)) for n in rgb)
        def leaf(p,v,w,rgb,l):
            q=v*1j*w/abs(v)
            for s in (-1,1):
                draw.polygon([point(t) for t in (p,p+v*.27+q*.85*s,p+v*.63+q*s,p+v,p+v*.45-q*.05*s)],tone(rgb,l*(1+.115*s)))
        def stem(p,end,w):
            draw.line([point(p),point(end)],(100,67,35),w)
        stem(0,84j,8)
        if k==4:
            # Preserve the shared layout stream for later canopy textures.
            for _ in range(26*2*2): brush(0,1)
            page=Image.new('RGBA',(512,512))
            draw=ImageDraw.Draw(page)
            jitter=Random(81).uniform
            for i in range(31):
                y=6+i*2.81
                t=y/100
                for sign in (-1,1):
                    p=1j*(y+jitter(-.65,.65))
                    span=(1-t**3)*min(1,.27+5*t)*jitter(.79,1.09)
                    v=complex(sign*42*span,(8+7*t)*min(1,(98-y)/15))
                    shade=jitter(.79,1.07)*(.79+.49*t)
                    leaf(p,v,2.36-.9*t,(114,183,42),shade)
                    draw.line([point(p),point(p+.86*v)],tone((175,210,63),shade),2)
            for i in range(98):
                draw.line([point(i*1j),point((i+1)*1j)],tone((186,199,61),.65+.005*i),13-i//9)
        elif k in (3,10,11):
            for i in range(21):
                y=5+4.28*i
                for s in (-1,1):
                    t=brush(.83,1.08)*(1-(y/100)**3)
                    v=(39*s+brush(4,17)*1j)*t
                    stem(y*1j,y*1j+v,3)
                    for j in range(17):
                        p=y*1j+v*j/18
                        needle=(v*.21+(-1)**j*brush(3,8)*1j)*(1-j*.025)
                        leaf(p,needle,brush(.75,1.6),color,brush(.71,.97)+y*.002+j*.009)
            leaf(76j,22j,4,color,1.35)
        else:
            for i in range(11):
                y=10+i*6.4
                s=(-1)**i
                v=complex(brush(23,35)*s,brush(8,15))*(1-(y/93)**5)
                stem(y*1j,y*1j+v,5)
                for j in range(12):
                    p=y*1j+v*j/12
                    leaf(p,complex(brush(3,10)*s,(-1)**j*brush(5,12)),brush(2.4,4.7),
                         color if k not in (5,6,7) else (79,150,37),brush(.65,.97)+y*.003+j*.011)
            if k in (5,6,7):
                for i in range(35):
                    x=brush(-33,33)
                    p=complex(x,brush(34,90-x*x*.013))
                    size=brush(.55,1.1)
                    for j in range(5):
                        a=2*pi*j/5+i
                        leaf(p,complex(cos(a),sin(a))*size*7,size*3,color,brush(.83,1.29))
                    x,y=point(p)
                    draw.ellipse((x-6,y-6,x+6,y+6),'#fff38a')
        atlas.paste(page,(k%4*512,k//4*512))
    # Trunk motifs. Keep alpha fully opaque along the seam.
    for k,color in enumerate([(114,72,48),(217,208,175),(160,107,68),(85,56,41)]):
        page=Image.new("RGBA",(512,512),color)
        draw=ImageDraw.Draw(page)
        for j in range(960):
            x,y=brush(-5,512),brush(-20,540)
            w,h=brush(1,11),brush(10,110)
            if k in (1,2): w,h=h*.6,w*.6
            val=brush(.62,1.35)
            draw.polygon([(x,y),(x+w,y-h*.33),(x+w*.74,y-h),(x-w*.25,y-h*.54)],tone(color,val))
        if k==2:
            for j in range(19):
                y=27*j
                for d,l in [(0,.46),(4,1.39)]:
                    draw.line([(x,y+d+4*sin(x*pi/128+j)) for x in range(513)],tone(color,l),4)
        if k==1:
            for j in range(38):
                x,y=brush(0,512),brush(0,512)
                draw.polygon([(x,y),(x+18,y-6),(x+brush(35,91),y-3),(x+23,y+4)],'#40382d')
        atlas.paste(page,(k*512,1536))
    atlas.save(filename)
