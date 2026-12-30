extends Node3D
# All surfaces are drawn in the transparent pass after the scene depth and
# colour copies. The scanner can never pick up its own lens or casing.
const CAPACITY:=5.
const RECHARGE:=8.
const SCREEN:=Vector2(.242,.150)
var battery:=CAPACITY
var raised:=false
var lift:=0.
var leds:Array[MeshInstance3D]=[]
var feed:=ShaderMaterial.new()
var finishes:={}
var screen:MeshInstance3D

func finish(hex:String,order:int)->StandardMaterial3D:
    var key:=hex+str(order)
    if finishes.has(key):return finishes[key]
    var m:=StandardMaterial3D.new()
    m.albedo_color=Color(hex)
    m.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
    m.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
    m.no_depth_test=true
    m.disable_fog=true
    m.render_priority=order
    m.cull_mode=BaseMaterial3D.CULL_DISABLED
    finishes[key]=m
    return m

func part(mesh:Mesh,pos:Vector3,mat:Material)->MeshInstance3D:
    var obj:=MeshInstance3D.new()
    obj.mesh=mesh
    obj.material_override=mat
    obj.position=pos
    obj.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    add_child(obj)
    return obj

# Extruded rounded shells with a sloping chamfer around the front edge.
func shell(x:float,y:float,z:float,w:float,h:float,r:float,t:float,colors:Array,order:int):
    var loops:=[]
    for layer in 3:
        var ring:=PackedVector3Array()
        var inset:=minf(r*.54,t*.33) if layer==2 else 0.
        for corner in 4:
            var a:=corner*PI*.5
            var mid:=Vector2(signf(cos(a+.7))*(w*.5-r),signf(sin(a+.7))*(h*.5-r))
            for j in 6:
                var xy:=mid+Vector2.RIGHT.rotated(a+j*PI/10.)*(r-inset)
                ring.append(Vector3(xy.x,xy.y,[-t,-minf(r*.54,t*.33),0.][layer]))
        loops.append(ring)
    for k in 3:
        var st:=SurfaceTool.new()
        st.begin(Mesh.PRIMITIVE_TRIANGLES)
        for i in 24:
            var j:=(i+1)%24
            if k==2:
                for v in [Vector3.ZERO,loops[2][i],loops[2][j]]:st.add_vertex(v)
            else:
                for v in [loops[k][i],loops[k][j],loops[k+1][i],loops[k+1][i],loops[k][j],loops[k+1][j]]:st.add_vertex(v)
        part(st.commit(),Vector3(x,y,z),finish(colors[k],order+k))

func strip(x:float,y:float,z:float,w:float,h:float,hex:String,order:=111)->MeshInstance3D:
    var mesh:=BoxMesh.new()
    mesh.size=Vector3(w,h,.001)
    return part(mesh,Vector3(x,y,z),finish(hex,order))

func legend(words:String,x:float,y:float,size:float,color:String):
    var label:=Label3D.new()
    label.text=words
    label.font_size=40
    label.pixel_size=size/40.
    label.outline_size=0
    label.no_depth_test=true
    label.render_priority=116
    label.modulate=Color(color)
    label.position=Vector3(x,y,.003)
    label.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    add_child(label)

func build():
    name="Field monitor"
    hide()
    var black:=["101417","3c4143","171b1c"]
    shell(.011,-.006,-.007,.339,.228,.018,.061,["14191b","777a73","383e40"],86)
    shell(.011,-.006,-.005,.330,.219,.015,.008,["292f31","515859","252a2e"],89)
    shell(.156,-.006,.002,.042,.216,.012,.024,black,92)
    for i in 19:strip(.155,-.088+i*.009,.002,.030,.003,"303539")
    shell(0.,0.,-.002,.265,.174,.012,.012,["1b2022","5b6060","111415"],95)
    shell(0.,0.,-.001,.253,.161,.009,.006,["0e1011","090b0d","0a1012"],98)
    var panel:=QuadMesh.new()
    panel.size=SCREEN
    feed.shader=preload("res://radar.gdshader")
    feed.render_priority=104
    screen=part(panel,Vector3.ZERO,feed)
    screen.name="Thermal CRT"
    strip(-.111,.092,.001,.031,.004,"f69a44")
    legend("T H E R M A L    /    V I D E O",-.050,.092,.0054,"dedbd0")
    legend("VX – 05",.100,.092,.007,"f1e7d0")
    for x in [-.139,.129]:
        for y in [-.106,.094]:
            shell(x,y,.001,.007,.007,.0034,.002,black,105)
            strip(x,y,.002,.004,.0009,"787b76").rotation.z=.62
    for i in 12:
        strip(-.113+i*.005,-.098,.001,.0025,.012,"0e1214")
    legend("IR",-.043,-.098,.006,"f3a552")
    strip(-.029,-.098,.001,.008,.004,"ff9746")
    legend("BATT",.045,-.098,.0056,"e5e3d6")
    shell(.092,-.098,.001,.066,.016,.004,.004,black,105)
    for i in 5:leds.append(strip(.069+i*.0115,-.098,.002,.0075,.007,"84ffd1"))
    for i in 7:strip(-.14,-.024+i*.008,.002,.008,.003,"111416")
    shell(-.14,.055,.003,.014,.026,.004,.006,["331d12","e4813f","ffad5c"],105)

func toggle():
    raised=not raised and battery>0.

func tick(dt:float,allowed:bool,points:Array[Vector3]):
    if not allowed:raised=false
    if raised:
        battery=maxf(0.,battery-dt)
        if battery<=0.:raised=false
    elif lift<=0.:
        battery=minf(CAPACITY,battery+dt*CAPACITY/RECHARGE)
    lift=move_toward(lift,1. if raised else 0.,dt/(.32 if raised else .23))
    visible=lift>0. and allowed
    if not visible:return
    var u:=smoothstep(0.,1.,lift)
    position=Vector3(.048*(1.-u),-.322*(1.-u),-.222)
    rotation=Vector3(-.32,.19,-.17)*(1.-u)
    screen.visible=raised
    var count:=ceili(battery)
    for i in 5:
        var tint:="30383a" if i>=count else ("ff5943" if count==1 else ("ffb549" if count==2 else "73ffbe"))
        leds[i].material_override=finish(tint,111)
    var spots:=PackedVector3Array(points)
    spots.resize(30)
    feed.set_shader_parameter("sources",spots)
    feed.set_shader_parameter("count",points.size())
