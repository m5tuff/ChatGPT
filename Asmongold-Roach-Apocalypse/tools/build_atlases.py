#!/usr/bin/env python3
"""Deterministic, transparent, hand-shaped pixel sprites. Run: python3 tools/build_atlases.py"""
from PIL import Image, ImageDraw
from pathlib import Path
import math, random

OUT = Path(__file__).resolve().parents[1] / "assets"
OUT.mkdir(exist_ok=True)
CELL = 128
S = 2  # Each painted pixel is a crisp 2x2 block.
VIOLET=(43,34,65); STONE=(80,67,103); EDGE=(123,105,143)
TEAL=(67,188,183); LIGHT=(154,235,214); GOLD=(255,173,79)
RUST=(129,57,58); SHADOW=(22,19,39); MOSS=(76,112,85)

def paint(sheet, col, row, kind, frame=0):
    random.seed(9173 + col*73 + row*337 + frame*11)
    im=Image.new("RGBA",(64,64),(0,0,0,0))
    d=ImageDraw.Draw(im,"RGBA")
    def poly(pts, fill): d.polygon(pts,fill=fill)
    def ellipse(bb, fill): d.ellipse(bb,fill=fill)
    def rect(bb, fill): d.rectangle(bb,fill=fill)
    def line(pts, fill, width=1): d.line(pts,fill=fill,width=width)
    def spark(x,y,c): rect((x,y,x+1,y+1),c)
    if kind=="player":
        bob = (0,1,0,-1)[frame%4]
        # Distinct feet, hood and backpack silhouette, animated arms and gun.
        ellipse((18,54,46,59),(8,8,19,95))
        rect((24,45+bob,29,55+bob),(26,26,43))
        rect((35,45+bob,40,55+bob),(26,26,43))
        rect((23,53+bob,30,56+bob),(87,55,72))
        rect((34,53+bob,41,56+bob),(87,55,72))
        poly([(18,28+bob),(44,27+bob),(48,48+bob),(18,48+bob)],(20,37,52))
        poly([(22,29+bob),(42,28+bob),(43,46+bob),(21,46+bob)],(33,71,79))
        rect((24,33+bob,40,35+bob),(51,109,115))
        line([(21,31+bob),(22,45+bob)],(86,146,151),2)
        ellipse((23,11+bob,42,33+bob),(38,24,34))
        ellipse((24,14+bob,41,30+bob),(193,128,100))
        poly([(23,13+bob),(26,7+bob),(38,7+bob),(43,15+bob),(38,14+bob),(33,11+bob),(27,17+bob)],(61,35,43))
        rect((26,22+bob,39,29+bob),(83,42,40))
        rect((28,20+bob,38,22+bob),(216,147,111))
        rect((37,18+bob,39,19+bob),(245,224,184))
        ellipse((20,14+bob,25,25+bob),(44,42,69))
        rect((20,16+bob,23,23+bob),(93,88,123))
        line([(19,19+bob),(23,11+bob),(38,10+bob),(43,17+bob)],(81,75,105),2)
        swing=(-2,1,3,0)[frame%4]
        line([(43,33+bob),(50,40+bob+swing)],(28,66,74),5)
        line([(22,33+bob),(17,42+bob-swing)],(30,68,76),5)
        rect((46,39+bob+swing,60,42+bob+swing),(27,29,43))
        rect((48,38+bob+swing,58,39+bob+swing),(114,115,131))
        rect((55,41+bob+swing,61,42+bob+swing),(216,143,72))
        for x,y in [(25,32),(36,32),(30,39),(40,42),(26,16)]:
            spark(x,y+bob,(123,187,178,180))
    elif kind in ("roach","armored","king","larva"):
        boss=kind=="king"; larva=kind=="larva"
        bob=(0,1,0,-1)[frame%4]
        if boss:
            ellipse((4,48,60,58),(8,8,18,85))
            for side in (-1,1):
                for i in range(3):
                    x=32+side*(14+i*7)
                    line([(x,35+bob),(x+side*7,45+bob),(x+side*8,53+bob)],(83,40,70),4)
                    line([(x+side*8,47+bob),(x+side*8,53+bob)],(192,111,105),2)
            ellipse((10,15+bob,54,47+bob),(35,22,47))
            ellipse((13,13+bob,51,43+bob),(103,53,88))
            poly([(18,21+bob),(32,13+bob),(46,21+bob),(42,37+bob),(22,37+bob)],(139,77,107))
            line([(17,27+bob),(46,27+bob)],(193,113,139),2)
            ellipse((15,30+bob,49,49+bob),(68,36,65))
            ellipse((18,34+bob,27,42+bob),(246,75,67))
            ellipse((37,34+bob,46,42+bob),(246,75,67))
            spark(21,35+bob,(255,205,127)); spark(40,35+bob,(255,205,127))
            poly([(22,15+bob),(18,4+bob),(27,9+bob),(32,2+bob),(37,9+bob),(46,4+bob),(42,15+bob)],(239,162,63))
            rect((23,12+bob,41,15+bob),(255,207,96))
            for x in (23,32,41): spark(x,8+bob,(142,233,218))
        else:
            body=(145,79,69) if kind=="roach" else (104,83,121) if kind=="armored" else (202,162,137)
            ellipse((11,46+bob,53,54+bob),(10,8,18,75))
            for side in (-1,1):
                for i in range(3):
                    x=32+side*(9+i*6)
                    line([(x,35+bob),(x+side*5,43+bob),(x+side*8,50+bob)],(66,36,50),2)
                    spark(x+side*8,50+bob,(191,107,82))
            ellipse((12,23+bob,52,43+bob),(43,27,41))
            ellipse((15,20+bob,50,40+bob),body)
            for x in (23,31,39):
                line([(x,21+bob),(x+2,37+bob)],(64,39,53),2)
            ellipse((9,31+bob,24,44+bob),(109,54,58))
            ellipse((40,31+bob,55,44+bob),(109,54,58))
            for x in (15,47):
                ellipse((x-2,34+bob,x+2,38+bob),(246,126,69))
            line([(15,31+bob),(7,22+bob)],(113,64,69),2)
            line([(49,31+bob),(57,22+bob)],(113,64,69),2)
            for x,y in [(22,24),(28,29),(37,23),(42,33)]:
                spark(x,y+bob,(245,172,121,160))
            if kind=="armored":
                for x in (21,31,41):
                    poly([(x-5,24+bob),(x,19+bob),(x+5,24+bob),(x+3,34+bob),(x-3,34+bob)],(112,100,150))
                    line([(x-3,24+bob),(x+1,22+bob)],(180,161,194),2)
            if larva:
                rect((10,22+bob,53,37+bob),(0,0,0,0))
                ellipse((16,28+bob,48,42+bob),(205,172,139))
                for x in (23,29,35,41): line([(x,30+bob),(x,39+bob)],(125,94,83),2)
    elif kind=="floor":
        rect((0,0,63,63),(43,37,60))
        for y in range(0,64,16):
            for x in range((-8 if y%32 else 0),64,24):
                base=random.choice([(65,55,82),(74,61,91),(59,52,78)])
                rect((x+1,y+1,x+22,y+14),base)
                line([(x+2,y+2),(x+18,y+2)],(111,95,124),1)
                line([(x+21,y+4),(x+21,y+12)],(29,25,48),1)
        for i in range(20):
            x=random.randrange(64); y=random.randrange(64)
            spark(x,y,random.choice([(112,99,136),(31,28,52),(83,105,100)]))
        if col%3==1:
            for x,y in [(12,19),(31,40),(49,13)]:
                line([(x,y),(x+3,y+3),(x+7,y+1)],(62,115,104),2)
    elif kind=="carpet":
        rect((0,0,63,63),(65,30,55))
        rect((5,0,58,63),(103,38,64))
        rect((8,0,55,63),(121,42,68))
        for x in (8,55):
            line([(x,0),(x,63)],(209,137,68),2)
        for y in range(4,64,12):
            for x in (11,52): spark(x,y,(240,172,87))
        for i in range(36):
            x=random.randrange(13,50); y=random.randrange(64)
            spark(x,y,(155,58,82,160))
    elif kind=="water":
        rect((0,0,63,63),(20,69,82))
        for y in range(64):
            c=(23+int(y*.35),92+int(y*.9),105+int(y*.8))
            line([(0,y),(63,y)],c)
        for i in range(48):
            x=random.randrange(61); y=random.randrange(64)
            line([(x,y),(x+random.randrange(2,7),y)],random.choice([(99,203,187),(133,220,199),(45,141,147)]))
    elif kind in ("pillar","throne","brazier","banner","rubble","crystal","wall","door"):
        if kind=="pillar":
            rect((19,10,46,60),(56,48,79)); rect((24,14,39,56),(97,81,114))
            rect((14,7,50,16),(115,98,136)); rect((14,52,50,60),(96,78,119))
            for y in range(19,53,7): line([(25,y),(39,y)],(126,108,143))
        if kind=="throne":
            poly([(8,59),(8,15),(16,7),(48,7),(56,15),(56,59)],(50,38,68))
            poly([(14,52),(14,18),(22,12),(42,12),(50,18),(50,52)],(137,46,74))
            rect((18,37,46,55),(93,29,58)); rect((12,48,52,60),(101,75,105))
            line([(13,17),(22,9),(42,9),(51,17)],(243,165,73),3)
            for x in (16,32,48): spark(x,18,(255,207,114))
        if kind=="brazier":
            rect((24,39,40,57),(77,64,86))
            poly([(13,28),(51,28),(44,44),(20,44)],(108,85,110))
            poly([(22,32),(19,19),(27,23),(30,6),(35,19),(42,11),(45,30),(38,35),(26,35)],(244,99,48))
            poly([(27,30),(27,19),(33,11),(36,26),(40,21),(38,32)],(255,195,82))
            spark(32,14,(255,244,175))
        if kind=="banner":
            poly([(12,5),(52,5),(52,54),(32,45),(12,54)],(103,36,63))
            line([(13,7),(51,7)],(214,149,71),3)
            for x in (18,46): line([(x,12),(x,43)],(168,104,75),1)
            ellipse((26,20,38,33),(216,143,70)); rect((30,15,34,39),(240,169,74))
        if kind=="rubble":
            for i in range(12):
                x=random.randrange(7,51); y=random.randrange(32,54); w=random.randrange(5,15)
                poly([(x,y),(x+w,y-3),(x+w+2,y+5),(x+3,y+8)],random.choice([STONE,EDGE,(58,50,77)]))
        if kind=="crystal":
            for x,h in [(19,25),(29,43),(42,32)]:
                poly([(x-8,56),(x-6,56-h),(x,51-h),(x+7,56-h),(x+9,56)],(24,113,120))
                poly([(x-5,54),(x,51-h),(x+2,54)],(94,224,198))
        if kind=="wall":
            rect((4,3,59,61),(42,35,64))
            for y in (8,23,38,53):
                line([(6,y),(58,y)],(111,91,125),2)
                for x in (13,32,49):
                    line([(x+(y%3)*3,y),(x+(y%3)*3,y+12)],(26,23,46),2)
            line([(8,8),(8,58)],(112,95,129),2)
        if kind=="door":
            poly([(8,62),(8,20),(15,10),(25,5),(39,5),(49,10),(56,20),(56,62)],(99,80,116))
            poly([(15,62),(15,22),(22,14),(32,11),(42,14),(49,22),(49,62)],(14,17,32))
            line([(16,24),(22,15),(32,12),(42,15),(48,24)],(159,132,161),2)
    # restrained specular pixels add material richness without blurring
    tile=im.resize((CELL,CELL),Image.Resampling.NEAREST)
    sheet.alpha_composite(tile,(col*CELL,row*CELL))

player=Image.new("RGBA",(4*CELL,2*CELL))
for row in range(2):
    for col in range(4): paint(player,col,row,"player",col+row)
player.save(OUT/"player_atlas.png",optimize=True)

enemy=Image.new("RGBA",(4*CELL,4*CELL))
for row,kind in enumerate(("roach","armored","king","larva")):
    for col in range(4): paint(enemy,col,row,kind,col)
enemy.save(OUT/"enemy_atlas.png",optimize=True)

env=Image.new("RGBA",(8*CELL,8*CELL))
layout=[
    ["floor","floor","floor","carpet","carpet","throne","pillar","banner"],
    ["rubble","floor","water","floor","floor","pillar","wall","door"],
    ["floor","floor","floor","carpet","water","rubble","crystal","wall"],
    ["floor","floor","floor","carpet","floor","rubble","crystal","door"],
    ["floor","floor","floor","carpet","floor","pillar","brazier","banner"],
    ["floor","floor","water","carpet","floor","wall","rubble","crystal"],
    ["floor","floor","floor","carpet","floor","door","pillar","banner"],
    ["floor","floor","floor","carpet","water","rubble","brazier","throne"],
]
for row,items in enumerate(layout):
    for col,kind in enumerate(items): paint(env,col,row,kind,col)
env.save(OUT/"environment_atlas.png",optimize=True)
print("Generated player_atlas.png, enemy_atlas.png, environment_atlas.png")
