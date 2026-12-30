"""Blender 5.3 modelling and PBR textures for the blue team."""
from math import pi, sin, cos, radians
from pathlib import Path
import tempfile
import bpy
import bmesh
import numpy as np
from mathutils import Vector, Matrix, Euler
from mathutils.kdtree import KDTree
from PIL import Image, ImageDraw, ImageFilter

tmp = tempfile.TemporaryDirectory()
rng = np.random.default_rng(550)
materials = {}


def image(name, pixels):
    path = Path(tmp.name)/(name+'.png')
    pixels.save(path)
    im = bpy.data.images.load(str(path))
    im.pack()
    return im


def emboss(name, relief, strength, grain):
    h = np.asarray(relief.filter(ImageFilter.GaussianBlur(2)), dtype=float)/255
    y, x = np.gradient(h)
    n = np.stack([-strength*x, strength*y, np.ones_like(x)], axis=2)
    if grain:
        n[:, :, :2] += rng.normal(0, grain, (*x.shape, 2))
    n /= np.linalg.norm(n,axis=2,keepdims=True)
    return image(name,Image.fromarray(np.round(127.5+127.5*n).astype('uint8')))


def mat(name, color, rough=.42, metal=0, tex=None, normal=None, glow=0):
    m = bpy.data.materials.new(name)
    m.use_nodes = True
    nt = m.node_tree
    bs = nt.nodes.get('Principled BSDF')
    rgb = tuple(((v/255+.055)/1.055)**2.4 for v in bytes.fromhex(color))+(1,)
    bs.inputs['Base Color'].default_value = rgb
    bs.inputs['Roughness'].default_value = rough
    bs.inputs['Metallic'].default_value = metal
    if glow:
        bs.inputs['Emission Color'].default_value = rgb
        bs.inputs['Emission Strength'].default_value = glow
    if tex:
        t = nt.nodes.new('ShaderNodeTexImage')
        t.image = tex
        nt.links.new(t.outputs['Color'],bs.inputs['Base Color'])
    if normal:
        n = nt.nodes.new('ShaderNodeNormalMap')
        t = nt.nodes.new('ShaderNodeTexImage')
        t.image = normal
        normal.colorspace_settings.name = 'Non-Color'
        nt.links.new(t.outputs['Color'],n.inputs['Color'])
        nt.links.new(n.outputs['Normal'],bs.inputs['Normal'])
    materials[name] = m
    return m


def livery():
    # Pilot face in orthographic head space. Relief follows the paint edges.
    col = Image.new('RGB',(1024,1024),'#336bdd')
    relief = Image.new('L',col.size,90)
    for canvas, bump in [(col,False),(relief,True)]:
        d = ImageDraw.Draw(canvas)
        white = 204 if bump else '#fffaff'
        for side in (-1,1):
            x = 512+side*184
            for radius, ink in [(99,62 if bump else '#153578'),(94,white),(52,120 if bump else '#111527'),(46,125 if bump else '#242532')]:
                d.ellipse((x-radius,504-radius,x+radius,504+radius),fill=ink)
            if not bump:
                d.ellipse((x-29,473,x-13,489),fill='#555768')
        d.rounded_rectangle((480,481,544,584),12,white)
        pts=[(172,639),(251,646),(265,676),(435,679),(440,650),(584,650),(589,679),(759,676),(773,646),(852,639)]
        d.line(pts,white,25,joint='curve')
    mat('Face','ffffff',.54,tex=image('Visor',col),normal=emboss('VisorNormal',relief,4,.033))
    cloth = emboss('Weave',Image.new('L',(128,128)),0,.058)
    mat('Suit','336bdd',.58,normal=cloth)
    band = Image.new('RGB',(256,32),'#336bdd')
    ImageDraw.Draw(band).rectangle((106,0,149,31),fill='#eef3ff')
    mat('Cuff','ffffff',.53,tex=image('CuffBand',band),normal=cloth)
    mat('Boot','172446',.6,normal=cloth)
    # A stamped badge with a recessed perimeter, six fasteners and real logo.
    logo = Image.open(Path(__file__).with_name('godot_mark.png')).convert('RGBA').getchannel('A')
    logo.thumbnail((296,296))
    col = Image.new('RGB',(512,512),'#2055be')
    relief = Image.new('L',col.size,105)
    for canvas,bump in [(col,False),(relief,True)]:
        d=ImageDraw.Draw(canvas)
        d.rounded_rectangle((7,7,505,505),60,fill=135 if bump else '#2362d6',outline=50 if bump else '#143b8b',width=6)
        for x in (43,469):
            for y in (50,256,462):
                d.ellipse((x-10,y-10,x+10,y+10),fill=52 if bump else '#14234b')
                d.ellipse((x-7,y-7,x+7,y+7),fill=210 if bump else '#ffc070')
                d.line((x-4,y,x+4,y),fill=120 if bump else '#734933',width=2)
        canvas.paste(215 if bump else '#ffffff',((512-logo.width)//2,(512-logo.height)//2),logo)
    mat('Badge','ffffff',.29,.21,image('Works',col),emboss('WorksNormal',relief,5,.008))


def active(o):
    bpy.ops.object.select_all(action='DESELECT')
    bpy.context.view_layer.objects.active = o
    o.select_set(True)


def sculpt(rig):
    livery()
    # Fuse in bind pose so the wheel, seat and hands cannot be welded together.
    pieces = list(rig.children)
    active(pieces[0])
    for part in pieces:
        if part.name.startswith(('Mascot','Crown')):
            for v in part.data.vertices:
                v.co.x *= .895
                v.co.y *= .87
                v.co.z = 1.04+(v.co.z-1.04)*.856
        part.select_set(True)
    bpy.ops.object.join()
    pilot = bpy.context.object
    pilot.name = 'Suit'
    weights = []
    kd = KDTree(len(pilot.data.vertices))
    for v in pilot.data.vertices:
        kd.insert(v.co, v.index)
        weights.append([(pilot.vertex_groups[g.group].name,g.weight) for g in v.groups])
    kd.balance()
    pilot.data.remesh_voxel_size = .008
    pilot.data.use_remesh_preserve_volume = True
    bpy.ops.object.voxel_remesh()
    for typ, params in [('SMOOTH',dict(factor=.77,iterations=5)),
                        ('DECIMATE',dict(ratio=9700/len(pilot.data.loop_triangles) if pilot.data.loop_triangles else 4850/len(pilot.data.polygons)))]:
        mod = pilot.modifiers.new(typ,typ)
        for k,v in params.items(): setattr(mod,k,v)
        bpy.ops.object.modifier_move_to_index(modifier=mod.name,index=0)
        bpy.ops.object.modifier_apply(modifier=mod.name)
    mesh = pilot.data
    mesh.name = "Pilot shell"
    bm = bmesh.new()
    bm.from_mesh(mesh)
    assert all(e.is_manifold and e.is_contiguous for e in bm.edges)
    assert all(v.is_manifold for v in bm.verts)
    todo = set(bm.verts)
    islands = []
    while todo:
        stack=[todo.pop()]
        group=[]
        while stack:
            v=stack.pop()
            group.append(v)
            for e in v.link_edges:
                w=e.other_vert(v)
                if w in todo:
                    todo.remove(w)
                    stack.append(w)
        islands.append(group)
    print('Closed components',list(map(len,islands)),flush=True)
    islands.sort(key=len,reverse=True)
    assert len(islands)==1 or len(islands[1])<120
    for group in islands[1:]:
        bmesh.ops.delete(bm,geom=group,context='VERTS')
    print('Pilot volume',bm.calc_volume(),'triangles',len(bm.calc_loop_triangles()),flush=True)
    bm.to_mesh(mesh)
    bm.free()
    pilot.vertex_groups.clear()
    groups={b.name:pilot.vertex_groups.new(name=b.name) for b in rig.data.bones}
    for v in mesh.vertices:
        mix = {}
        for _,i,dist in kd.find_n(v.co,6):
            for name,w in weights[i]:
                mix[name]=mix.get(name,0)+w/(dist+.005)**3
        if v.co.z>1.085: mix={'Head':1}
        links=sorted(mix.items(),key=lambda item:-item[1])[:4]
        total=sum(w for _,w in links)
        for name,w in links:
            groups[name].add([v.index],w/total,'REPLACE')
    mesh.materials.clear()
    for key in ['Suit','Face','Cuff','Boot']: mesh.materials.append(materials[key])
    while mesh.uv_layers: mesh.uv_layers.remove(mesh.uv_layers[0])
    uv = mesh.uv_layers.new()
    for f in mesh.polygons:
        f.use_smooth=True
        x,y,z=f.center
        if z>1.12 and y<-.10:
            f.material_index=1
        elif .34<abs(x)<.62 and .58<z<.97:
            f.material_index=2
        elif z<.095:
            f.material_index=3
        else: f.material_index=0
        for j in f.loop_indices:
            x,y,z=mesh.vertices[mesh.loops[j].vertex_index].co
            if f.material_index==1: uv.data[j].uv=(.5+x,.5+z-1.377)
            elif f.material_index==2:
                distance=.83*(.55-abs(x))+.55*(z-.718)
                uv.data[j].uv=(.5+(distance-.094)*2.5,y*4)
            else: uv.data[j].uv=(x*3+y*2,z*3-y*2)


class Parts:
    def __init__(self):
        self.verts, self.faces, self.ids, self.uv = [], [], [], []

    def add(self, vertices, faces, material, coords=None):
        base=len(self.verts)
        self.verts.extend(vertices)
        for f in faces:
            self.faces.append(tuple(i+base for i in f))
            self.ids.append(material)
            self.uv.extend(coords[i] if coords else (vertices[i][0]+vertices[i][1],vertices[i][2]) for i in f)

    def panel(self, center, size, material, radius=.02, angles=(0,0,0), taper=0):
        bm=bmesh.new()
        bmesh.ops.create_cube(bm,size=1)
        for v in bm.verts:
            for i in range(3): v.co[i]*=size[i]
        bmesh.ops.bevel(bm,geom=list(bm.edges),offset=min(radius,min(size)*.495),segments=4 if radius>.04 else 2,profile=.5,affect='EDGES')
        bm.verts.index_update()
        vs,uv=[],[]
        rotation=Euler(angles).to_matrix()
        for v in bm.verts:
            x,y,z=v.co
            uv.append((.5-x/size[0],.5+z/size[2]))
            vs.append(Vector(center)+rotation @ Vector((x*(1+taper*z/size[2]),y,z)))
        self.add(vs,[tuple(v.index for v in f.verts) for f in bm.faces],material,uv)
        bm.free()

    def turn(self,center,axis,profile,material,n=36):
        # Lathe a closed cross-section around a unit axle.
        axis=Vector(axis).normalized()
        a=axis.orthogonal().normalized()
        b=axis.cross(a)
        vs,fs,uv=[],[],[]
        for j,(d,r) in enumerate(profile):
            for i in range(n):
                t=2*pi*i/n
                vs.append(Vector(center)+axis*d+(a*cos(t)+b*sin(t))*r)
                uv.append((d*5, i/n*4))
        for j in range(len(profile)):
            start=j*n
            end=(j+1)%len(profile)*n
            for i in range(n):
                k=(i+1)%n
                fs.append((start+i,start+k,end+k,end+i))
        self.add(vs,fs,material,uv)

    def barrel(self,c,axis,r,w,material,n=24):
        self.turn(c,axis,[(-w/2,r*.91),(-w*.39,r),(w*.39,r),(w/2,r*.91),(w/2,.001),(-w/2,.001)],material,n)

    def arch(self,side,y,z,r,half,material):
        vs,fs=[],[]
        for j in range(21):
            t=radians(-63+j*6.3)
            for x,dr in [(-half,-.033),(-half,0),(-half+.026,.02),(half-.026,.02),(half,0),(half,-.033)]:
                vs.append((side*((.60 if y>0 else .694)+x),y+(r+dr)*sin(t),z+(r+dr)*cos(t)))
            if j:
                for i in range(6):
                    k=(i+1)%6
                    fs.append((6*j+i,6*j+k,6*j+k-6,6*j+i-6))
        fs.extend([tuple(range(6)),tuple(reversed(range(120,126)))])
        self.add(vs,fs,material)

    def finish(self,obj):
        mesh=bpy.data.meshes.new(obj.name+' Works')
        mesh.from_pydata(self.verts,[],self.faces)
        keys=list(dict.fromkeys(self.ids))
        for k in keys: mesh.materials.append(materials[k])
        uv=mesh.uv_layers.new()
        for f,key in zip(mesh.polygons,self.ids):
            f.material_index=keys.index(key)
            f.use_smooth=True
        uv.data.foreach_set('uv',np.asarray(self.uv,dtype=np.float32).ravel())
        bm=bmesh.new()
        bm.from_mesh(mesh)
        bmesh.ops.recalc_face_normals(bm,faces=list(bm.faces))
        assert all(e.is_contiguous for e in bm.edges)
        for e in bm.edges:
            e.smooth=e.calc_face_angle()<.83
        bm.to_mesh(mesh)
        bm.free()
        obj.data=mesh
        active(obj)
        mod=obj.modifiers.new('Panel normals','WEIGHTED_NORMAL')
        mod.keep_sharp=True
        bpy.ops.object.modifier_apply(modifier=mod.name)


def build_kart(kart,rim):
    mat('Pearl','e2e8fa',.27,.41)
    mat('Alloy','919ab0',.32,.68)
    mat('Ocean','205aca',.25,.25)
    mat('Blue edge','43d9ff',.25,.3,glow=.55)
    mat('Axle','40485e',.31,.64)
    mat('Grille','101524',.59)
    mat('Lamp','cbfaff',.18,glow=2.3)
    mat('Brake','ff3516',.22,glow=2)
    mat('Filament','ffae28',.18,glow=2)
    mat('Leather','212637',.64)
    h=Image.new('L',(256,256),144)
    ink=ImageDraw.Draw(h)
    for i in range(0,256,32):
        ink.line([(0,i-18),(128,i+9),(256,i-18)],80,4)
    mat('Rubber','252533',.68,normal=emboss('TreadNormal',h,1.35,.034))
    body=Parts()
    panel=body.panel
    panel((0,0,.32),(1.04,1.96,.28),'Pearl',.12)
    panel((0,0,.23),(1.15,1.98,.22),'Axle',.085)
    panel((0,-.17,.405),(.76,.71,.17),'Leather',.078)
    panel((0,-.463,.59),(.74,.189,.57),'Leather',.09,(.18,0,0),-.21)
    # Swept front fairing with an inset shield, recessed intake and headlights.
    panel((0,.731,.46),(.64,.53,.525),'Pearl',.14,(.76,0,0),-.23)
    slope=.81
    panel((0,.925,.582),(.633,.16,.59),'Pearl',.078,(slope,0,0),-.16)
    panel((0,.99,.651),(.483,.045,.434),'Badge',.023,(slope,0,0),-.14)
    panel((0,1.013,.233),(1.04,.26,.23),'Axle',.075)
    panel((0,1.137,.234),(.50,.055,.116),'Grille',.026,taper=-.16)
    panel((0,1.168,.233),(.43,.025,.014),'Alloy',.006)
    panel((0,1.074,.133),(.86,.206,.066),'Leather',.03)
    # Rear engine cover and radiator sit below the driver's shoulders.
    panel((0,-.704,.54),(.80,.51,.485),'Pearl',.12,taper=-.22)
    panel((0,-.96,.56),(.56,.052,.333),'Badge',.026,(.15,0,pi),-.22)
    panel((0,-.918,.263),(1.01,.22,.245),'Axle',.076)
    panel((0,-1.03,.256),(.43,.04,.143),'Grille',.018)
    for i in range(3):
        panel((0,-1.055,.215+.042*i),(.395,.017,.012),'Alloy',.005)
    for side in (-1,1):
        panel((side*.523,.01,.421),(.698,.285,.37),'Ocean',.063,(0,0,-side*pi/2),.16)
        panel((side*.667,.01,.427),(.364,.025,.313),'Badge',.012,(0,0,-side*pi/2))
        panel((side*.54,.008,.221),(.707,.326,.065),'Leather',.027,(0,0,-side*pi/2))
        body.arch(side,-.674,.338,.392,.176,'Pearl')
        body.arch(side,.670,.285,.338,.086,'Pearl')
        panel((side*.426,1.071,.258),(.299,.20,.248),'Alloy',.054,(0,-side*.27,0))
        panel((side*.426,1.166,.259),(.225,.053,.168),'Grille',.026,(0,-side*.27,0))
        panel((side*.426,1.201,.26),(.159,.033,.091),'Lamp',.016,(0,-side*.27,0))
        panel((side*.38,-.948,.48),(.26,.158,.197),'Grille',.048)
        panel((side*.38,-1.031,.48),(.214,.046,.15),'Brake',.021)
        panel((side*.38,-1.06,.48),(.167,.024,.094),'Filament',.011)
        body.turn((side*.293,-1.06,.255),(0,1,0),[(-.052,.085),(-.045,.101),(.102,.101),(.102,.06),(-.052,.06)],'Alloy',20)
        body.barrel((side*.293,-1.028,.255),(0,1,0),.064,.024,'Grille',18)
    body.barrel((0,.43,.641),(0,-.34,.94),.055,.38,'Axle')
    for index in range(4):
        front=index<2
        side=1 if index%2 else -1
        radius=.285 if front else .338
        half=.162 if front else .193
        tire=bpy.context.scene.objects.get('Tire'+str(index))
        tire.location=(side*.694,.670 if front else -.674,radius)
        wheel=Parts()
        axis=(side,0,0)
        profile=[(-half,.49),(-half,.81),(-half*.96,.91),(-half*.80,.986)]
        for t in [-.46,0,.46]:
            profile.extend([(half*(t-.055),1),(half*(t-.025),.96),(half*(t+.025),.96),(half*(t+.055),1)])
        profile.extend([(half*.8,.986),(half*.96,.91),(half,.81),(half,.49)])
        wheel.turn((0,0,0),axis,[(x,r*radius) for x,r in profile],'Rubber',44)
        for d,r,inner,material in [(1.025,.732,.566,'Pearl'),(1.038,.584,.547,'Blue edge'),(.98,.55,.416,'Ocean'),(.82,.43,.09,'Axle')]:
            wheel.turn((0,0,0),axis,[(half*.56,r*radius),(half*d-.009,r*radius),(half*d,(r-.02)*radius),(half*d,inner*radius),(half*.56,inner*radius)],material)
        wheel.barrel((side*half*.86,0,0),axis,radius*.225,half*.38,'Grille')
        wheel.barrel((side*half*1.07,0,0),axis,radius*.142,.021,'Alloy',16)
        wheel.barrel((0,0,0),axis,radius*.54,half*1.32,'Grille',20)
        wheel.finish(tire)
        if side==1:
            body.barrel((0,tire.location.y,radius),(1,0,0),.086,1.4,'Axle',12)
    body.finish(bpy.context.scene.objects.get('Chassis'))
    wheel=Parts()
    wheel.turn((0,0,0),(0,0,1),[(.038*sin(i*pi/6),.26+.038*cos(i*pi/6)) for i in range(12)],'Leather',40)
    for t in [0,pi,pi*1.5]:
        wheel.panel((.132*cos(t),.132*sin(t),0),(.262,.05,.04),'Axle',.017,(0,0,t))
    wheel.barrel((0,0,0),(0,0,1),.072,.09,'Alloy')
    wheel.finish(rim)
