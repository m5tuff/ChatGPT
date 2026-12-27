"""Run with bpy 5.3 and numpy. Blender axes: +Y forward, Z up.
Build each moving assembly as one mesh with a shared UV atlas.
"""
from pathlib import Path
from math import pi, sin, cos, copysign
import bpy
import numpy as np
from mathutils import Vector, Euler

OUT = Path(__file__).resolve().parents[1] / "GodotRacers" / "karts"
OUT.mkdir(exist_ok=True)
TAU = 2*pi
BLACK, WHITE, STEEL, CHROME, RUBBER, GOLD, RED, LENS, SKIN, PAINT, SCARF, BROWN, ORANGE, DARK, PINK, STRIPE = range(16)
colors = ["11162b", "fffaf1", "516583", "c6d9e8", "242333", "ffb310", "ec1938", "196daf",
          "439ee8", "1185ff", "fc2440", "783935", "ff781b", "272d48", "ff8877", "fcfdff"]
teams = [("429ad7", "087afa", "fa1d31"), ("289feb", "ffbc00", "ff7517"),
         ("fc751d", "ed1839", "e71435"), ("92d834", "35bf40", "f7bb1f")]


def atlas(driver):
    colors[8:11] = teams[driver]
    mat = bpy.data.materials.new("Enamel")
    mat.use_nodes = True
    tree = mat.node_tree
    shader = tree.nodes.get("Principled BSDF")
    y,x = np.mgrid[:512,:512]
    slot = (y//128)*4 + x//128
    u,v = (x%128)/128, (y%128)/128
    grain = np.random.default_rng(99).normal(size=x.shape)
    fabric = (slot == SKIN) | (slot == SCARF) | (slot == BROWN)
    pattern = grain * np.where(fabric, .035, .009)
    pattern += fabric * .04 * np.sin(64*pi*u) * np.sin(64*pi*v)
    pattern += (slot == RUBBER)*np.where(((u*20+abs(v-.5))%1)<.20,-.26,0)
    pattern += (slot == LENS)*np.where((u+v*.11)%0.4 < .065,.45,0)
    pattern += (slot == STRIPE)*np.where((np.floor(u*12)+np.floor(v*4))%2,-.85,0)
    rgb = np.array([list(bytes.fromhex(c)) for c in colors])[slot] / 255
    rgb *= (0.87 + .13*np.sin(v*pi) + pattern)[...,None]
    rough = np.array([.34,.38,.32,.19,.85,.27,.25,.13,.59,.22,.71,.54,.42,.55,.49,.33])[slot]
    metal = np.array([0,0,.68,.85,0,.35,.15,.22,0,.36,0,0,0,.15,0,0])[slot]
    packed = np.stack((np.ones_like(v),rough + pattern*.26,metal),axis=-1)
    for name,pixels in (("Color",rgb),("Surface",packed)):
        image = bpy.data.images.new(name,512,512,alpha=False)
        if name == "Surface":
            image.colorspace_settings.name = 'Non-Color'
        image.pixels.foreach_set(np.dstack((pixels,np.ones_like(v))).clip(0,1).astype('f').ravel())
        image.pack()
        node = tree.nodes.new("ShaderNodeTexImage")
        node.image = image
        if name == "Color":
            tree.links.new(node.outputs[0],shader.inputs["Base Color"])
        else:
            split = tree.nodes.new("ShaderNodeSeparateColor")
            tree.links.new(node.outputs[0],split.inputs[0])
            tree.links.new(split.outputs[1],shader.inputs["Roughness"])
            tree.links.new(split.outputs[2],shader.inputs["Metallic"])
    return mat


def finish(name, pivot=(0,0,0)):
    mesh = bpy.data.meshes.new(name)
    mesh.from_pydata([p-Vector(pivot) for p in vertices],[],faces)
    mesh.materials.append(material)
    layer = mesh.uv_layers.new()
    for poly, coords in zip(mesh.polygons,uv):
        poly.use_smooth = True
        for i,p in zip(poly.loop_indices,coords):
            layer.data[i].uv = p
    obj = bpy.data.objects.new(name,mesh)
    obj.location = pivot
    bpy.context.collection.objects.link(obj)
    vertices.clear()
    faces.clear()
    uv.clear()
    return obj


def power(x, e):
    return copysign(abs(x)**e,x)


def loft(c, rings, color, angle=(0,0,0), n=16, e=1):
    rotation = Euler(angle).to_matrix() if isinstance(angle,tuple) else angle
    base = len(vertices)
    for j,(z,w,h) in enumerate(rings):
        for i in range(n):
            t = i*TAU/n
            p = Vector((w*power(cos(t),e),h*power(sin(t),e),z))
            vertices.append(Vector(c)+rotation@p)
            if j:
                a = base + (j-1)*n+i
                b = base + (j-1)*n+(i+1)%n
                faces.append((a,b,b+n,a+n))
                uv.append([((color%4+.04+.92*x/n)/4, (color//4+.04+.92*y/(len(rings)-1))/4)
                           for x,y in ((i,j-1),(i+1,j-1),(i+1,j),(i,j))])


def blob(c, size, color, e=1, angle=(0,0,0), n=16):
    x,y,z = size
    ts = [pi*(i/10-.5) for i in range(11)]
    loft(c,[(z*power(sin(t),e),x*power(cos(t),e),y*power(cos(t),e)) for t in ts],color,angle,n,e)


def rod(a,b,r,color,tip=None,n=16):
    direction = Vector(b)-Vector(a)
    h = direction.length
    q = r if tip is None else tip
    k = min(h*.18,r*.16)
    loft(a,[(0,0,0),(0,.88*r,.88*r),(k,r,r),(h-k,q,q),(h,.88*q,.88*q),(h,0,0)],
         color, direction.to_track_quat('Z','Y').to_matrix(),n)


def tube(points,r,color):
    for a,b in zip(points,points[1:]):
        rod(a,b,r,color,n=8)
    for p in points:
        blob(p,(r,r,r),color,n=8)


def emblem(x,y,z,r,driver,front):
    # Team badges on bonnet and spoiler
    d = 1 if front else -1
    rod((x,y,z),(x,y+.018*d,z),r,WHITE,n=24)
    def mark(a,b):
        return x+r*a, y+.024*d,z+r*b
    chains = [[(-.65,.26),(-.38,.26),(-.38,-.24),(.38,-.24),(.38,.26),(.65,.26)],
              [(-.72,.28),(-.16,.28),(.06,-.22),(.64,.36)],
              [(-.63,.43),(0,-.43),(.63,.43)], [(-.48,.06),(0,.53),(.48,.06),(0,-.45),(-.48,.06)]]
    tube([mark(*p) for p in chains[driver]],r*.106,PAINT)


def body(driver):
    blob((0,0,.25),(.54,1.10,.14),BLACK,.39)
    blob((0,0,.42),(.54,1.02,.18),PAINT,.51)
    blob((0,.77,.50),(.46,.48,.30),PAINT,.71,(-.30,0,0))
    blob((0,1.13,.245),(.79,.18,.125),PAINT,.48)
    blob((0,1.14,.176),(.79,.18,.05),CHROME,.51)
    blob((0,1.26,.25),(.35,.065,.06),BLACK,.49)
    rod((0,1.17,.493),(0,1.262,.493),.143,PAINT,n=24)
    emblem(0,1.26,.493,.137,driver,True)
    blob((0,-.53,.81),(.40,.104,.38),BLACK,.60,(.19,0,0))
    blob((0,-.98,.43),(.55,.15,.22),DARK,.49)
    blob((0,-1.05,.20),(.72,.15,.077),CHROME,.40)
    blob((0,-.89,.91),(.77,.15,.086),PAINT,.40)
    emblem(0,-1.045,.91,.095,driver,False)
    for s in (-1,1):
        blob((s*.57,0,.38),(.21,.41,.19),PAINT,.51)
        blob((s*.773,0,.40),(.014,.30,.067),STRIPE,.50)
        blob((s*.56,1.178,.36),(.142,.073,.065),WHITE,.60)
        blob((s*.38,.924,.54),(.047,.256,.035),WHITE,.52,(-.63,.38*s,0))
        rod((s*.30,-.75,.53),(s*.30,-.89,.90),.036,STEEL)
        blob((s*.74,-.88,.945),(.046,.22,.13),PAINT,.46)
        blob((s*.43,-1.04,.91),(.234,.015,.047),STRIPE,.45)
        rod((s*.29,-.99,.395),(s*.29,-1.20,.395),.142,CHROME,.164)
        rod((s*.29,-1.18,.395),(s*.29,-1.21,.395),.126,BLACK)
        rod((s*.29,-1.20,.395),(s*.29,-1.215,.395),.084,LENS)
        blob((s*.34,-1.114,.587),(.144,.038,.045),RED,.50)
        for i in range(3):
            blob((s*.54,-.58-i*.103,.54),(.045,.03,.095),STEEL,.40)
    rod((0,.54,.53),(0,.39,.87),.048,STEEL)
    # Steering wheel and pilot
    rod((0,.43,.84),(0,.37,.90),.235,BLACK)
    blob((0,-.11,.835),(.354,.31,.405),SKIN)
    blob((0,.098,.854),(.28,.136,.335),WHITE)
    for s in (-1,1):
        rod((s*.26,-.095,.985),(s*.267,.325,.88),.113,SKIN)
        blob((s*.258,.36,.9),(.126,.123,.123),WHITE,.81)
        blob((s*.22,.19,.638),(.134,.26,.117),DARK)
    blob((0,-.094,1.116),(.384,.378,.132),SCARF,.74)
    blob((.326,-.333,1.112),(.121,.112,.129),SCARF)
    blob((.548,-.535,1.068),(.135,.356,.049),SCARF,.59,(.18,.12,.89))
    blob((.825,-.765,1.094),(.114,.205,.048),SCARF,.54,(-.434,.12,.78))
    blob((.50,-.621,1.001),(.117,.324,.04),SCARF,.60,(.34,0,.49))
    if driver == 0:
        tube([(.454,-.471,1.144),(.488,-.502,1.136),(.461,-.539,1.138),
              (.546,-.612,1.118),(.578,-.578,1.119),(.61,-.605,1.112)],.012,WHITE)
    if driver == 3:
        blob((0,-.583,.877),(.384,.139,.312),GOLD)
        blob((0,-.622,.879),(.351,.14,.286),PAINT)
        for i in range(6):
            a = i*TAU/6
            rod((.121*cos(a),-.764,.886+.10*sin(a)),(.314*cos(a),-.681,.886+.236*sin(a)),.013,BROWN)
    finish("Chassis")


def wheels():
    rod((-.165,0,0),(.165,0,0),.312,RUBBER,n=32)
    for s in (-1,1):
        def rim(x,r,c):
            rod((s*(x-.024),0,0),(s*x,0,0),r,c,n=24)
        rim(.167,.241,WHITE)
        rim(.172,.192,BLACK)
        for i in range(5):
            a = i*TAU/5
            blob((s*.182,.117*cos(a),.117*sin(a)),(.02,.092,.03),WHITE,.60,(a,0,0),8)
        rim(.192,.091,CHROME)
        rim(.198,.068,PAINT)
        rim(.204,.032,GOLD)
    wheel = finish("Tire0")
    for i in range(4):
        obj = wheel if not i else wheel.copy()
        if i:
            bpy.context.collection.objects.link(obj)
        obj.name = f"Tire{i}"
        obj.location = ((1 if i%2 else -1)*.706,.785 if i<2 else -.765,.312)


def head(driver):
    is_fox = driver == 2
    blob((0,-.099,1.576),(.535,.493,.493),SKIN,.86,n=28)
    if driver == 0:
        for i in range(-2,3):
            a = i*.737
            blob((.52*sin(a),-.105,1.58+.49*cos(a)),(.119,.173,.092),SKIN,.29,(0,a,0))
        blob((0,.395,1.527),(.042,.027,.039),WHITE,.26)
        tube([(-.35,.245,1.468),(-.293,.313,1.438),(-.27,.305,1.363),(-.131,.346,1.329),
              (-.105,.361,1.404),(0,.372,1.40),(.105,.361,1.404),(.131,.346,1.329),
              (.27,.305,1.363),(.293,.313,1.438),(.35,.245,1.468)],.024,WHITE)
    elif driver == 1:
        for s in (-1,1):
            blob((s*.128,.245,1.545),(.257,.175,.332),WHITE)
        blob((0,.415,1.49),(.156,.152,.068),ORANGE)
        blob((0,.427,1.53),(.172,.159,.059),GOLD)
        for i in (-1,0,1):
            blob((i*.109,-.14,2.067),(.072,.062,.15-.032*abs(i)),SKIN,.92,(.44,i*.45,0))
    elif is_fox:
        for s in (-1,1):
            blob((s*.199,.268,1.44),(.265,.152,.163),WHITE)
            blob((s*.347,.136,1.438),(.232,.105,.106),WHITE,.82,(0,-s*.2,-s*.52))
            blob((s*.215,.335,1.777),(.093,.04,.031),WHITE,.87,(0,s*.24,-s*.47))
            for y,r,c in [(-.08,.188,SKIN),(.015,.117,BROWN),(.05,.074,PINK)]:
                rod((s*.325,y,1.826),(s*.464,y,2.227-r*.06),r,c,.021)
        blob((0,.375,1.46),(.182,.125,.133),WHITE)
        blob((0,.499,1.518),(.091,.059,.068),BLACK,.82)
        tube([(-.082,.481,1.427),(0,.491,1.40),(.082,.481,1.427)],.012,BROWN)
    else:
        blob((0,-.163,1.764),(.554,.506,.414),BROWN)
        blob((0,.269,1.43),(.429,.216,.207),SKIN)
        tube([(-.179,.459,1.405),(0,.48,1.373),(.179,.459,1.405)],.012,BROWN)
        for s in (-1,1):
            blob((s*.5,-.106,1.556),(.099,.202,.216),BROWN)
            blob((s*.572,-.106,1.566),(.042,.136,.153),GOLD)
            blob((s*.068,.479,1.474),(.017,.01,.023),BROWN)
    for s in (-1,1):
        if driver in (0,3):
            blob((s*.194,.354,1.636),(.133,.065,.132),WHITE)
        y = (.419,.406,.371,.42)[driver]
        blob((s*.187,y,1.628),(.068,.037,.086),BLACK)
        blob((s*.164,y+.036,1.659),(.023,.011,.024),WHITE,n=10)
        if driver in (0,3):
            # Leather band, brass clips, enamel lens rims
            blob((s*.477,-.075,1.851),(.039,.232,.061),BROWN,.48,(.18,s*.435,0))
            blob((s*.486,.054,1.868),(.043,.033,.077),GOLD,.44,(.18,s*.435,0))
            for offset,r,c in [(0,.178,BROWN),(.041,.156,GOLD),(.066,.133,LENS)]:
                blob((s*(.189+offset*.24),.235+offset,1.961+offset*.63),
                     (r,.067,r*.93),c,.86,(.57,0,-s*.36))
            blob((s*.206,.35,2.071),(.064,.017,.019),WHITE,.90,(.62,.35,-s*.32))
    if driver in (0,3):
        blob((0,.328,1.953),(.085,.04,.035),GOLD)
        blob((0,-.493,1.826),(.357,.052,.059),BROWN,.45,(.34,0,0))
        blob((0,-.548,1.819),(.087,.029,.074),GOLD,.41)
    finish("Pilot",(0,-.1,1.51))


for driver,name in enumerate(("gear","bird","fox","turtle")):
    if name == "gear":
        continue  # Built separately from Godot.blend by godot_driver.py.
    bpy.ops.wm.read_factory_settings(use_empty=True)
    material = atlas(driver)
    vertices, faces, uv = [], [], []
    body(driver)
    wheels()
    head(driver)
    bpy.ops.export_scene.gltf(filepath=str(OUT/(name+".glb")),export_format="GLB",
                              export_animations=False,export_image_format="AUTO")
