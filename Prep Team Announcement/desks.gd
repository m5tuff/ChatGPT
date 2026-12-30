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

func build(office: Node3D) -> void:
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
    parts.Shell.surface_get_material(0).roughness=.425
    var dark := StandardMaterial3D.new()
    dark.albedo_color = Color("101321")
    dark.roughness = .32
    for key in ["Screenmailbox","Canvas0"]:
        var blank: Mesh = parts[key].duplicate()
        for surface in blank.get_surface_count():
            blank.surface_set_material(surface,dark)
        parts["Off"+key] = blank
    var colors := [Color("adf226"),Color("ff4763"),Color("29def4")]
    for i in colors.size():
        parts["Buzz"+str(i)] = preload("res://cans.gd").make(colors[i])
    var maker:=preload("res://props.gd").new()
    for i in maker.TYPES: parts[maker.TYPES[i]]=maker.make(i)
    parts["Contact"]=contact_mesh()
    preload("res://widescreen.gd").build(parts)
    for plant in ["Canopy","Sprout"]:
        parts[plant]=preload("res://botany.gd").new().make(plant)
    parts["HiFi"]=preload("res://collectibles.gd").new().make("HiFi")
    parts["CatMug"]=preload("res://collectibles.gd").new().make("CatMug")
    parts["PencilCup"]=pencil_cup()
    parts["Puzzle"]=preload("res://collectibles.gd").new().make("Puzzle")
    for key in parts:
        dimensions[key]=parts[key].get_aabb().size
    # The tall table includes a centrepiece, so use its slab, not the mesh maximum.
    var table:MeshInstance3D=office.get_node("tall_table")
    var slab:AABB=table.global_transform*table.get_aabb()
    frame=Transform3D.IDENTITY
    candidates[-1]=[]
    var radio:=MeshInstance3D.new()
    radio.name="BreakTableRadio"
    radio.mesh=parts.Radio
    radio.rotation.y=-PI/2
    radio.position=Vector3(slab.position.x+.29,slab.position.y+1.13,slab.get_center().z)
    add_child(radio)
    register_prop(-1,["Radio",radio.transform])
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
    for key in batches:
        var batch := MultiMesh.new()
        batch.transform_format = MultiMesh.TRANSFORM_3D
        batch.mesh = parts[key.get_slice("_",0)]
        batch.instance_count = batches[key].size()
        for i in batch.instance_count:
            batch.set_instance_transform(i,batches[key][i])
        var node := MultiMeshInstance3D.new()
        node.name = key
        node.multimesh = batch
        if key=="Contact" or key.begins_with("Memo") or key.begins_with("Sketch"):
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
    if id==CAFFEINE:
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
    if id in QUIET:
        put(["Coffee","Succulent","Journal","List","Coupe","Flask4","Print","Volume3","Books"][QUIET.find(id)],.856 if id%2 else -.856,-.004+jitter(.033),jitter(.22))
        return
    if not occupied:
        arrange(id,pen)
        return
    put("Palm",-.86,-.35,0,Z,0,.55)
    put("Organizer",.85,-.31)
    if id==OVERFLOW:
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
        for k in 21:
            var x := -.874+(k%7)*.29+jitter(.033)
            var d := .066+floorf(k/7.)*.142+jitter(.034)
            if absf(x)<.51: d = .006+floorf(k/7.)*.095
            if absf(x)<.27 and d>.045: continue
            put("Sketch"+str(k%6),x,d,jitter(.37),Z+.00024*(k+1),-PI/2)
        for k in 4:
            put("Sketch"+str(k),-.66+.16*k,-.152,jitter(.06),.858,-.12,.73,jitter(.16))
    if id==REMINDERS:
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
    if key in ["Tray","Shell","Display","Input","Basket","Satchel","PenMount","Palm","Books","Coin"]:return
    if key.begins_with("Side"):return
    if key.begins_with("Screen") or key.begins_with("Canvas") or key.begins_with("Off"):return
    if key=="Contact" or key.begins_with("Memo") or key.begins_with("Sketch"):return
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

# Keep the keyboard, mouse path and contoured front edge free. Each bay has
# a maximum footprint, with small rotations only on hand-held items.
func arrange(id:int,tablet:bool):
    var side:=1 if (id+floori(id/6.))%2 else -1
    var style:=id%6
    var ink:=rng.randi_range(0,5)
    put("Palm" if style!=4 else "Books",side*.87,-.405,0,Z,0,.43 if style!=4 else 1.)
    put(["Fan","Clock","Clock","Printer","Books","Radio"][style],-side*.862,-.429,.04*side,Z,0,.63)
    put(["Print","Organizer","Tissues","Print","Organizer","Print"][style],side*.858,.005,-side*.035)
    put(["Speaker","Speaker","Tower","Clock","Speaker","Organizer"][style],-side*.86,.019,side*.04,Z,0,.62)
    # A matched writing set, book pile and drink in reach of the left hand.
    var swap:=id%5 in [0,2]
    var book_x:=.874 if swap else -.865
    var writing_x:=-.628 if id%4<2 else .65
    var tools_x:=.65 if writing_x<0 else -.628
    stack(book_x,.316 if swap else .175,2+id%4)
    put("List",writing_x,.346,-.035)
    put("Pen",writing_x+.058,.348,-.10,Z+.025)
    put("Coffee" if style%2 else "Mug",-.393,.132,.08)
    put(["Cube","Duck","Apple","Bell","Coupe","Cube"][style],-.61,.071,.04,Z,0,.78)
    put("Journal",-.865 if swap else .882,.175 if swap else .37,.025)
    put("Calculator" if id%3 else "Phone",tools_x,.367,.035)
    if id%4!=1:put("Flask"+str(ink),.893,.125)
    put(["Coupe","Cube","Coupe","Stapler","Apple","Stapler"][style],.643,.147,.055,Z,0,.91)
    if not tablet:
        put("Succulent",0,-.045,0,Z,0,1.56)
        put("Marker",.209,-.037,PI/2)
    # Bound memo pad and clips, contained on a shallow valet tray.
    put("Tray",-.862,.438)
    for i in 5:put("Memo"+str(ink),-.902,.438,0,Z+.01+i*.001,-PI/2,.84)
    for i in 3:put("Paperclip",-.847+.026*i,.437,.05,Z+.01)
    if id%3!=0:
        put("Phone",-.392,.316,-.06)
    if style in [2,4] and not tablet:
        put("Bell",-.233,-.041,.07,Z,0,.70)

# Soft grounding under props, shared by every desk in one transparent batch.
func contact_mesh()->Mesh:
    var gradient:=Gradient.new()
    gradient.offsets=PackedFloat32Array([0.,.55,1.])
    gradient.colors=PackedColorArray([Color(0.13,.055,.025,.5),Color(.14,.07,.03,.29),Color(.12,.06,.02,0.)])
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
        var size:=Vector3(b.size.x*1.38,1,b.size.z*1.4)
        if key=="Palm":size=Vector3(.26,1,.26)
        if key=="SideDisplay":
            size=Vector3(.215,1,.20)
            p=item[1]*Vector3(0,0,-.218)
        if key=="Display":size=Vector3(.43,1,.26)
        if key=="Input":size=Vector3(.63,1,.29);p.x=0.
        p.y=Z+.00035
        layout.append(["Contact",Transform3D(Basis.from_scale(size),p)])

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
