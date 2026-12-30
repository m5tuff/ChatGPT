extends Node3D
const PANELS := preload("res://widescreen.gd")
const KIT := preload("res://DeskKit.glb")
const TABLETS := [3,13,18,24,30,37,43,47]
const CAFFEINE := 44
const STAFF := preload("res://staff.gd")
const OVERFLOW := 10
const ARTIST := 37
const REMINDERS := 46
const QUIET := [2,8,17,22,27,32,39,42,50]
const Z := .661
var parts := {}
var plans := {}
var candidates := {}
var dimensions := {}
var total := 0
var rng := RandomNumberGenerator.new()
var layout: Array
var frame: Transform3D

func build(office: Node3D,loader=null) -> void:
    var kit := KIT.instantiate()
    for piece in kit.get_children():
        if piece is MeshInstance3D:
            parts[str(piece.name)] = piece.mesh
    kit.free()
    # Preserve the screen artwork under direct sun.
    for key in ["Screenmailbox","Screenprojectdesk"]:
        var panel:StandardMaterial3D=parts[key].surface_get_material(0)
        panel.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
        panel.emission_enabled=false
        panel.albedo_color=Color("f6f8ff")
    for key in ["Shell","Input","Display","PenMount","Coffee","Books","Journal","List","Organizer"]:
        preload("res://finish_pass.gd").apply(parts[key])
    var dark:=ShaderMaterial.new()
    dark.shader=preload("res://standby.gdshader")
    for key in ["Screenmailbox","Canvas0"]:
        var blank: Mesh = parts[key].duplicate()
        for surface in blank.get_surface_count():
            blank.surface_set_material(surface,dark)
        parts["Off"+key] = blank
    var colors := [Color("adf226"),Color("ff4763"),Color("29def4")]
    for i in colors.size():
        parts["Buzz"+str(i)] = preload("res://cans.gd").make(colors[i])
    if loader:await loader.step(62.,"Building desk accessories")
    var maker:=preload("res://props.gd").new()
    for i in maker.TYPES: parts[maker.TYPES[i]]=maker.make(i)
    parts["Contact"]=contact_mesh()
    preload("res://widescreen.gd").build(parts)
    if loader:await loader.step(63.,"Plants and collectibles")
    for plant in ["Canopy","Sprout"]:
        parts[plant]=preload("res://botany.gd").new().make(plant)
    parts["HiFi"]=preload("res://collectibles.gd").new().make("HiFi")
    parts["CatMug"]=preload("res://collectibles.gd").new().make("CatMug")
    parts["PencilCup"]=pencil_cup()
    parts["Puzzle"]=preload("res://collectibles.gd").new().make("Puzzle")
    parts["Mascot"]=preload("res://collectibles.gd").new().make("Mascot")
    for key in parts:
        dimensions[key]=parts[key].get_aabb().size
    # The tall table includes a centrepiece, so use its slab, not the mesh maximum.
    var table:MeshInstance3D=office.get_node("tall_table")
    var slab:AABB=table.global_transform*table.get_aabb()
    frame=Transform3D.IDENTITY
    var shelf:MeshInstance3D=office.get_node("closed_shelves_014")
    var top:AABB=shelf.global_transform*shelf.get_aabb()
    candidates[-1]=[]
    shared_prop(-1,"Radio",Vector3(top.get_center().x,top.end.y,top.position.z+.15),PI)
    # The second and third boards sit .722 m and 1.282 m above the base.
    for index in 2:
        var unit:MeshInstance3D=office.get_node("open_shelves_%03d"%(index+2))
        var bounds:AABB=unit.global_transform*unit.get_aabb()
        var spot:=bounds.get_center()
        spot.y=bounds.position.y+[1.282,.722][index]
        spot.x+=.43 if index==0 else -.43
        candidates[-3-index]=[]
        shared_prop(-3-index,"HiFi",spot,PI if index==0 else 0.)
    candidates[-2]=[]
    var center:=slab.get_center()
    center.y=slab.position.y+1.132
    # Leave space for the built-in planter and the standing work areas.
    for entry in [["Volume0",-1.13,.07,.07],["Coffee",-.87,.19,.3],
        ["Puzzle",-.48,-.18,.24],["Flask0",.53,-.19,0.],
        ["Coffee",.86,-.1,-.4],["Sprout",1.25,.18,0.],["HiFi",1.23,-.17,PI]]:
        shared_prop(-2,entry[0],center+Vector3(entry[1],0,entry[2]),entry[3])
    var batches := {}
    for desk in office.get_children():
        if not str(desk.name).begins_with("desk") or desk.name == &"desk_006":
            continue
        var id := str(desk.name).to_int()
        desk.hide()
        frame = desk.transform.rotated_local(Vector3.UP,PI)
        layout = []
        rng.seed = 13482 + id*739
        decorate(id)
        for prop in layout:
            if prop[0]=="Lamp":
                var bulb:=OmniLight3D.new()
                bulb.position=frame*prop[1]*Vector3(0,.35,.135)
                bulb.light_color=Color("ffbf76")
                bulb.light_energy=.68
                bulb.omni_range=.93
                bulb.omni_attenuation=1.6
                bulb.distance_fade_enabled=true
                bulb.distance_fade_begin=4.5
                bulb.distance_fade_length=2.
                add_child(bulb)
        add_contacts()
        total+=layout.size()
        candidates[id]=[]
        plans[id] = layout
        for item in layout:
            # Keep expensive meshes in smaller spatial batches for frustum culling.
            var zone := 0
            if item[0] in ["Display","Input","Coffee","List","Organizer","Palm","Satchel","Coupe","Basket","Succulent"]:
                zone = 1+int(id>=21)+int(id>=29)+int(id>=41)+4*int(frame.origin.z>1.)
            var key := str(item[0])+"_"+str(zone)
            if not batches.has(key):
                batches[key] = []
            register_prop(id,item)
            batches[key].append(frame * item[1])
        if loader and plans.size()%5==0:
            await loader.step(63.+plans.size()*.18,"Desks arranged  %d / 50"%plans.size())
    var grouped:=0
    for key in batches:
        if loader and grouped%30==0:
            await loader.step(72.+3.*grouped/batches.size(),"Grouping props  %d / %d"%[grouped,batches.size()])
        grouped+=1
        var batch := MultiMesh.new()
        batch.transform_format = MultiMesh.TRANSFORM_3D
        batch.mesh = parts[key.get_slice("_",0)]
        batch.instance_count = batches[key].size()
        for i in batch.instance_count:
            batch.set_instance_transform(i,batches[key][i])
        var node := MultiMeshInstance3D.new()
        node.name = key
        node.multimesh = batch
        if key.begins_with("Contact") or key.begins_with("Memo") or key.begins_with("Sketch"):
            node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
        add_child(node)

# Local X points right from the chair, positive depth toward the typist.
func put(key: String,x:=0.,depth:=0.,yaw:=0.,height:=Z,pitch:=0.,scale_factor:=1.,roll:=0.) -> void:
    var axes := Basis(Vector3.UP,yaw)*Basis(Vector3.RIGHT,pitch)*Basis(Vector3.BACK,roll)
    layout.append([key,Transform3D(axes.scaled(Vector3.ONE*scale_factor),Vector3(x,height,depth))])

func jitter(r: float) -> float:
    return rng.randf_range(-r,r)

func memo(x:float,h:float,depth:float,i:int) -> void:
    put("Memo"+str(i%6),x,depth,0,h,-.086,1.+jitter(.1),jitter(.05))

func stack(x:float,d:float,count:int) -> void:
    for k in count:
        put("Volume"+str(rng.randi_range(0,5)),x+jitter(.002),d+jitter(.002),jitter(.032),Z+k*.037)

func decorate(id:int) -> void:
    put("Shell",0,0,0,0)
    put("Input",jitter(.009),jitter(.005),jitter(.016))
    var powered := STAFF.ROSTER.has(id)
    var pen := id in TABLETS
    var hand := -1 if id in [3,18,30,43] else 1
    # Preserve the seeded accessory layout after centring the panel.
    if id!=REMINDERS:jitter(.008)
    var display_x := -.286*hand if pen else 0.
    var dual:=not pen and id not in PANELS.SINGLE
    if dual:
        var side:=-1 if id in PANELS.LEFT else 1
        display_x=-PANELS.SHIFT*side
        var mount:=PANELS.secondary(side,Z)
        layout.append(["SideDisplay",mount])
        var art:="SideScreenprojectdesk" if id%3 else "SideScreenmailbox"
        layout.append([art if powered else "SideOffScreenmailbox",mount])
    put("Display",display_x)
    put(("Screenmailbox" if id%3 else "Screenprojectdesk") if powered else "OffScreenmailbox",display_x)
    if pen:
        put("PenMount",.492*hand)
        put("Canvas"+str(TABLETS.find(id)%6) if powered else "OffCanvas0",.492*hand)
    if id==0:
        dress_finn()
        return
    if id>=3:
        var fill:=OmniLight3D.new()
        fill.position=frame*Vector3(.61 if id%3 else -.59,1.59,.316)
        fill.light_color=Color("ffce93")
        fill.light_energy=1.19
        fill.omni_range=1.78
        fill.distance_fade_enabled=true
        fill.distance_fade_begin=2.8
        fill.distance_fade_length=1.7
        add_child(fill)
    if id==CAFFEINE:
        put("Clock",-.528,-.086,0,Z,0,.65)
        pad(-.354,.17)
        put("Sprout",.404,-.025)
        memo(.387,.851,-.157,0)
        # Two stepped walls, spare cans and one fallen soldier.
        for side in [-1,1]:
            for row in 6:
                for tier in (6-row if side==1 else 4-row/2):
                    for col in 2:
                        put("Buzz"+str((tier+row+col)%3),side*(.775+.077*col),-.35+row*.085,-.65+jitter(.4),Z+.146*tier)
            for i in 6:
                put("Buzz"+str(i%3),side*(.47+.086*(i%3)),.135+.095*floorf(i/3.),jitter(.8))
        put("Buzz1",-.82,.403,.25,Z+.034,0,1.,PI/2)
        return
    var occupied := id in [ARTIST,OVERFLOW,REMINDERS]
    var count := 0 if id in QUIET else rng.randi_range(1,5)
    for k in count:
        memo(display_x-.274+k*.076,.85+jitter(.002),-.157,k+id)
    if id%3 == 0:
        put("Basket",.633,.13,0,0)
    if id%4 == 1 or id==OVERFLOW:
        put("Satchel",-.667,.195,jitter(.38),0)
    if id==1:
        dress_nina()
        return
    if id==2:
        dress_shared_desk()
        return
    if not occupied:
        style_desk(id)
        return
    put("Palm",-.86,-.35,0,Z,0,.55)
    put("Organizer",.85,-.31)
    if id==OVERFLOW:
        put("Puzzle",.429,.019,.045,Z,0,.8)
        for i in 3:
            stack(-.886+.197*i,.186,7+i*3)
            stack(.579+.177*i,.083,5+i*4)
        for i in 4:
            put("Coffee",-.908+.134*i,.434,jitter(.42),Z,0,.82)
        for i in 5:
            put("Flask"+str(i),.51+.096*i,.32+jitter(.02))
        for i in 3:
            put("Coupe",.515+.171*i,.469,jitter(.23))
        for i in 6:
            put("Succulent",-.39+.154*i,-.063,jitter(.21),Z,0,1.52)
        for i in 34:
            put("Memo"+str(i%6),jitter(.88),jitter(.1),jitter(.65),Z+.0001*(i+1),-PI/2)
        put("List",-.326,.157,-.15,Z+.004)
        put("Journal",-.16,-.018,PI/2,Z+.003)
    if id in [ARTIST,REMINDERS]:
        stack(-.859,.272,3)
        put("Coffee",-.41,.128)
        put("Flask2",.89,.121)
        put("Cube",.67,.113,0,Z,0,.79)
        put("Pen",.59,.358,.15,Z+.01)
        put("Print",.836,-.07)
    if id==ARTIST:
        put("PencilCup",-.811,.022)
        for k in 21:
            var x := -.874+(k%7)*.29+jitter(.033)
            var d := .066+floorf(k/7.)*.142+jitter(.034)
            if absf(x)<.51: d = .006+floorf(k/7.)*.095
            if absf(x)<.27 and d>.045: continue
            put("Sketch"+str(k%6),x,d,jitter(.37),Z+.00024*(k+1),-PI/2)
        for k in 4:
            put("Sketch"+str(k),-.66+.16*k,-.152,jitter(.06),.858,-.12,.73,jitter(.16))
    if id==REMINDERS:
        put("Mascot",.235,-.028)
        for row in 2:
            for i in 12:
                for edge in 2:
                    memo(-.446+i*.081+jitter(.009),(.857 if edge else 1.275)+jitter(.02)-.036*row,-.15+row*.014+i*.0007,i+edge+row)
        for side_sign in [-1,1]:
            for i in 7:
                memo(side_sign*(.46+jitter(.019)),.89+.056*i,-.118+i*.001,i)
        for i in 99:
            var x := jitter(.946)
            var d := rng.randf_range(-.073,.48)
            if absf(x)<.505: d = jitter(.045)
            put("Memo"+str(i%6),x,d,jitter(.65),Z+.000065*(i+1),-PI/2)

func register_prop(id:int,item:Array):
    var key:String=item[0]
    if key in ["Tray","Shell","Display","Input","Basket","Satchel","PenMount","Palm","Coin"]:return
    if key.begins_with("Side"):return
    if key.begins_with("Screen") or key.begins_with("Canvas") or key.begins_with("Off"):return
    if key.begins_with("Contact") or key.begins_with("Memo") or key.begins_with("Sketch"):return
    # Avoid buried cans. Keep the two outside faces, loose cans, and exposed tops.
    if id==CAFFEINE:
        var local:Vector3=item[1].origin
        if absf(local.x)>.7 and absf(local.x)<.82 and local.z<.1:
            for other in layout:
                if other[0].begins_with("Buzz") and other[1].origin.distance_to(local+Vector3.UP*.146)<.01:return
    var exposed:=true
    if key.begins_with("Volume"):
        for peer in layout:
            if peer[0].begins_with("Volume") and peer[1].origin.distance_to(item[1].origin+Vector3.UP*.037)<.01:
                exposed=false
                break
    var transform3:Transform3D=frame*item[1]
    var box:AABB=transform3*parts[key].get_aabb()
    var label:String={"Coupe":"toy car","Print":"picture frame","Tower":"model building","List":"checklist","Coffee":"coffee mug","Marker":"highlighter"}.get(key,key.to_lower())
    for prefix in ["Volume","Buzz","Flask"]:
        if key.begins_with(prefix):
            label={"Volume":"book","Buzz":"energy drink","Flask":"bottle"}[prefix]
    # Measure along the object's own axes so yaw cannot promote a thin pen.
    var size:Vector3=dimensions[key]*transform3.basis.get_scale().abs()
    var longest:=size[size.max_axis_index()]
    var breadth:=maxf(size.x*size.y,maxf(size.y*size.z,size.x*size.z))
    var grade:="small"
    if longest>=.14 and breadth>=.009:grade="medium"
    if longest>=.22 and breadth>=.025:grade="large"
    candidates[id].append({"exposed":exposed,"dimensions":size,"size_class":grade,"mesh":parts[key],"pose":transform3,"box":box,"label":label,"desk":id})

# Soft grounding under props, shared by every desk in one transparent batch.
func contact_mesh()->Mesh:
    var gradient:=Gradient.new()
    gradient.offsets=PackedFloat32Array([0.,.55,1.])
    gradient.colors=PackedColorArray([Color(0.06,.023,.014,.65),Color(.09,.035,.02,.36),Color(.12,.06,.02,0.)])
    var tex:=GradientTexture2D.new()
    tex.gradient=gradient
    tex.fill=GradientTexture2D.FILL_RADIAL
    tex.fill_from=Vector2(.5,.5)
    tex.fill_to=Vector2(1,.5)
    var mat:=StandardMaterial3D.new()
    mat.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
    mat.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
    mat.albedo_texture=tex
    var plane:=PlaneMesh.new()
    plane.size=Vector2.ONE
    plane.material=mat
    return plane

func add_contacts():
    for item in layout.duplicate():
        var key:String=item[0]
        if key in ["Shell","Satchel","Basket","PenMount"] or key.begins_with("Sketch"):continue
        var b:AABB=item[1]*parts[key].get_aabb()
        if absf(b.position.y-Z)>.025 or b.size.y<.02:continue
        var p:=b.get_center()
        var size:=Vector3(b.size.x*1.65,1,b.size.z*1.65)
        if key=="Palm":size=Vector3(.26,1,.26)
        if key=="SideDisplay":
            size=Vector3(.215,1,.20)
            p=item[1]*Vector3(0,0,-.218)
        if key=="Display":size=Vector3(.43,1,.26)
        if key=="Input":size=Vector3(.63,1,.29);p.x=0.
        if key=="Canopy":size=Vector3(.28,1,.26)
        if key=="Input":
            layout.append(["Contact",Transform3D(Basis.from_scale(Vector3(.317,1,.305)),item[1]*Vector3(.377,.00082,.191))])
        p.y=Z+.00082
        layout.append(["Contact",Transform3D(Basis.from_scale(size),p)])
        if key in ["Display","SideDisplay","Canopy","Books","Flask2","PencilCup","Coffee","Sprout","HiFi","Tower","Print","Organizer"]:
            var drift:=frame.basis.inverse()*Vector3(.046,0,.028)
            var pool:=size*Vector3(1.18,1,1.14)
            layout.append(["Contact",Transform3D(Basis.from_scale(pool),p+drift*.64+Vector3.UP*.0001)])

func dress_finn():
    put("Basket",.633,.13,0,0)
    var bounce:=OmniLight3D.new()
    bounce.name="WindowBounce00"
    bounce.position=frame*Vector3(.69,1.51,.02)
    bounce.light_color=Color("ffcc94")
    bounce.light_energy=.94
    bounce.omni_range=1.86
    bounce.omni_attenuation=1.35
    bounce.distance_fade_enabled=true
    bounce.distance_fade_begin=5.
    bounce.distance_fade_length=2.
    add_child(bounce)
    memo(-.274,.85,-.157,0)
    put("Print",-.705,-.09,.09)
    put("Volume1",-.864,.148,.01,Z,0,1.22)
    put("Volume3",-.868,.149,-.027,Z+.04514,0,1.22)
    put("List",-.591,.36,-.02,Z,0,1.21)
    put("CatMug",-.393,.135,.05,Z,0,1.13)
    put("Sprout",0.,-.022)
    put("Coupe",.391,-.063,.045)
    put("HiFi",.606,-.108,-.075)
    put("Canopy",.844,-.21,.1)
    put("Phone",.603,.354,.016)
    put("Organizer",.835,.339,-.01)

func pencil_cup()->ArrayMesh:
    var kit:=preload("res://collectibles.gd").new()
    kit.surface=SurfaceTool.new()
    kit.surface.begin(Mesh.PRIMITIVE_TRIANGLES)
    var ink:=Color("2a2126")
    var brass:=Color("d89c51")
    kit.turn(Vector3.ZERO,[Vector2(0,0),Vector2(45,0),Vector2(45,6),Vector2(0,6)],[ink,ink,ink],32)
    kit.turn(Vector3.ZERO,[Vector2(45,96),Vector2(45,101),Vector2(41,101),Vector2(41,96)],[ink,brass,ink],32)
    for i in 24:
        var yaw:=Basis(Vector3.UP,TAU*i/24.)
        for direction in [-1,1]:
            var tilt:=yaw*Basis(Vector3.BACK,direction*.38)
            kit.turn(yaw*Vector3(0,51,39),[Vector2(1.35,-51),Vector2(1.35,51)],[ink],5,tilt)
    for i in 6:
        var yaw:=Basis(Vector3.UP,TAU*i/6.)
        var length:=155.+12.*(i%3)
        var shade:=brass if i%2 else ink
        kit.turn(yaw*Vector3(0,6,9),[Vector2(5,0),Vector2(5,length-12),Vector2(5,length-5),Vector2(5,length),Vector2(0,length)],[shade,brass,ink,ink],10,yaw*Basis(Vector3.RIGHT,.29-.04*(i%3)))
    var mat:=StandardMaterial3D.new()
    mat.vertex_color_use_as_albedo=true
    mat.vertex_color_is_srgb=true
    mat.roughness=.38
    kit.surface.set_material(mat)
    kit.surface.index()
    return kit.surface.commit()

func dress_nina():
    var bounce:=OmniLight3D.new()
    bounce.name="WindowBounce01"
    bounce.position=frame*Vector3(.88,1.56,-.075)
    bounce.light_color=Color("ffbf80")
    bounce.light_energy=1.28
    bounce.omni_range=1.98
    bounce.omni_attenuation=1.35
    bounce.distance_fade_enabled=true
    bounce.distance_fade_begin=5.
    bounce.distance_fade_length=2.
    add_child(bounce)
    for i in 3:
        put("Volume3" if i==2 else "Volume2",-.851,.175,.012*(i-1),Z+.037*i)
    put("Duck",-.85,.163,-.17,Z+.112,0,.62)
    put("Contact",-.85,.163,0,Z+.1125,0,.103)
    put("List",-.575,.363,-.026,Z,0,1.19)
    put("Coffee",-.389,.16,.03,Z,0,1.12)
    put("Sprout",-.026,-.023)
    put("Canopy",.85,-.211,-.17,Z,0,1.00)
    put("Puzzle",.614,.139,-.12,Z,0,1.22)
    put("PencilCup",.832,.132,.04)
    put("Journal",.803,.385,.026,Z,0,1.08)

func dress_shared_desk():
    # Keep the centre clear for a visitor, and the two screens powered down.
    put("Books",-.867,-.134,.015,Z,0,1.12)
    put("Coffee",-.675,-.009,.035,Z,0,1.08)
    put("Journal",-.658,.282,-.045,Z,0,1.20)
    put("Pen",-.644,.282,-.138,Z+.0305,0,1.23)
    put("Sprout",.27,-.052,.05,Z,0,1.12)
    put("Tray",.747,.265,0,Z,0,1.33)
    for i in 8:
        put("Memo0",.682,.265,0,Z+.0136+i*.0013,-PI/2,1.07)
    for x in [.786,.832]:
        put("Paperclip",x,.265,-.04,Z+.011,0,1.38)
    var bounce:=OmniLight3D.new()
    bounce.name="WindowBounce02"
    bounce.position=frame*Vector3(.66,1.54,.33)
    bounce.light_color=Color("ffc48a")
    bounce.light_energy=1.48
    bounce.omni_range=2.12
    bounce.omni_attenuation=1.28
    bounce.distance_fade_enabled=true
    bounce.distance_fade_begin=5.
    bounce.distance_fade_length=2.
    add_child(bounce)

# The same props are instanced across stations. Coordinates are in metres,
# viewed from the chair, with positive depth toward the front of the desk.
func pad(x:float,d:float,ink:=0):
    for i in 6:
        put("Memo"+str(ink),x,d,0,Z+.0006+i*.0012,-PI/2)

func valet(x:float,d:float):
    put("Tray",x,d,0,Z,0,1.22)
    for i in 6:
        put("Memo0",x-.06,d,0,Z+.0125+i*.0014,-PI/2)
    for i in 3:
        put("Paperclip",x+.025+.03*i,d,.03*i,Z+.0105,0,1.16)

func notes(x:float,d:float,angle:=0.,closed:=false):
    put("Journal" if closed else "List",x,d,angle,Z,0,1.13)
    if closed:put("Pen",x+.018,d,angle-.12,Z+.029,0,1.15)

func sheet(x:float,d:float,index:int,angle:float):
    put("Sketch"+str(index%6),x,d,angle,Z+.001,-PI/2,1.08)
    put("Pen",x+.074,d,angle-.09,Z+.002)

func pair_of_books(x:float,d:float,tone:int):
    put("Volume"+str(tone),x,d,.012)
    put("Volume"+str((tone+2)%6),x+.002,d,-.025,Z+.037)

func style_desk(id:int):
    match id:
        3:
            put("PencilCup",-.878,.1)
            sheet(-.579,.31,3,-.08)
            pair_of_books(.62,.247,1)
            put("Flask2",.864,.092)
        4:
            put("Print",-.847,.012,.12)
            notes(-.624,.301,-.05,true)
            put("Sprout",-.341,-.007)
            put("Calculator",.625,.277)
            valet(.86,.274)
        5:
            put("Books",-.83,-.06)
            stack(-.762,.25,2)
            put("Sprout",.61,.062)
            put("Clock",.845,.132,-.13,Z,0,.77)
        7:
            stack(-.819,.273,3)
            put("Coupe",-.446,.192,-.36)
            put("Sprout",-.066,-.028)
            put("Coffee",.631,.173)
            notes(.859,.319,-.02)
            put("Canopy",.849,-.165,0,Z,0,.89)
        8:
            put("Canopy",-.858,-.096,0,Z,0,.98)
            valet(.726,.257)
        9:
            put("Canopy",-.874,-.345,.1,Z,0,.77)
            put("Phone",-.638,.275,-.19)
            put("Coffee",-.405,.165)
            put("PencilCup",.632,.063)
            notes(.837,.318,-.06,true)
        11:
            put("Mascot",-.828,.06,.12)
            notes(-.571,.316,.025)
            put("Canopy",.855,-.415,0,Z,0,.77)
            put("Flask4",.717,.101)
        12:
            put("PencilCup",-.854,.083)
            put("Puzzle",-.653,.113,.1)
            notes(-.724,.355,-.03)
            put("Sprout",.071,-.024)
            put("Coffee",.627,.155)
            pair_of_books(.864,.257,2)
        13:
            put("PencilCup",-.902,.035)
            sheet(-.54,.236,1,.08)
            put("Sketch3",-.72,.295,-.19,Z+.002,-PI/2)
            put("Sprout",.879,.053,0,Z,0,1.21)
        14:
            put("Flask2",-.886,.233)
            put("Books",-.836,-.114)
            put("Coffee",-.389,.112)
            put("Phone",-.583,.32,-.05)
            put("Sprout",.025,-.03)
            pad(.219,-.03)
            notes(.654,.316,.025,true)
            put("Apple",.878,.248)
        15:
            put("Print",-.851,.28,.14)
            put("PencilCup",-.649,.078)
            put("Coffee",-.452,.147)
            put("Sprout",.032,-.023)
            valet(.817,.057)
            notes(.806,.348,-.02)
        16:
            put("Clock",-.835,.036,.12,Z,0,.76)
            notes(-.661,.327,-.02)
            put("PencilCup",.632,.099)
            put("Canopy",.849,-.023,0,Z,0,.88)
        17:
            put("Coffee",-.565,.152)
            notes(.778,.222,-.026,true)
        18:
            put("Flask3",-.898,.072)
            notes(-.75,.34,-.03,true)
            for i in 3:put("Pen",-.599+i*.042,.331,.02)
            put("Coffee",-.383,.102)
            put("PencilCup",.643,.057)
            put("Print",.874,-.003,-.12)
            pair_of_books(.804,.321,4)
        19:
            put("Books",-.871,-.124)
            put("Sprout",-.662,.004)
            put("Flask2",-.908,.147)
            valet(-.773,.366)
            put("Coffee",-.404,.135)
            put("Pen",.079,-.027,PI/2)
            pair_of_books(.875,.079,3)
            notes(.634,.299,.025,true)
            put("Phone",.873,.369,.03)
        20:
            pair_of_books(-.885,.278,3)
            put("Bell",-.886,.277,.04,Z+.074,0,.88)
            put("Canopy",-.639,.131,0,Z,0,.62)
            valet(-.414,.236)
            put("Coffee",.623,.177)
            notes(.854,.327,.055)
            put("Sprout",.867,.026)
        21:
            put("Canopy",-.861,-.161)
            put("Print",-.788,.076,.13,Z,0,.74)
            pair_of_books(-.852,.327,1)
            put("Bell",-.589,.113,0,Z,0,.69)
            put("Coffee",-.389,.137)
            put("Sprout",.012,-.032)
            put("Marker",.204,-.035,PI/2)
            put("PencilCup",.634,.075)
            put("Flask2",.872,.068)
            put("Phone",.611,.338)
            notes(.831,.366,.01)
        22:
            put("Canopy",-.869,-.361,0,Z,0,.84)
            valet(-.849,.066)
            put("PencilCup",-.616,.08)
            put("Puzzle",-.418,.102,.11,Z,0,.85)
            put("Phone",-.427,.316,-.19)
            put("Coffee",.638,.09)
            put("Print",.862,-.113,-.07)
            notes(.812,.314,.03,true)
        23:
            put("Coupe",-.829,.201,.36)
            put("Print",-.624,.04,.14)
            put("Sprout",.015,-.028)
            put("PencilCup",.64,.098)
            pair_of_books(.867,.22,1)
        24:
            put("Canopy",-.884,-.124,0,Z,0,.62)
            put("Apple",-.84,.295)
            sheet(-.574,.285,4,-.01)
            put("PencilCup",.652,.131)
            put("Coffee",.866,.271)
            put("Sprout",.876,-.017)
        25:
            put("HiFi",-.866,-.36,0,Z,0,.83)
            pair_of_books(-.835,.242,2)
            put("Coffee",-.46,.164)
            valet(.435,-.016)
            put("Sprout",.655,.083)
            notes(.833,.333,.04,true)
        26:
            stack(-.881,.173,3)
            put("Puzzle",-.636,.155,-.12)
            put("Sprout",-.84,-.077)
            put("Coffee",-.423,.13)
            put("Phone",-.467,.342,-.08)
            put("PencilCup",.625,.064)
            put("Calculator",.854,.11)
            notes(.642,.352,.04)
            notes(.871,.373,.02,true)
        27:
            put("Coffee",-.829,.096)
            notes(-.54,.291,-.045)
            put("Phone",.613,.232,-.13)
            valet(.858,.198)
        28:
            stack(-.845,.225,3)
            put("Bell",-.586,.059)
            notes(-.565,.339,.02)
            put("Coffee",.627,.182)
            put("Canopy",.849,-.419,0,Z,0,.81)
            notes(.85,.366,-.06,true)
        29:
            put("Print",-.86,.032,.18,Z,0,.81)
            put("Flask3",-.724,.075)
            put("Apple",-.859,.277)
            stack(-.55,.091,3)
            notes(-.634,.351,.015)
            put("Coffee",-.356,.083)
            put("Phone",-.408,.305,-.06)
            put("Sprout",.036,-.018)
            put("Marker",.244,-.022,PI/2)
            put("Print",.861,-.06,-.12)
            put("Phone",.608,.214,.06)
            valet(.836,.255)
        30:
            put("PencilCup",-.859,.199)
            put("Coffee",-.425,.147)
            put("Flask3",.596,-.032)
            put("Print",.864,-.067,-.12)
            sheet(.643,.289,1,-.02)
            notes(.896,.309,.015,true)
        31:
            stack(-.851,.241,3)
            put("Stapler",-.64,.181,-1.47)
            put("Coffee",-.381,.103)
            put("Marker",.06,-.014,PI/2)
            valet(.641,.209)
            put("Canopy",.89,.129,.15,Z,0,.68)
        32:
            put("Coffee",-.526,.134,.03,Z,0,1.12)
            put("Print",.769,-.061,-.19)
            notes(.785,.282,.014,true)
        33:
            put("Clock",-.87,.156,.09,Z,0,.67)
            put("Print",-.634,.064,.03,Z,0,.73)
            valet(-.673,.344)
            put("Coffee",-.422,.087)
            put("Sprout",.016,-.024)
            put("Flask2",.638,.13)
            notes(.876,.281,-.06,true)
        34:
            stack(-.861,.076,3)
            put("PencilCup",-.628,.064)
            notes(-.633,.325,.026)
            put("Marker",-.503,.321,-.06)
            put("Coffee",-.374,.116)
            put("Bell",-.18,-.034,0,Z,0,.68)
            put("Sprout",.009,-.017)
            pad(.417,-.018)
            put("Phone",.711,.251,.06)
            put("Canopy",.874,-.42,0,Z,0,.78)
        38:
            put("Print",-.851,.041,.19,Z,0,.87)
            pair_of_books(-.841,.314,1)
            pair_of_books(-.592,.321,2)
            put("Coffee",-.389,.087)
            put("Bell",-.193,-.032,0,Z,0,.69)
            put("Sprout",.011,-.01)
            put("Books",.827,.114)
        35:
            put("Apple",-.55,.217)
            put("Coffee",-.375,.143)
            put("Sprout",.023,-.01)
            put("Books",.863,-.14)
            put("Calculator",.747,.209)
        36:
            notes(-.698,.261,.012,true)
            put("Canopy",.88,-.36,0,Z,0,.8)
            valet(.719,.235)
        39:
            put("Print",-.771,.023,.175)
            put("Coffee",-.522,.079)
            put("Canopy",.781,-.108,.28,Z,0,1.22)
            put("Phone",.585,.226,.03)
        40:
            put("Flask3",-.91,-.064)
            put("Clock",-.71,.012,0,Z,0,.64)
            put("PencilCup",-.923,.142)
            put("Coupe",-.574,.127,.21,Z,0,.75)
            put("Coffee",-.39,.09)
            put("Sprout",.015,-.018)
            put("Marker",.183,-.021,PI/2)
            put("Apple",.627,.09)
            put("Tissues",.849,.064,-.09,Z,0,.84)
            notes(-.62,.378,.02)
            notes(-.882,.396,.01,true)
            put("Phone",-.411,.305,-.12)
            put("Calculator",.622,.332)
            pair_of_books(.874,.365,4)
        41:
            stack(-.752,.279,3)
            put("Puzzle",-.752,.276,.04,Z+.111,0,.94)
            put("Sprout",.006,-.013)
            put("Coffee",.599,.134)
            put("Print",.864,.013,-.156)
            notes(.81,.321,-.05,true)
        42:
            pair_of_books(-.803,.189,1)
            put("Coffee",-.504,.16)
            put("Sprout",.871,.006,0,Z,0,1.27)
            valet(.812,.252)
        43:
            notes(-.641,.292,-.12,true)
            put("Canopy",.698,.104,-.17,Z,0,.66)
            put("Flask2",.918,.102)
        45:
            put("Calculator",-.871,.244)
            notes(-.602,.246,-.05)
            put("Sprout",.018,-.029)
            put("Coffee",.633,.201)
            put("PencilCup",.878,.16)
        47:
            put("PencilCup",-.752,.002)
            sheet(-.685,.291,5,-.05)
            put("Print",.854,.097,-.166)
            pair_of_books(.853,.364,1)
            put("Canopy",.893,-.362,.02,Z,0,.69)
        48:
            put("Tower",-.864,.074,.12,Z,0,.74)
            notes(-.596,.302,-.039,true)
            put("Coffee",.669,.174)
            put("Sprout",.867,.018,.1,Z,0,1.26)
        49:
            put("Books",-.867,-.061)
            put("PencilCup",-.673,.022)
            valet(.666,.12)
            notes(.833,.343,.066,true)
            put("Sprout",.916,.106)
        50:
            put("Clock",-.844,.076,.132,Z,0,.72)
            put("Print",-.622,-.102,.14)
            put("Coffee",.602,.027)
            notes(.808,.315,.026)

func shared_prop(id:int,key:String,base:Vector3,yaw:float):
    var prop:=MeshInstance3D.new()
    prop.mesh=parts[key]
    prop.name="ShelfRadio" if id==-1 else "TallTable"+key
    if id<=-3:prop.name="ShelfSpeaker"+str(-id)
    prop.rotation.y=yaw
    var bounds:AABB=prop.transform*prop.mesh.get_aabb()
    prop.position=base-Vector3(bounds.get_center().x,bounds.position.y,bounds.get_center().z)
    add_child(prop)
    register_prop(id,[key,prop.transform])
    if id<=-3:candidates[id][0].label="speaker"
