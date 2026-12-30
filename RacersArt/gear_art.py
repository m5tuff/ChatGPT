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
    # Two planar UV islands on opposite sides of the helmet.
    col = Image.new('RGB',(2048,1024),'#e1e4f6')
    relief = Image.new('L',col.size,130)
    for canvas, bump in [(col,False),(relief,True)]:
        d=ImageDraw.Draw(canvas)
        def ink(height,color):
            return height if bump else color
        d.rounded_rectangle((1380,484,1692,749),32,fill=ink(120,'#dadff3'),outline=ink(45,'#929abb'),width=6)
        d.line([(1536,750),(1536,1024)],ink(65,'#acb3cf'),3)
        for side in (-1,1):
            x=512+side*206
            for r,h,c in [(107,60,'#56628b'),(101,167,'#e7f6ff'),(94,159,'#6ac8ff'),(86,75,'#0c1327'),(79,98,'#171f35')]:
                d.ellipse((x-r,521-r,x+r,521+r),fill=ink(h,c))
            if not bump:
                d.arc((x-71,450,x+71,592),213,285,fill='#424f68',width=9)
        d.rounded_rectangle((450,572,574,633),5,fill=ink(42,'#838aa7'),outline=ink(34,'#505776'),width=7)
        path=[(0,670),(176,670),(211,752),(388,752),(416,677),(608,677),(636,752),(813,752),(848,670),(1023,670)]
        d.polygon(path+[(1023,1024),(0,1024)],fill=ink(174,'#f1f3ff'))
        d.line(path,ink(44,'#8894b4'),10,joint='curve')
        d.line([(x,y+8) for x,y in path],ink(202,'#ffffff'),6,joint='curve')
    mat('Face','ffffff',.34,.09,image('Visor',col),emboss('VisorNormal',relief,3,.006))
    cloth=emboss('Weave',Image.new('L',(128,128)),0,.018)
    mat('Suit','e3e7fb',.36,.1,normal=cloth)
    band=Image.new('RGB',(256,32),'#e3e7fb')
    d=ImageDraw.Draw(band)
    for x in [87,177]: d.rectangle((x,0,x+4,31),fill='#34446a')
    mat('Cuff','ffffff',.32,.1,tex=image('CuffBand',band),normal=cloth)
    mat('Boot','23365b',.42,normal=cloth)
    mat('Cobalt','254894',.29,.29)
    mat('Socket','202b41',.43,.34)
    mat('Ceramic','e3e8fa',.31,.16)
    mat('Joint','4c628e',.32,.38)
    # A stamped badge with a recessed perimeter, six fasteners and real logo.
    logo = Image.open(Path(__file__).with_name('godot_mark.png')).convert('RGBA').getchannel('A')
    logo.thumbnail((296,296))
    col = Image.new('RGB',(512,512),'#25488d')
    relief = Image.new('L',col.size,105)
    for canvas,bump in [(col,False),(relief,True)]:
        d=ImageDraw.Draw(canvas)
        d.rounded_rectangle((7,7,505,505),60,fill=135 if bump else '#3259a5',outline=50 if bump else '#143b8b',width=6)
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
    for part in list(rig.children):
        if part.name.startswith(('Mascot','Crown')):
            bpy.data.objects.remove(part,do_unlink=True)
    pieces=list(rig.children)
    active(pieces[0])
    for part in pieces:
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
                        ('DECIMATE',dict(ratio=3900/len(pilot.data.loop_triangles) if pilot.data.loop_triangles else 1950/len(pilot.data.polygons)))]:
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
        if z<.675 and abs(x)<.33:
            f.material_index=3
        elif .34<abs(x)<.62 and .58<z<.97:
            f.material_index=2
        else: f.material_index=0
        for j in f.loop_indices:
            x,y,z=mesh.vertices[mesh.loops[j].vertex_index].co
            if f.material_index==2:
                distance=.83*(.55-abs(x))+.55*(z-.718)
                uv.data[j].uv=(.5+(distance-.094)*2.5,y*4)
            else: uv.data[j].uv=(x*3+y*2,z*3-y*2)


    # Use rigid weights for the mechanical shell and pivots.
    armor=Parts()
    bindings=[]
    def bind(name):
        bindings.extend([name]*(len(armor.verts)-len(bindings)))
    # Closed, gently squared shell, flatter under the chin.
    rings=[(1.115,.49),(1.124,.71),(1.15,.85),(1.196,.935),(1.27,.984),
           (1.36,1),(1.51,1),(1.62,.977),(1.703,.93),(1.77,.84),
           (1.824,.692),(1.859,.49),(1.876,.24)]
    n=48
    verts,faces=[],[]
    def curve(x): return np.sign(x)*abs(x)**.76
    for z,r in rings:
        for i in range(n):
            t=2*pi*i/n
            verts.append((.462*r*curve(sin(t)),-.417*r*curve(cos(t)),z))
        if len(verts)>n:
            for i in range(n):
                a=len(verts)-2*n+i
                b=a+1 if i<n-1 else a+1-n
                faces.append((a,b,b+n,a+n))
    faces.extend([tuple(reversed(range(n))),tuple(range(len(verts)-n,len(verts)))])
    armor.add(verts,faces,'Face')
    armor.uv.clear()
    for face in faces:
        front=sum(verts[i][1] for i in face)<0
        for i in face:
            x,y,z=verts[i]
            armor.uv.append((.25+x*.5 if front else .75-x*.5,.5+z-1.49))
    armor.panel((0,-.093,1.932),(.266,.298,.257),'Cobalt',.034,taper=-.08)
    for s in (-1,1):
        armor.panel((s*.363,-.07,1.785),(.237,.267,.213),'Cobalt',.032,(0,s*.71,0))
        armor.panel((s*.217,-.363,1.693),(.313,.142,.162),'Cobalt',.023,(.24,-s*.224,s*.31))
        for x,r,w,m in [(.473,.133,.09,'Ceramic'),(.517,.104,.013,'Joint'),(.526,.099,.018,'Ceramic')]:
            armor.barrel((s*x,0,1.382),(s,0,0),r,w,m,24)
    bind('Head')
    armor.barrel((0,0,1.066),(0,0,1),.177,.135,'Socket')
    armor.panel((0,0,.842),(.584,.432,.411),'Ceramic',.087,taper=.13)
    armor.barrel((0,0,.643),(0,0,1),.276,.082,'Socket')
    bind('Spine')
    for s,suffix in [(1,'.L'),(-1,'.R')]:
        axis=(s*.18,-.014,-.12)
        armor.barrel((s*.27,-.006,.906),axis,.144,.186,'Joint',18)
        armor.barrel((s*.32,-.01,.87),axis,.116,.048,'Socket',16)
        bind('Arm'+suffix)
        armor.turn((s*.449,-.021,.783),axis,[(-.112,.084),(-.088,.11),(.065,.106),
            (.08,.096),(.08,.069),(-.112,.069)],'Ceramic',16)
        armor.barrel((s*.521,-.026,.737),axis,.098,.014,'Joint',14)
        bind('Forearm'+suffix)
    shell=bpy.data.objects.new('Shell',bpy.data.meshes.new('Shell'))
    bpy.context.collection.objects.link(shell)
    armor.finish(shell)
    for name in set(bindings):
        shell.vertex_groups.new(name=name).add([i for i,b in enumerate(bindings) if b==name],1,'REPLACE')
    shell.matrix_world=pilot.matrix_world
    active(pilot)
    shell.select_set(True)
    bpy.ops.object.join()
    print('Armored driver triangles',len(pilot.data.loop_triangles),flush=True)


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
    mat('Ocean','294d99',.25,.25)
    mat('Blue edge','43d9ff',.25,.3,glow=.55)
    mat('Axle','40485e',.31,.64)
    mat('Grille','101524',.59)
    mat('Lamp','cbfaff',.18,glow=2.3)
    mat('Brake','fc2111',.22,glow=.45)
    mat('Filament','ff2818',.18,glow=.85)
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
    panel((0,.925,.582),(.666,.194,.59),'Pearl',.078,(slope,0,0),-.16)
    panel((0,1.002,.664),(.522,.045,.455),'Badge',.023,(slope,0,0),-.14)
    panel((0,1.013,.233),(1.04,.26,.23),'Axle',.075)
    panel((0,1.137,.234),(.39,.055,.097),'Grille',.026,taper=-.16)

    panel((0,1.074,.133),(.92,.206,.052),'Leather',.03)
    # High-backed seat fairing and recessed transaxle.
    panel((0,-.669,.69),(.703,.475,.744),'Cobalt',.117,taper=-.17)
    panel((0,-.902,.863),(.551,.057,.37),'Badge',.028,(.06,0,pi),-.13)
    panel((0,-.914,.352),(.723,.227,.303),'Axle',.07)
    panel((0,-1.03,.236),(.284,.135,.211),'Leather',.039)
    panel((0,-1.106,.236),(.195,.019,.132),'Grille',.008)
    mat('Tangerine','ef7410',.3,.22)
    mat('Apricot','ff9622',.27,.26)
    mat('Heat shield','33374a',.4,.62)
    for side in (-1,1):
        # Paired swept exhausts. Each rolled lip surrounds a deep, stepped bore.
        origin=Vector((side*.505,-.655,.934))
        axis=Vector((side*.234,-.863,.51)).normalized()
        panel((side*.442,-.496,.707),(.177,.214,.304),"Heat shield",.042,(.22,0,0))
        body.barrel((side*.448,-.489,.791),(side,0,0),.083,.252,"Axle",20)
        body.barrel((side*.575,-.489,.791),(side,0,0),.041,.014,"Alloy",16)
        body.barrel(origin-axis*.132,axis,.111,.325,'Heat shield')
        body.barrel(origin-axis*.224,axis,.084,.257,'Alloy')
        body.turn(origin,axis,[(-.168,.116),(-.155,.146),(-.128,.175),
            (.116,.18),(.119,.176),(.119,.146),(-.115,.133)],'Tangerine')
        body.turn(origin,axis,[(.108,.17),(.112,.177),(.133,.177),(.138,.165),
            (.138,.149),(.108,.149)],'Heat shield')
        body.turn(origin,axis,[(.125,.164),(.128,.18),(.182,.18),(.201,.173),
            (.211,.156),(.211,.133),(.199,.127),(.13,.129)],'Apricot')
        body.turn(origin,axis,[(.025,.138),(.2,.138),(.208,.127),(.205,.11),
            (.169,.107),(.163,.088),(.025,.088)],'Heat shield')
        body.barrel(origin+axis*.06,axis,.113,.035,'Grille')
        body.turn(origin,axis,[(.083,.095),(.12,.094),(.122,.084),(.082,.083)],'Alloy',24)
        radial=Vector((0,0,1)).cross(axis).normalized()
        for i in range(8):
            a=i*pi/4
            normal=cos(a)*radial+sin(a)*axis.cross(radial)
            body.barrel(origin-axis*.086+normal*.174,normal,.013,.012,'Apricot',8)
        panel((side*.523,.01,.421),(.698,.285,.37),'Ocean',.063,(0,0,-side*pi/2),.16)
        panel((side*.667,.01,.427),(.364,.025,.313),'Badge',.012,(0,0,-side*pi/2))
        panel((side*.54,.008,.221),(.707,.326,.065),'Leather',.027,(0,0,-side*pi/2))
        panel((side*.352,-.922,.422),(.135,.138,.212),'Heat shield',.042,(.3,0,0))
        body.barrel((side*.413,-.804,.29),(1,0,0),.087,.367,'Grille',16)
        panel((side*.509,.01,.593),(.759,.316,.044),'Pearl',.019,(0,0,-side*pi/2))
        body.arch(side,-.674,.338,.392,.176,'Pearl')
        panel((side*.401,1.112,.233),(.25,.125,.129),'Heat shield',.038,(0,-side*.09,0))
        panel((side*.401,1.177,.233),(.177,.024,.062),'Lamp',.012,(0,-side*.09,0))
        panel((side*.38,-.948,.572),(.296,.158,.197),'Heat shield',.048,(0,-side*.095,0))
        panel((side*.38,-1.031,.572),(.232,.046,.128),'Brake',.021,(0,-side*.095,0))
        panel((side*.38,-1.06,.572),(.17,.024,.069),'Filament',.011,(0,-side*.095,0))
    body.barrel((0,.43,.641),(0,-.34,.94),.055,.38,'Axle')
    for index in range(4):
        front=index<2
        side=1 if index%2 else -1
        radius=.303 if front else .338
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
        for d,r,inner,material in [(1.025,.732,.566,'Pearl'),(1.038,.584,.547,'Alloy'),(.98,.55,.416,'Ocean'),(.82,.43,.09,'Axle')]:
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
