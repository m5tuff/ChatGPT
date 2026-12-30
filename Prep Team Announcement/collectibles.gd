extends RefCounted

# Dimensions in millimetres. Build each style once for the workstation batches.
const INK := Color("1e1820")
const MILK := Color("fff3db")
const HONEY := Color("f5b858")
const ROSE := Color("e78273")
const ONYX := Color("16151b")
const STEEL := Color("47414a")
var surface:SurfaceTool

func make(key:String)->ArrayMesh:
    surface=SurfaceTool.new()
    surface.begin(Mesh.PRIMITIVE_TRIANGLES)
    match key:
        "CatMug": mug()
        "Mascot": cat()
        "HiFi": monitor()
        "Puzzle": puzzle()
        _: push_error("Unknown collectible "+key)
    var mat:=StandardMaterial3D.new()
    mat.vertex_color_use_as_albedo=true
    mat.vertex_color_is_srgb=true
    mat.roughness=.38
    mat.metallic=.13 if key=="HiFi" else .025
    surface.set_material(mat)
    surface.index()
    return surface.commit()

func vertex(v:Vector3,n:Vector3,c:Color):
    surface.set_color(c)
    surface.set_normal(n)
    surface.add_vertex(v*.001)

# Each profile runs from base to rim, with a colour per interval.
func turn(center:Vector3,profile:Array,colors:Array,steps:=24,axes:=Basis.IDENTITY):
    for i in profile.size()-1:
        var p:Vector2=profile[i]
        var q:Vector2=profile[i+1]
        var slope:=(q-p).normalized()
        for j in steps:
            for k in [0,1,2,2,1,3]:
                if p.x==0 or q.x==0:
                    # Emit one triangle for an end cap.
                    break
                var a:=TAU*(j+int(k>1))/steps
                var radial:=Vector3(sin(a),0,cos(a))
                var point:=p if k%2==0 else q
                vertex(center+axes*(radial*point.x+Vector3.UP*point.y),axes*(slope.y*radial-Vector3.UP*slope.x),colors[i])
            if p.x==0 or q.x==0:
                var normal:=axes*Vector3.UP*signf(p.x-q.x)
                var rim:=q if p.x==0 else p
                vertex(center+axes*Vector3.UP*(p.y if p.x==0 else q.y),normal,colors[i])
                for offset in ([0,1] if p.x==0 else [1,0]):
                    var angle:float=TAU*(j+offset)/steps
                    vertex(center+axes*Vector3(rim.x*sin(angle),rim.y,rim.x*cos(angle)),normal,colors[i])

func bead(center:Vector3,radii:Vector3,c:Color,segments:=8,rings:=3,tilt:=0.):
    var shape:=SphereMesh.new()
    shape.radius=1
    shape.height=2
    shape.radial_segments=segments
    shape.rings=rings
    var a:=shape.get_mesh_arrays()
    var rot:=Basis(Vector3.BACK,tilt)
    for i in a[Mesh.ARRAY_INDEX]:
        var v:Vector3=a[Mesh.ARRAY_VERTEX][i]
        vertex(center+rot*(v*radii),rot*((v/radii).normalized()),c)

# Rounded rectangular shell or flush sticker, normal along local +Z.
func panel(center:Vector3,size:Vector2,r:float,depth:float,c:Color,axes:=Basis.IDENTITY):
    var pts:Array[Vector3]=[]
    for i in 4:
        var corner:=Vector2.from_angle(PI*.5*i+PI*.25).sign()*(size*.5-Vector2.ONE*r)
        for j in 4:
            var p:=corner+Vector2.from_angle(PI*.5*(i+j/3.))*r
            pts.append(axes*Vector3(p.x,p.y,0))
    var back:=axes.z*depth
    for i in pts.size():
        var a:=pts[i-1]
        var b:=pts[i]
        for v in [Vector3.ZERO,b,a]:vertex(center+v,axes.z,c)
        if depth>0:
            for v in [Vector3.ZERO,a,b]:vertex(center+v-back,-axes.z,c)
            var n:=(b-a).cross(axes.z).normalized()
            for v in [a,b,b-back,a,b-back,a-back]:vertex(center+v,n,c)

func puzzle():
    var palette:=[Color("f84637"),Color("00b386"),Color("ffd321"),Color("4281de"),MILK,Color("ff7a28")]
    var faces:=[Basis.IDENTITY,Basis(Vector3.UP,PI/2),Basis(Vector3.RIGHT,-PI/2),Basis(Vector3.UP,PI),Basis(Vector3.UP,-PI/2),Basis(Vector3.RIGHT,PI/2)]
    var center:=Vector3.UP*50.
    panel(center+Vector3.BACK*49.4,Vector2(98.8,98.8),4.,98.8,ONYX)
    for i in faces.size():
        var f:Basis=faces[i]
        for j in 9:
            var p:=center+f*Vector3((j%3-1)*32.4,(floori(j/3.)-1)*32.4,50.)
            panel(p,Vector2(29,29),3,0,palette[(i+[0,2,1,1,0,3,2,5,4][j])%6],f)

func monitor():
    var face:=Basis(Vector3.RIGHT,PI/2)
    panel(Vector3(0,120,67),Vector2(150,240),10,137,Color("2d252a"))
    panel(Vector3(0,120,68),Vector2(145,235),9,3,Color("211d24"))
    for i in 2:
        var r:=57. if i==0 else 31.
        var p:=Vector3(0,76 if i==0 else 183,68.1)
        turn(p,[Vector2(r,0),Vector2(r,1),Vector2(.96*r,1.9),Vector2(.9*r,1.9),
            Vector2(.88*r,.7),Vector2(.78*r,1.6),Vector2(.68*r,.9),Vector2(.31*r,.3),
            Vector2(.25*r,1.4),Vector2(.14*r,1.9),Vector2(0,1.9)],
            [ONYX,Color("bb8154"),HONEY,Color("a66b40"),ONYX,Color("302c36"),STEEL,ONYX,Color("292735"),INK],32,face)
    for x in [-59,59]:
        for y in [16,224]:bead(Vector3(x,y,68),Vector3(2,2,1),STEEL)
    panel(Vector3(0,11,68.5),Vector2(13,2),.9,0,Color("72e4e6"))

func cat():
    turn(Vector3.ZERO,[Vector2(0,0),Vector2(51,0),Vector2(55,3),Vector2(55,7),Vector2(52,10),Vector2(0,10)],[INK,INK,HONEY,INK,STEEL],24)
    bead(Vector3(0,38,0),Vector3(28,34,25),MILK,14,7)
    bead(Vector3(0,51,0),Vector3(31,8,27),ROSE,14,4)
    bead(Vector3(0,48,27),Vector3(7,7,5),HONEY)
    bead(Vector3(0,82,0),Vector3(47,37,38),MILK,20,10)
    for sign_x in [-1,1]:
        var x:float=sign_x
        bead(Vector3(16*x,18,16),Vector3(13,10,14),MILK)
        bead(Vector3(27*x,36,14),Vector3(9,18,9),MILK,10,4,x*.29)
        var ear:=Vector3(x*29,98,0)
        turn(ear,[Vector2(18,0),Vector2(4,30),Vector2(0,32)],[MILK,MILK],10,Basis(Vector3.BACK,-x*.31))
        bead(ear+Vector3(4*x,13,9),Vector3(7,13,4),ROSE,10,4,-x*.31)
        bead(Vector3(17*x,83,35),Vector3(4.5,6.5,3),INK)
        bead(Vector3(17*x-1,86,37.5),Vector3.ONE*1.6,MILK)
        bead(Vector3(27*x,76,30),Vector3(6,3,2),ROSE)
        bead(Vector3(4*x,72,37),Vector3(5,1.4,1.7),INK,8,3,.18*x)
    bead(Vector3(0,76,38),Vector3(3,2,2),INK)

func mug():
    var center:=Vector3(-10,0,0)
    var cork:=Color("ad6032")
    turn(center,[Vector2(0,0),Vector2(67,0),Vector2(70,2),Vector2(70,7),Vector2(68,9),Vector2(0,9)],
        [cork,cork,cork,Color("e9ab65"),Color("d28a4b")],32)
    turn(center,[Vector2(0,9),Vector2(40,9),Vector2(46,12),Vector2(49,19),Vector2(49,106),Vector2(48,108),Vector2(45,108),Vector2(44,106),Vector2(44,100),Vector2(41,100),Vector2(0,100)],
        [MILK,MILK,MILK,MILK,MILK,MILK,MILK,Color("edc799"),HONEY,Color("c57537")],32)
    # Continuous elliptical grip.
    for i in 16:
        for j in 8:
            for k in [0,2,1,2,3,1]:
                var a:=(float(i+k%2)/16.-.5)*3.52
                var b:=TAU*(j+int(k>=2))/8
                var n:=Vector3(cos(a)*cos(b),sin(a)*cos(b),sin(b))
                vertex(center+Vector3(50+33*cos(a),61+32*sin(a),0)+n*7,n,MILK)
    for s in [-1.,1.]:
        for i in 3:
            bead(center+Vector3((10-i*2)*s,101+i*.36,6-i*8),Vector3(15-i*2,.7,6-i*.65),MILK,12)
        bead(center+Vector3(10*s,59,48),Vector3(2.4,3,1.8),INK)
        bead(center+Vector3(14*s,54,47),Vector3(4,2,1.5),ROSE)
        for i in 2:bead(center+Vector3(25*s,56+i*6,42),Vector3(6,1,3.8),INK,8,3,s*(i-.5)*.4)
    bead(center+Vector3(0,102.4,0),Vector3(1.7,.65,27),MILK,12)
    bead(center+Vector3(0,55,49),Vector3(2,1.6,1),INK)
    var outline:=[Vector2(0,43),Vector2(-10,44),Vector2(-18,50),Vector2(-21,60),Vector2(-19,78),Vector2(-8,70),Vector2(8,70),Vector2(19,78),Vector2(21,60),Vector2(18,50),Vector2(10,44),Vector2(0,43)]
    for i in outline.size()-1:
        var a:Vector2=outline[i]
        var b:Vector2=outline[i+1]
        var width:=(b-a).normalized().orthogonal()*-1.25
        for uv in [a-width,a+width,b-width,b-width,a+width,b+width]:
            var n:=Vector3(sin(uv.x/49),0,cos(uv.x/49))
            vertex(center+Vector3.UP*uv.y+n*49.65,n,INK)
