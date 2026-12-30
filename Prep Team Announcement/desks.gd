extends Node3D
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
var prior := 0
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
    var batches := {}
    for desk in office.get_children():
        if not str(desk.name).begins_with("desk") or desk.name == &"desk_020":
            continue
        var id := str(desk.name).to_int()
        desk.hide()
        frame = desk.transform.rotated_local(Vector3.UP,PI)
        layout = []
        rng.seed = 13482 + id*739
        decorate(id)
        prior+=layout.size()
        enrich(id)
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
        if key.begins_with("Memo") or key.begins_with("Sketch"):
            node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
        add_child(node)

# Local X points right from the chair, positive depth toward the typist.
func put(key: String,x:=0.,depth:=0.,yaw:=0.,height:=Z,pitch:=0.,scale_factor:=1.,roll:=0.) -> void:
    var axes := Basis(Vector3.UP,yaw)*Basis(Vector3.RIGHT,pitch)*Basis(Vector3.BACK,roll)
    layout.append([key,Transform3D(axes.scaled(Vector3.ONE*scale_factor),Vector3(x,height,depth))])

func jitter(r: float) -> float:
    return rng.randf_range(-r,r)

func memo(x:float,h:float,depth:float,i:int) -> void:
    put("Memo"+str(i%6),x,depth,0,h,-.086,1.+jitter(.1),jitter(.27))

func stack(x:float,d:float,count:int) -> void:
    for k in count:
        put("Volume"+str(rng.randi_range(0,5)),x+jitter(.008),d+jitter(.01),jitter(.24),Z+k*.038)

func decorate(id:int) -> void:
    put("Shell",0,0,0,0)
    put("Input",jitter(.019),jitter(.016),jitter(.049))
    var powered := STAFF.ROSTER.has(id)
    var pen := id in TABLETS
    var single := id in [REMINDERS,2,7,9,16,22,25,28,33,38,41,50]
    var hand := -1 if id in [3,18,30,43] else 1
    var shift := jitter(.036) if id!=REMINDERS else 0.
    var display_x := shift if single else shift-.352*hand
    put("Display",display_x)
    put(("Screenmailbox" if id%3 or single else "Screenprojectdesk") if powered else "OffScreenmailbox",display_x)
    if pen:
        put("PenMount",.359*hand)
        put("Canvas"+str(TABLETS.find(id)%6) if powered else "OffCanvas0",.359*hand)
    elif not single:
        put("Display",.352+shift)
        put(("Screenprojectdesk" if id%3 else "Screenmailbox") if powered else "OffScreenmailbox",.352+shift)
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
    var count := 0 if id in QUIET else rng.randi_range(1,8)
    for k in count:
        memo(display_x-.274+k*.076,.85+jitter(.013),-.157,k+id)
    if id%3 == 0:
        put("Basket",.633,.13,0,0)
    if id%4 == 1 or id==OVERFLOW:
        put("Satchel",-.667,.195,jitter(.38),0)
    if id in QUIET:
        put(["Coffee","Succulent","Journal","List","Coupe","Flask4","Print","Volume3","Books"][QUIET.find(id)],.79 if id%2 else -.72,-.16+jitter(.15),jitter(.22))
        return
    var side := 1 if id%2 else -1
    if occupied: side = -1
    put("Palm" if occupied or id%4 else "Books",side*.865,-.33,jitter(.14),Z,0,.81)
    if id%3 or occupied:
        put("Organizer" if id%3==1 else "Books",-side*.862,-.304,jitter(.16))
    if id%5 or occupied:
        put("Print" if id%3 else "Books",side*.836,-.041,jitter(.18))
    var slots := [[-.369,.153],[-.614,.147],[-.855,.128],[-.855,.414],[.855,.413],[.849,-.023],[.598,.381]]
    var options := ["Coffee","Coupe","Journal","List","Succulent","Flask"+str(id%6),"Stack"]
    var amount := 0 if id==OVERFLOW else 7 if occupied else rng.randi_range(2,7)
    for k in amount:
        var slot: Array = slots.pop_at(rng.randi_range(0,slots.size()-1))
        var item: String = options.pop_at(rng.randi_range(0,options.size()-1))
        var x: float = slot[0]+jitter(.009)
        var d: float = slot[1]+jitter(.01)
        if item=="Stack":
            stack(x,d,12 if id==OVERFLOW else rng.randi_range(2,5))
        else:
            put(item,x,d,jitter(.27),Z,0,2.1 if item=="Succulent" else .89)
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
            put("Succulent",-.39+.154*i,-.109,jitter(.21),Z,0,1.52)
        for i in 34:
            put("Memo"+str(i%6),jitter(.88),jitter(.1),jitter(.65),Z+.0001*(i+1),-PI/2)
        put("List",-.326,.157,-.15,Z+.004)
        put("Journal",-.16,-.018,PI/2,Z+.003)
    if id==ARTIST:
        for k in 21:
            var x := -.874+(k%7)*.29+jitter(.033)
            var d := .066+floorf(k/7.)*.142+jitter(.034)
            if absf(x)<.51: d = -.04+floorf(k/7.)*.095
            if absf(x)<.27 and d>.045: continue
            put("Sketch"+str(k%6),x,d,jitter(.37),Z+.00024*(k+1),-PI/2)
        for k in 4:
            put("Sketch"+str(k),-.66+.16*k,-.152,jitter(.06),.858,-.12,.73,jitter(.16))
    if id==REMINDERS:
        for row in 2:
            for i in 12:
                for edge in 2:
                    memo(-.345+i*.062+jitter(.009),(.857 if edge else 1.275)+jitter(.02)-.036*row,-.15+row*.014+i*.0007,i+edge+row)
        for side_sign in [-1,1]:
            for i in 7:
                memo(side_sign*(.326+jitter(.019)),.89+.056*i,-.118+i*.001,i)
        for i in 99:
            var x := jitter(.946)
            var d := rng.randf_range(-.073,.48)
            if absf(x)<.505: d = jitter(.045)
            put("Memo"+str(i%6),x,d,jitter(.65),Z+.000065*(i+1),-PI/2)

func register_prop(id:int,item:Array):
    var key:String=item[0]
    if key in ["Shell","Display","Input","Basket","Satchel","PenMount","Palm","Books","Coin"]:return
    if key.begins_with("Screen") or key.begins_with("Canvas") or key.begins_with("Off"):return
    if key.begins_with("Memo") or key.begins_with("Sketch"):return
    # Avoid buried cans. Keep the two outside faces, loose cans, and exposed tops.
    if id==CAFFEINE:
        var local:Vector3=item[1].origin
        if absf(local.x)>.7 and absf(local.x)<.82 and local.z<.1:
            for other in layout:
                if other[0].begins_with("Buzz") and other[1].origin.distance_to(local+Vector3.UP*.146)<.01:return
    var transform3:Transform3D=frame*item[1]
    var box:AABB=transform3*parts[key].get_aabb()
    var label:String={"Coupe":"toy car","Print":"picture frame","Tower":"model building","List":"checklist","Coffee":"coffee mug","Marker":"highlighter"}.get(key,key.to_lower())
    for prefix in ["Volume","Buzz","Flask"]:
        if key.begins_with(prefix):
            label={"Volume":"book","Buzz":"energy drink","Flask":"bottle"}[prefix]
    candidates[id].append({"mesh":parts[key],"pose":transform3,"box":box,"label":label,"desk":id})

func footprint(item:Array) -> Rect2:
    var box:AABB=item[1]*parts[item[0]].get_aabb()
    return Rect2(box.position.x,box.position.z,box.size.x,box.size.z).grow(.006)

func enrich(id:int):
    if id in [OVERFLOW,REMINDERS,CAFFEINE]:return
    var used:Array[Rect2]=[Rect2(-.52,.265,1.04,.4)]
    for item in layout:
        if item[0] in ["Shell","Basket","Satchel"] or item[1].origin.y>Z+.15:continue
        used.append(footprint(item))
    var choices:=["Clock","Radio","Speaker","Printer","Fan","Tissues","Cube","Bell","Tower","Duck","Phone","Calculator","Stapler","Apple","Mug","Succulent","Volume"+str(id%6),"Flask"+str(id%6),"Coupe","Coffee","Journal","List"]
    for k in range(choices.size()-1,0,-1):
        var j:=rng.randi_range(0,k)
        var swap=choices[k]
        choices[k]=choices[j]
        choices[j]=swap
    choices.resize(16)
    for k in 8: choices.append(["Paperclip","Apple","Pen","Memo","Cube","Pen","Volume","Memo"][k])
    if id not in QUIET:
        for k in 18: choices.append(["Pen","Memo","Paperclip","Marker","Coin","Coin"][k%6])
    var room:=Rect2(-.987,-.51,1.974,1.025)
    var added:=0
    for name_key in choices:
        if id in QUIET and added>=4:break
        var key:String=name_key
        if key=="Volume":key+=str(rng.randi_range(0,5))
        if key=="Memo":key+=str(rng.randi_range(0,5))
        var scale_factor:float=rng.randf_range(.66,.95)
        if key=="Paperclip":scale_factor=1.42
        if key=="Succulent":scale_factor=1.5
        if key in ["Pen","Coin","Marker"]:scale_factor=1.
        for attempt in 34:
            var x:=jitter(.96)
            var d:=jitter(.5)
            if absf(x)<.68 and d<-.15:continue
            var yaw:=jitter(.44) if key in ["Clock","Speaker","Radio","Printer","Calculator","Phone"] else jitter(PI)
            put(key,x,d,yaw,Z+.0006,-PI/2 if key.begins_with("Memo") else 0.,scale_factor)
            var area:=footprint(layout.back())
            var fits:=room.encloses(area)
            for other in used:
                if area.intersects(other):
                    fits=false
                    break
            if fits:
                if key.begins_with("Volume"):
                    for level in rng.randi_range(1,3):
                        put("Volume"+str(rng.randi_range(0,5)),x,d,yaw+jitter(.035),Z+.0006+(level+1)*.038*scale_factor,0,scale_factor)
                used.append(area)
                added+=1
                break
            layout.pop_back()
