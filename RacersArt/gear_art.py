"""Blender 5.3 modelling and PBR textures for the Ion concept."""
from math import pi, sin, cos, radians
from pathlib import Path
import tempfile
import bpy
import bmesh
import numpy as np
from mathutils import Vector, Euler, Matrix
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
    shell_color='d3daef'
    col=Image.new('RGB',(2048,1024),'#'+shell_color)
    light=Image.new('RGB',col.size)
    relief=Image.new('L',col.size,158)
    for side in (-1,1):
        x=512+side*196
        for canvas,inks in [(col,('#80859e','#070d1d','#101d39','#0a2453','#28acff','#b8fbff')),
                            (relief,(96,42,72,78,99,105)),
                            (light,('#000000','#000000','#000522','#002987','#007aff','#61eeff'))]:
            draw=ImageDraw.Draw(canvas)
            for (r,h),ink in zip([(102,119),(99,116),(89,105),(42,72),(25,59),(17,51)],inks):
                draw.rounded_rectangle((x-r,505-h,x+r,505+h),r,ink)
    for canvas,ink,outline in [(col,'#c6c8dd','#a9adc5'),(relief,86,62)]:
        ImageDraw.Draw(canvas).rounded_rectangle((448,520,576,583),5,ink,outline,5)
    face=mat('Face','ffffff',.33,.12,image('Visor',col),emboss('VisorNormal',relief,3,.005))
    nt=face.node_tree
    bs=nt.nodes.get('Principled BSDF')
    t=nt.nodes.new('ShaderNodeTexImage')
    t.image=image('Optics',light)
    nt.links.new(t.outputs['Color'],bs.inputs['Emission Color'])
    bs.inputs['Emission Strength'].default_value=4.5
    mat('Cobalt','113d9e',.27,.28)
    mat('Socket','202436',.44,.42)
    mat('Ceramic','f8f6ff',.31,.16,normal=emboss('Enamel',Image.new('L',(128,128)),0,.012))
    mat('Chin',shell_color,.33,.12)
    mat('Mouth','081b4c',.68)
    mat('Fin','083170',.28,.19)
    mat('Joint','4c628e',.32,.38)
    logo=Image.open(Path(__file__).with_name('godot_mark.png')).convert('RGBA').getchannel('A')
    paint=Image.new('RGB',(1024,1024),'#ff8504')
    paint.paste('#fff9da',(421,764),logo.resize((182,116),Image.Resampling.LANCZOS))
    mat('Bonnet','ffffff',.24,.25,image('Ion',paint),emboss('IonNormal',paint.convert('L'),1.8,.004))
    for key,base,ink in [('Stamp','#464857','#adb1c4')]:
        canvas=Image.new('RGB',(256,256),base)
        mask=logo.resize((180,163),Image.Resampling.LANCZOS)
        canvas.paste(ink,(38,47),mask)
        mat(key,'ffffff',.29,.21,image(key,canvas),emboss(key+'Normal',canvas.convert('L'),2,.005))


def active(o):
    bpy.ops.object.select_all(action='DESELECT')
    bpy.context.view_layer.objects.active=o
    o.select_set(True)


def sculpt(rig):
    livery()
    for part in list(rig.children):
        bpy.data.objects.remove(part,do_unlink=True)
    # Put the shoulder pivots at the outer edge of the chest.
    active(rig)
    bpy.ops.object.mode_set(mode='EDIT')
    for s,suffix in [(1,'.L'),(-1,'.R')]:
        bones=rig.data.edit_bones
        shoulder=Vector((s*.311,.036,.957))
        elbow=shoulder+Vector((s*.23,-.014,-.161))
        wrist=elbow+Vector((s*.215,-.014,-.142))
        shift=wrist-bones['Hand'+suffix].head
        for bone in bones:
            if bone.name.endswith(suffix) and bone.name.split('.')[0] in ('Hand','0','1','2','3','4'):
                bone.translate(shift)
        bones['Arm'+suffix].head=shoulder
        bones['Arm'+suffix].tail=elbow
        bones['Forearm'+suffix].head=elbow
        bones['Forearm'+suffix].tail=wrist
    bpy.ops.object.mode_set(mode='OBJECT')
    armor=Parts()
    bindings=[]
    def bind(name):
        bindings.extend([name]*(len(armor.verts)-len(bindings)))

    clearance=Vector((0,0,-.032))
    hinge=Vector((0,.051,1.406))
    mandible=Parts()
    # Shape the recessed liner to meet the steps in the movable chin.

    def helmet(rings,lower=False):
        vs,fs=[],[]
        n=61 if lower else 62
        def curve(x): return np.sign(x)*abs(x)**.69
        for row,(z,r,lift) in enumerate(rings):
            for i in range(n):
                if lower:
                    # The jaw returns around the neck, leaving clearance
                    # for the collar throughout the opening arc.
                    if i>48:
                        u=1-2*(i-48)/13
                        side=.062-.51*(1.405-z)
                        back=-min(.344,.376*r)
                        vs.append((.437*r*.908*u,back+(side-back)*abs(u)**4,z))
                        continue
                    u=abs(i/24-1)
                    t=pi*(i/48-.5)
                    inset=max(0,(u-.82)/.18)
                    x=.437*r*curve(sin(t))*(1-.092*inset**2)
                    y=-.393*r*cos(t)**.69+u**4*(.062-.51*(1.405-z))
                else:
                    t=2*pi*i/n
                    if row<5:
                        # Circular concave seat rising into the shell above
                        # the rounded crown of the torso.
                        vs.append((r*sin(t),-r*cos(t),z))
                        continue
                    x=.437*r*curve(sin(t))
                    y=-.362*r*curve(cos(t))
                step=.076 if y<0 and .10<abs(x)<.286 else 0
                if not lower and y<0 and z<=1.405:
                    # Recess only the front. The shell behind the pivot stays flush.
                    blend=min(1,-y/.19)
                    depth=max(0,min(1,(1.405-z)/.08))
                    x*=1-.08*depth*blend
                    y*=1-.046*depth*blend
                vs.append((x,y,z-lift*step))
            if len(vs)>n:
                for i in range(n):
                    a=len(vs)-2*n+i
                    b=a+1 if i<n-1 else a+1-n
                    fs.append((a,b,b+n,a+n))
        fs.extend([tuple(reversed(range(n))),tuple(range(len(vs)-n,len(vs)))])
        if lower:
            mandible.add([Vector(v)-hinge for v in vs],fs,'Chin')
            # The inside surface of the moving lip is also lined.
            for j in range((len(rings)-2)*n,(len(rings)-1)*n):
                mandible.ids[j]='Mouth'
            mandible.ids[-1]='Mouth'
        else:
            armor.add(vs,fs,'Face')
            for j in range(5*n,10*n):
                if sum(vs[i][1] for i in fs[j])<-.46:
                    armor.ids[j]='Mouth'
            armor.uv.clear()
            for face in fs:
                front=sum(vs[i][1] for i in face)<0
                for i in face:
                    x,y,z=vs[i]
                    armor.uv.append((.25+x*.5 if front else .75-x*.5,.5+z-1.511))
    helmet([(1.271,.086,0),(1.256,.158,0),(1.229,.208,0),
            (1.19,.243,0),(1.171,.268,0),(1.164,.83,0),(1.18,.818,0),(1.205,.9,0),(1.245,.953,0),(1.284,.981,0),(1.401,.988,1),
            (1.65,.921,0),(1.742,.866,0),(1.79,.802,0),(1.818,.688,0),(1.832,.49,0)])
    # Roll the lip under the face with a broad radius. Keep the proud
    # upper edge independent from the depth of the rounded underside.
    helmet([(1.174,.895,0),(1.178,.931,0),(1.193,.991,0),
            (1.221,1.041,0),(1.258,1.071,0),(1.299,1.081,0),
            (1.393,1.081,1),(1.406,1.069,1),(1.41,.977,1),(1.287,.883,0)],True)
    jaw=bpy.data.objects.new('Jaw',bpy.data.meshes.new('Chin'))
    bpy.context.collection.objects.link(jaw)
    mandible.finish(jaw)
    # Bone parenting uses the tail as its origin. Cancel this bind transform
    # so the object's local X axis coincides with both bearing centers.
    bearing=bpy.data.objects.new('Ear axle',None)
    bpy.context.collection.objects.link(bearing)
    bearing.empty_display_size=.032
    bearing.parent=rig
    bearing.parent_type='BONE'
    bearing.parent_bone='Head'
    head=rig.data.bones['Head']
    bearing.matrix_parent_inverse=(head.matrix_local @ Matrix.Translation((0,head.length,0))).inverted()
    bearing.location=hinge+clearance
    jaw.parent=bearing
    jaw.lock_location=(True,True,True)
    jaw.lock_rotation=(False,True,True)
    stop=jaw.constraints.new('LIMIT_ROTATION')
    stop.name='Chin travel'
    stop.owner_space='LOCAL'
    stop.use_limit_x=True
    stop.max_x=radians(17)
    stop.use_transform_limit=True

    # Short upright leading vane and rearward swept flap on a common base.
    armor.loft([(-.135,1.827,.093,.027),(-.113,1.864,.111,.072),
                (-.05,1.89,.116,.085),(.041,1.912,.117,.072),
                (.157,1.932,.109,.047),(.246,1.95,.078,.018)],'Fin')
    armor.loft([(-.141,1.865,.093,.025),(-.112,1.91,.099,.098),
                (-.081,1.92,.1,.108),(.007,1.935,.098,.091),
                (.032,1.945,.092,.074),(.047,1.958,.087,.044)],'Fin')
    for s in (-1,1):
        armor.panel((s*.205,-.298,1.732),(.278,.078,.152),'Cobalt',.012,(.15,-s*.302,s*.32))
        for x,r,w,m in [(.449,.081,.046,'Joint'),(.468,.074,.042,'Ceramic'),(.491,.055,.013,'Ceramic')]:
            armor.barrel((s*x,.051,1.406),(s,0,0),r,w,m,20)
    armor.verts=[Vector(v)+clearance for v in armor.verts]
    bind('Head')
    start_body=len(armor.verts)
    # Flat shoulder deck. Replace two patches of the barrel with circular
    # sockets, keeping the lip and recessed back continuous with the shell.
    n=48
    # Broad rolled bevels with a shallow convex midsection.
    levels=[(.651,.184),(.665,.234),(.702,.266),(.85,.273),
            (.904,.273),(.957,.272),(1.01,.269),(1.046,.261),
            (1.078,.237),(1.101,.211),(1.113,.18),(1.116,.153)]
    # Broad across the shoulders, shallow in profile. Compensate the
    # socket rings for the oval section so their openings stay circular.
    width_scale, depth_scale = 1.18, .79
    def body_radius(z):
        return float(np.interp(z,*zip(*levels)))
    vs,fs=[],[]
    index={}
    for j,(z,r) in enumerate(levels):
        for i in range(n):
            if 3<j<7 and min(i,n-i,abs(i-n//2))<2:
                continue
            t=2*pi*i/n
            # Give the socket lip room within its surrounding quad patch.
            t+=.205*sin(2*t)
            index[i,j]=len(vs)
            vs.append(Vector((r*cos(t),r*sin(t),z)))
    for j in range(len(levels)-1):
        for i in range(n):
            k=(i+1)%n
            if all((u,v) in index for u in (i,k) for v in (j,j+1)):
                fs.append((index[i,j],index[k,j],index[k,j+1],index[i,j+1]))
    fs.extend([tuple(index[i,j] for i in range(n)) for j in (0,len(levels)-1)])
    inset=[]
    for side in (-1,1):
        mid=0 if side==1 else n//2
        ring=[index[(mid+u)%n,5+v] for u,v in
              [(2,0),(2,1),(2,2),(1,2),(0,2),(-1,2),(-2,2),(-2,1),
               (-2,0),(-2,-1),(-2,-2),(-1,-2),(0,-2),(1,-2),(2,-2),(2,-1)]]
        for radius,depth in [(.068,0),(.064,-.004),(.058,-.004),(.054,.002),(.054,.029)]:
            nxt=[]
            for i in range(16):
                t=2*pi*i/16
                y=radius*cos(t)/depth_scale
                nxt.append(len(vs))
                z=.957+radius*sin(t)
                vs.append(Vector((side*((body_radius(z)**2-y*y)**.5-depth),side*y,z)))
            for i in range(16):
                if radius<=.054: inset.append(len(fs))
                fs.append((ring[i-1],ring[i],nxt[i],nxt[i-1]))
            ring=nxt
        inset.append(len(fs))
        fs.append(tuple(ring))
    offset=len(armor.ids)
    armor.add(vs,fs,'Ceramic')
    for i in inset: armor.ids[offset+i]='Socket'
    # Curve the chest insert around the barrel at a constant offset.
    for width,height,depth,finish in [(.313,.30,.276,'Fin'),(.283,.27,.287,'Ceramic')]:
        start=len(armor.verts)
        armor.panel((0,-depth,.86),(width,.026,height),finish,.012,cuts=5)
        for i in range(start,len(armor.verts)):
            x,y,z=armor.verts[i]
            y-=body_radius(z)-.272
            armor.verts[i]=Vector((-y*sin(x/.272),y*cos(x/.272),z))
    for v in armor.verts[start_body:]:
        v.x*=width_scale
        v.y*=depth_scale
    armor.barrel((0,0,.648),(0,0,1),.183,.112,'Socket',15)
    for v in armor.verts[start_body:]:
        v.y+=.036
    bind('Spine')
    for s,suffix in [(1,'.L'),(-1,'.R')]:
        for bone,r in [('Thigh',.101),('Shin',.086)]:
            link=rig.data.bones[bone+suffix]
            a,b=link.head_local,link.tail_local
            diff=b-a
            length=diff.length
            if bone=='Shin':
                # Single axis from the knee down to a rounded blue toe.
                armor.turn(a,diff,[(.027,.064),(.038,.074),(.057,.074),
                                   (.93*length,.038),(.95*length,.034),(.95*length,.01),(.027,.01)],'Ceramic',16)
                armor.turn(a,diff,[(.918*length,.035),(.96*length,.034),
                                   (length+.019,.018),(length+.027,.005),
                                   (length+.027,.001),(.918*length,.001)],'Fin',17)
            else:
                armor.turn(a,diff,[(.67*r,.94*r),(.73*r,r),(.79*length,.66*r),
                                   (.89*length,.67*r),(.89*length,.02),(.67*r,.02)],'Ceramic',14)
            armor.ball(a,r*(.82 if bone=='Shin' else 1.10),'Fin',13,10)
            bind(bone+suffix)
        # Shoulder bearing, enamel sleeves and a blue exposed elbow.
        upper=rig.data.bones['Arm'+suffix]
        lower=rig.data.bones['Forearm'+suffix]
        a,b,c=upper.head_local,upper.tail_local,lower.tail_local
        armor.barrel(a+(b-a)*.018,b-a,.037,.081,'Fin',15)
        armor.turn(a,b-a,[(.023,.033),(.027,.043),(.041,.043),(.202,.063),
                          (.223,.068),(.227,.063),(.227,.021),(.023,.021)],'Ceramic',17)
        bind('Arm'+suffix)
        armor.ball(b,.078,'Fin',20,13)
        armor.turn(b,c-b,[(.024,.055),(.035,.062),(.057,.065),(.165,.092),
                          (.184,.095),(.192,.091),(.197,.058),(.024,.043)],'Ceramic',21)
        armor.barrel(b+(c-b).normalized()*.201,c-b,.082,.022,'Fin',16)
        armor.ball(c,.078,'Ceramic',16,10)
        bind('Forearm'+suffix)
        # Grip in steering-wheel space. Two curved fingers roll around the
        # rim, with the thumb on the driver's side of the wheel.
        grip=Vector((s*.313,.093,.083))
        def local(x,y,z):
            return c+Vector((s*x,y,z))-grip
        armor.panel(local(.299,.035,.086),(.155,.163,.18),'Ceramic',.046,(0,-s*.34,s*.14))
        armor.ball(local(.218,.035,.132),.046,'Ceramic',16,9)
        for angle in (.222,.504):
            radial=Vector((s*cos(angle),-.326*sin(angle),.946*sin(angle)))
            tangent=Vector((-s*sin(angle),-.326*cos(angle),.946*cos(angle)))
            normal=Vector((0,-.946,-.326))
            vs,fs=[],[]
            for k in range(10):
                arc=(-.28,.06,.33,.69,.74,.80,1.42,1.5,2.1,2.66)[k]
                outward=radial*cos(arc)+normal*sin(arc)
                radius=.019 if k in (0,4,7,9) else .031
                for j in range(10):
                    t=j*pi/5
                    vs.append(c-grip+radial*.26+outward*(.058+radius*cos(t))+tangent*.034*np.sign(sin(t))*abs(sin(t))**.61)
                    if k:
                        i=10*k+j
                        h=10*k+(j+1)%10
                        fs.append((i,h,h-10,i-10))
            fs.extend([tuple(range(10)),tuple(reversed(range(90,100)))])
            start=len(armor.ids)
            armor.add(vs,fs,'Fin')
            for row in (1,2,5,7,8):
                armor.ids[start+10*row:start+10*(row+1)]=['Ceramic']*10
        bind('Hand'+suffix)
    shell=bpy.data.objects.new('Suit',bpy.data.meshes.new('Shell'))
    bpy.context.collection.objects.link(shell)
    armor.finish(shell)
    for name in sorted(set(bindings)):
        shell.vertex_groups.new(name=name).add([i for i,b in enumerate(bindings) if b==name],1,'REPLACE')
    shell.parent=rig
    shell.modifiers.new('Pilot','ARMATURE').object=rig
    total=len(shell.data.loop_triangles)+len(jaw.data.loop_triangles)
    assert total==15000,total


    print('Driver triangles including jaw',total,flush=True)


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

    def panel(self, center, size, material, radius=.02, angles=(0,0,0), taper=0,cuts=0):
        bm=bmesh.new()
        bmesh.ops.create_cube(bm,size=1)
        for v in bm.verts:
            for i in range(3): v.co[i]*=size[i]
        bmesh.ops.bevel(bm,geom=list(bm.edges),offset=min(radius,min(size)*.495),segments=4 if radius>.04 else 2,profile=.5,affect='EDGES')
        if cuts:
            bmesh.ops.subdivide_edges(bm,edges=[e for e in bm.edges if abs(e.verts[0].co.x-e.verts[1].co.x)>size[0]*.8],cuts=cuts,use_grid_fill=True)
            bmesh.ops.bisect_plane(bm,geom=list(bm.edges)+list(bm.faces),
                                   plane_co=(0,0,0),plane_no=(0,0,1))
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

    def ball(self,center,r,material,u=12,v=7):
        bm=bmesh.new()
        bmesh.ops.create_uvsphere(bm,u_segments=u,v_segments=v,radius=r)
        bm.verts.index_update()
        self.add([v.co+Vector(center) for v in bm.verts],[tuple(v.index for v in f.verts) for f in bm.faces],material)
        bm.free()

    def loft(self,stations,material):
        # Longitudinal stations give the fairings a changing crown and taper.
        vs,fs=[],[]
        n=20
        def curve(x): return np.sign(x)*abs(x)**.46
        for y,z,w,h in stations:
            for i in range(n):
                t=2*pi*i/n
                vs.append((w*curve(cos(t)),y,z+h*curve(sin(t))))
            if len(vs)>n:
                for i in range(n):
                    a=len(vs)-2*n+i
                    b=a+1 if i<n-1 else a+1-n
                    fs.append((a,b,b+n,a+n))
        fs.extend([tuple(reversed(range(n))),tuple(range(len(vs)-n,len(vs)))])
        coords=[(.5+x/.68,1-(y-.413)/.75) for x,y,z in vs] if material=='Bonnet' else None
        self.add(vs,fs,material,coords)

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
            e.smooth=e.calc_face_angle()<(.65 if obj.name in ('Suit','Jaw') else .83)
        bm.to_mesh(mesh)
        bm.free()
        obj.data=mesh
        if obj.name=='Jaw':
            # Avoid biasing the curved chin toward the broad lip faces.
            return
        active(obj)
        mod=obj.modifiers.new('Panel normals','WEIGHTED_NORMAL')
        mod.keep_sharp=True
        bpy.ops.object.modifier_apply(modifier=mod.name)


def build_kart(kart,rim):
    mat('Alloy','919ab0',.32,.68)
    mat('Axle','40485e',.31,.64)
    mat('Grille','101524',.59)
    mat('Brake','fc2111',.22,glow=.45)
    mat('Leather','212637',.64)
    h=Image.new('L',(256,256),144)
    ink=ImageDraw.Draw(h)
    for i in range(0,256,32):
        ink.line([(0,i-18),(128,i+9),(256,i-18)],80,4)
    mat('Rubber','252533',.68,normal=emboss('TreadNormal',h,1.35,.034))
    body=Parts()
    panel=body.panel
    mat('Tangerine','ff8504',.24,.25)
    mat('Apricot','ffab24',.24,.36)
    mat('Heat shield','33374a',.4,.62)
    mat('Strip','0084ff',.2,glow=3.7)
    mat('Ice','6edfff',.17,glow=6)
    mat('Core','ff6015',.19,glow=3)
    panel((0,0,.231),(.927,1.95,.208),'Axle',.074)
    panel((0,-.17,.363),(.672,.72,.23),'Leather',.075)
    panel((0,-.416,.75),(.63,.207,.74),'Leather',.075,(.17,0,0),-.19)
    # One continuous tapered bonnet and a shallow front wing.
    body.loft([(.413,.683,.098,.061),(.466,.696,.118,.089),(.539,.676,.142,.118),
               (.732,.543,.205,.135),(.962,.397,.264,.141),(1.116,.344,.281,.079),
               (1.162,.343,.245,.031)],'Bonnet')
    body.loft([(.775,.301,.324,.048),(.879,.322,.426,.089),
               (1.047,.33,.525,.047),(1.139,.329,.491,.021)],'Tangerine')
    panel((0,1.006,.232),(1.072,.314,.232),'Heat shield',.072,taper=-.048)
    panel((0,1.162,.196),(.396,.022,.091),'Grille',.01,taper=-.17)
    panel((0,1.053,.125),(.952,.228,.045),'Leather',.02)
    # Seat back, wiring cover, light bar and illuminated rear grille.
    panel((0,-.578,.781),(.544,.221,.653),'Socket',.102,taper=-.21)
    panel((0,-.708,.861),(.274,.094,.291),'Axle',.044,(.095,0,pi))
    panel((0,-.759,.861),(.153,.015,.152),'Stamp',.007,(.095,0,pi))
    panel((0,-.839,.581),(.963,.194,.151),'Heat shield',.048)
    panel((0,-.939,.579),(.51,.016,.045),'Grille',.007)
    panel((0,-.911,.326),(.677,.244,.301),'Heat shield',.068)
    for y,w,h,k in [(-1.033,.504,.233,'Grille'),(-1.052,.424,.172,'Strip'),
                    (-1.064,.405,.153,'Socket'),(-1.078,.34,.106,'Grille')]:
        panel((0,y,.307),(w,.03,h),k,.014)
    for i in range(-4,5):
        panel((i*.033,-1.096,.307),(.009,.009,.092),'Alloy',.004,(0,.36,0))
    for side in (-1,1):
        origin=Vector((side*.511,-.646,.917))
        axis=Vector((side*.16,-.952,.35)).normalized()
        panel((side*.388,-.471,.657),(.082,.124,.554),'Alloy',.034,(.464,0,0))
        body.barrel((side*.42,-.526,.819),(side,0,0),.075,.22,'Axle',16)
        body.turn(origin,axis,[(-.33,.038),(-.304,.054),(-.118,.102),(-.073,.107),
            (-.08,.031),(-.326,.024)],'Alloy',24)
        body.barrel(origin-axis*.333,axis,.026,.014,'Apricot',12)
        body.barrel(origin-axis*.128,axis,.128,.108,'Socket',24)
        body.turn(origin,axis,[(-.148,.125),(-.147,.142),(-.132,.155),(.128,.219),
            (.162,.224),(.187,.212),(.19,.178),(.147,.164),(-.144,.103)],'Tangerine')
        body.turn(origin,axis,[(.128,.221),(.136,.225),(.143,.222),(.141,.215),(.13,.21)],'Apricot')
        body.turn(origin,axis,[(.095,.158),(.185,.174),(.216,.16),(.236,.137),
            (.236,.122),(.214,.113),(.091,.11)],'Alloy')
        body.turn(origin,axis,[(.024,.115),(.218,.119),(.225,.108),(.211,.092),(.025,.092)],'Grille')
        body.barrel(origin+axis*.041,axis,.118,.022,'Grille')
        radial=Vector((0,0,1)).cross(axis).normalized()
        for i in range(8):
            a=i*pi/4
            normal=cos(a)*radial+sin(a)*axis.cross(radial)
            body.barrel(origin+axis*.081+normal*.208,normal,.015,.015,'Apricot',10)
        # Angled intake recessed into each orange sill.
        for x,w,h,key in [(.458,.705,.263,'Tangerine'),(.571,.596,.184,'Alloy'),(.582,.54,.138,'Grille')]:
            panel((side*x,0,.304),(w,.216 if key=='Tangerine' else .023,h),key,.04,(0,.108,-side*pi/2),.077)
        for i in range(3):
            panel((side*.597,-.199+i*.041,.326),(.012,.012,.105),'Axle',.005,(.32,0,0))
        for y,z in [(.64,.305),(-.685,.371)]:
            body.barrel((side*.428,y,z),(side,0,0),.055,.398,'Socket',15)
            body.barrel((side*.417,y-.124,z+.034),(side,-.23,-.22),.023,.375,'Alloy',12)
        for y,w,h,key in [(1.149,.252,.093,'Grille'),(1.165,.212,.064,'Strip'),(1.179,.174,.034,'Ice')]:
            panel((side*.364,y,.249),(w,.025,h),key,.012,(0,-side*.098,0))
        for y,w,h,key in [(-.939,.215,.1,'Brake'),(-.955,.151,.053,'Core')]:
            panel((side*.352,y,.583),(w,.025,h),key,.012,(0,-side*.085,0))
        for z in [.251,.363]:
            body.barrel((side*.281,-1.035,z),(0,1,0),.016,.031,'Apricot',10)
    body.barrel((0,.43,.641),(0,-.34,.94),.055,.38,'Axle')
    for index in range(4):
        front=index<2
        side=1 if index%2 else -1
        radius=.317 if front else .371
        half=.185 if front else .219
        tire=bpy.context.scene.objects.get('Tire'+str(index))
        tire.location=(side*.738,.668 if front else -.706,radius)
        wheel=Parts()
        axis=(side,0,0)
        profile=[(-half,.49),(-half,.81),(-half*.96,.91),(-half*.80,.986)]
        for t in [-.46,0,.46]:
            profile.extend([(half*(t-.055),1),(half*(t-.025),.96),(half*(t+.025),.96),(half*(t+.055),1)])
        profile.extend([(half*.8,.986),(half*.96,.91),(half,.81),(half,.49)])
        wheel.turn((0,0,0),axis,[(x,r*radius) for x,r in profile],'Rubber',44)
        for d,r,inner,material in [(1.025,.741,.654,'Axle'),(1.038,.668,.612,'Apricot'),(.997,.624,.413,'Alloy'),(.81,.43,.09,'Axle')]:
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
