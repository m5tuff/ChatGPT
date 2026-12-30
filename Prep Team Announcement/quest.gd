extends Node3D
const PANELS := preload("res://widescreen.gd")
var portrait_display:=preload("res://portrait_display.gd").new()

const CAPTIONS := preload("res://song_captions.gd")
const SONG = preload("res://anthem.mp3")
var opening := preload("res://opening.gd").new()
var audio := preload("res://soundtrack.gd").new()
var HOME: Vector3
var staff := preload("res://staff.gd").new()
var hunt:=preload("res://hunt.gd").new()
const ITEMS := ["Signal meter","Mute speed","Thermal camera","Wave visibility","Pulse gun"]
const COSTS := [[6],[5,15,32],[9],[4,9,16,24],[18,33,54]]
const SECONDS := [5.,3.,1.,0.]
const RANGES := [1.5,3.,5.,8.,12.]
const REACH := [0.,4.,7.,11.]
const CONE := [0.,19.,30.,43.]
var levels:=[0,0,0,0,0]
var owned:=[false,false,false,false,false]
var shopping := false
var pointer := Vector2(576,324)
var people: Array[Node3D] = []
var laptop: MeshInstance3D
const LAPTOP_SIZE := Vector3(.418,.241,.414)
var outlined: Array[MeshInstance3D] = []
var outline := ShaderMaterial.new()
var focused := ""
const TASKS := ["Approve approval","Align synergies","Move to Thursday","Estimate estimate","Flag as urgent","Close this ticket"]
const TARGETS := [Vector2(0,0),Vector2(.16,.065),Vector2(-.15,-.085),Vector2(-.14,.055),Vector2(.15,-.084),Vector2(0,.046)]
var EYE: Vector3
var SCREEN: Vector3
var REST: Vector3
const ARM := preload("res://player_arm.gd")
const PIN := Vector2(.134,.049)
var moving := false
var removing := false
var chair_hit := false
var held := 0.0
var button: MeshInstance3D
var caption: Label3D
var count_text: Label3D
var arms: Node3D
var click_time := 0.0
var hands: Array[ARM] = []
var old_rotation := Vector3.ZERO
var motion_from := Vector3.ZERO
var motion_to := Vector3.ZERO
var sitting_down := false
var resume_at := 0.0
var laptop_pending := false
const INK := Color("10252d")
const CREAM := Color("f5f4e9")
const MINT := Color("78edbe")
const GOLD := Color("ffcb73")
var seated := true
var finished := false
var started := false
var stage := 0
var remaining := 0.0
var work := 0
var points := 0
var cleared := 0
var pressure := 0.0
var seconds := 0.0
var permit_work := -1

var result := ""
var message := ""
var message_time := 0.0
var ui := Control.new()
var seat := Camera3D.new()
var phones := AudioStreamPlayer.new()
var normal_db:=0.
var source := AudioStreamPlayer3D.new()
var headset := preload("res://Headset.glb").instantiate() as Node3D

@onready var player: CharacterBody3D = $"../Player"

func block(root: Node3D, pos: Vector3, size: Vector3, color: Color, round_part := false) -> MeshInstance3D:
    var obj := MeshInstance3D.new()
    if round_part:
        var ball := SphereMesh.new()
        ball.radial_segments = 12
        ball.rings = 6
        obj.mesh = ball
    else:
        obj.mesh = BoxMesh.new()
    obj.position = pos
    obj.scale = size
    var mat := StandardMaterial3D.new()
    mat.albedo_color = color
    obj.material_override = mat
    root.add_child(obj)
    return obj

func manager(index: int) -> Vector3:
    return people[index].global_position + Vector3.UP*1.02

var staged:=false

func _ready() -> void:
    if not staged:initialize()

func initialize(loader=null) -> void:
    var layer := CanvasLayer.new()
    layer.layer = 3
    add_child(layer)
    layer.add_child(ui)
    ui.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    ui.mouse_filter = Control.MOUSE_FILTER_IGNORE
    var station_origin:Vector3=$"../Office/desk_006".global_position
    HOME = station_origin + Vector3(0,1,-.936)
    SCREEN = station_origin + Vector3(PANELS.SHIFT,1.07,.174)
    EYE = station_origin + Vector3(0,1.22,-.936)
    REST = station_origin + Vector3(-.858,.709,-.344)
    add_child(seat)
    seat.position = EYE
    seat.look_at(SCREEN)
    setup_screen()
    seat.current = true
    seat.near = .035
    var track := SONG.duplicate() as AudioStreamMP3
    track.loop = true
    track.loop_offset = 22.0
    if loader:await loader.step(84.,"Preparing audio")
    audio.prepare(track)
    # Native stream fallback when browser decoding is unavailable.
    phones.playback_type = AudioServer.PLAYBACK_TYPE_STREAM
    source.playback_type = AudioServer.PLAYBACK_TYPE_STREAM
    phones.stream = track
    phones.volume_db = -10
    add_child(phones)
    source.stream = track
    source.attenuation_model = AudioStreamPlayer3D.ATTENUATION_DISABLED
    source.volume_db = -6
    source.panning_strength = 1.6
    source.max_db = -5
    normal_db=source.volume_db
    add_child(source)
    add_child(headset)
    if loader:await loader.step(85.,"Player hands and headset")
    setup_hands()
    # Retain the original contoured desktop as the physics surface.
    var original := $"../Office/desk_006"
    original.hide()
    var station := preload("res://Workstation.glb").instantiate() as Node3D
    add_child(station)
    station.global_position = original.global_position
    station.rotation.y = PI
    laptop = station.get_node("BroadcastLaptop")
    laptop.position=Vector3(-.732,.775652,.361)
    # Relocate the bound notebook and organiser in the joined desktop asset.
    var surface:MeshInstance3D=station.get_node("Station")
    var revised:=ArrayMesh.new()
    for i in surface.mesh.get_surface_count():
        if loader and i%8==0:
            await loader.step(86.+3.*i/surface.mesh.get_surface_count(),"Desk 06  ·  Surface %d / %d"%[i+1,surface.mesh.get_surface_count()])
        var mat:=surface.mesh.surface_get_material(i)
        var arrays:=surface.mesh.surface_get_arrays(i)
        var v:PackedVector3Array=arrays[Mesh.ARRAY_VERTEX]
        var bounds:=AABB(v[0],Vector3.ZERO)
        for point in v:bounds=bounds.expand(point)
        # Drop the old pair of monitors from the joined workstation. Keep
        # shared keyboard and model-car triangles in the mixed surfaces.
        if mat.resource_name in ["mailbox","projectdesk","Ice"]:continue
        if mat.resource_name in ["Rubber","Aluminium","Porcelain steel","Ink"]:
            var idx:PackedInt32Array=arrays[Mesh.ARRAY_INDEX]
            var keep:=PackedInt32Array()
            for k in range(0,idx.size(),3):
                var mid:Vector3=(v[idx[k]]+v[idx[k+1]]+v[idx[k+2]])/3.
                if mid.y>.659 and mid.z<-.06 and absf(mid.x)<.71:continue
                keep.append_array(idx.slice(k,k+3))
            if keep.is_empty():continue
            arrays[Mesh.ARRAY_INDEX]=keep
        var shift:=Vector3.ZERO
        if mat.resource_name=="MI_Plant3":shift=Vector3(-.085,0,-.045)
        if bounds.position.y>.65 and bounds.position.z>.19:
            if bounds.end.x<-.75:shift=Vector3(1.48,0,.034)
            elif bounds.position.x>.70:shift=Vector3(.0,0,-.226)
        for j in v.size():v[j]+=shift
        arrays[Mesh.ARRAY_VERTEX]=v
        for channel in range(Mesh.ARRAY_CUSTOM0,Mesh.ARRAY_CUSTOM3+1):arrays[channel]=null
        revised.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
        revised.surface_set_material(revised.get_surface_count()-1,mat)
    preload("res://finish_pass.gd").apply(revised)
    surface.mesh=revised
    var parts:Dictionary=$"../IndustrialCeiling/Workstations".parts
    # Keep clear of the laptop hinge and the headset landing area.
    for extra in [["Sprout",Vector3(.225,.661,-.021)],["Memo0",Vector3(-.386,.662,.166)]]:
        var accent:=MeshInstance3D.new()
        accent.mesh=parts[extra[0]]
        station.add_child(accent)
        accent.position=extra[1]
        if extra[0]=="Memo0":accent.rotation.x=-PI/2
    station.add_child(portrait_display)
    portrait_display.transform=PANELS.secondary(1,.661)
    portrait_display.setup(parts)
    for key in ["Display","Screenprojectdesk"]:
        var prop:=MeshInstance3D.new()
        prop.mesh=parts[key]
        prop.name=key
        station.add_child(prop)
        prop.position=Vector3(-PANELS.SHIFT,.661,0)
    var furniture := StaticBody3D.new()
    station.add_child(furniture)
    for bounds in [AABB(Vector3(-.826,0,.141),Vector3(.30,.44,.21)),
            AABB(Vector3(.281,0,.059),Vector3(.178,.236,.178)),
            AABB(Vector3(.486,0,-.246),Vector3(.403,.605,.519))]:
        var collider := CollisionShape3D.new()
        var box := BoxShape3D.new()
        box.size = bounds.size
        collider.shape = box
        collider.position = bounds.get_center()
        furniture.add_child(collider)

    if loader:await loader.step(89.,"Planning walking routes")
    await staff.populate(self,$"../Office",loader)
    if loader:await loader.step(97.,"Setting up the opening scene")
    opening.setup(self,layer)
    outline.shader = preload("res://outline.gdshader")
    hunt.setup(self,$"../IndustrialCeiling/Workstations")
    ui.draw.connect(paint)
    Input.mouse_mode = Input.MOUSE_MODE_VISIBLE

func note(text: String) -> void:
    message = text
    message_time = 3.2

func _exit_tree() -> void:
    if audio.mixer: audio.mixer.close()

func playing(room: bool) -> bool:
    if audio.active: return audio.room==room
    return source.playing if room else phones.playing

func playhead() -> float:
    if audio.active: return audio.mixer.position()
    if phones.playing: return phones.get_playback_position()
    if source.playing: return source.get_playback_position()
    return resume_at

func stop_song() -> void:
    resume_at = playhead()
    hunt.stop()
    audio.stop()
    source.stop()
    phones.stop()

func transfer(to_room: bool, pos: Vector3) -> void:
    stop_song()
    if to_room: source.position = pos
    if audio.start(to_room,resume_at):
        audio.update(get_viewport().get_camera_3d(),pos)
    elif to_room:
        source.play(resume_at)
    else:
        phones.play(resume_at)

func advance() -> void:
    stage += 1
    match stage:
        1:
            transfer(false,HOME)
            remaining = INF
        3:
            hunt.start_wave()
            note("A / S / D   Stand up to investigate")

var awaiting_work:=false

func require_work():
    awaiting_work=true
    remaining=quiet_gap()

func mute_laptop() -> void:
    stop_song()
    require_work()
    points += 1
    note("Laptop muted   +1 SP")

func end_shift(text: String) -> void:
    result = text
    finished = true
    stop_song()

func complete_task() -> void:
    if (started and stage==0) or moving or removing or finished or opening.intro() or opening.mode!="":
        return
    if not started:
        started = true
        remaining = 2.4
    click_time = .18
    work += 1
    if seated and awaiting_work:
        awaiting_work=false
        note("Task filed   ·   Back to work")
    refresh_screen()
    pressure = maxf(0,pressure-9)
    if pressure<50: warned=false
    if work >= 24:
        end_shift("Work complete. Nobody asked you to fix the music.")

func near(point: Vector3) -> bool:
    return Vector2(player.position.x-point.x,player.position.z-point.z).length() < 2.08

func buy(index:int):
    var rank:int=levels[index]
    if rank>=COSTS[index].size():
        note("Fully upgraded")
        return
    var price:int=COSTS[index][rank]
    if points<price:
        note("Need %d more SP"%(price-points))
        return
    points-=price
    levels[index]+=1
    owned[index]=true
    if index==4:hunt.armed=true
    note(ITEMS[index]+" equipped")

func request_time() -> void:
    if permit_work < work:
        permit_work = work
        seconds = 55 + work*5
        note("Approved for %ds" % int(seconds))
    else:
        note("Complete another task before renewing")

func equipped() -> bool:
    return hunt.equipped()

func silence() -> void:
    hunt.mute()

func tick_clock(delta: float) -> void:
    if seated or moving or shopping or dialogue or finished or warning_pending: return
    if seconds > 0:
        seconds = maxf(0,seconds-delta)
    else:
        pressure = minf(100,pressure+delta*2)
        if pressure >= 50 and not warned:
            pressure=50
            warning_pending=true
            note("Carina is coming to find you.")
        elif pressure >= 100:
            end_shift("Fired for unauthorised audio research.")

func screen_text(pos: Vector3, text: String, size: int, color: Color) -> Label3D:
    var tag := Label3D.new()
    tag.text = text
    tag.font_size = size
    tag.pixel_size = .001
    tag.outline_size = 0
    tag.modulate = color
    tag.rotation.y = PI
    tag.position = pos
    add_child(tag)
    return tag

func luminous(pos: Vector3, size: Vector3, color: Color) -> MeshInstance3D:
    var part := block(self,pos,size,color)
    var mat := part.material_override as StandardMaterial3D
    mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
    return part

func setup_screen() -> void:
    count_text = screen_text(SCREEN+Vector3(-.233,.176,-.008),"",20,CREAM)
    button = luminous(SCREEN,Vector3(PIN.x*2,PIN.y*2,.003),MINT)
    caption = screen_text(SCREEN,"",24,INK)
    refresh_screen()

func refresh_screen() -> void:
    var p: Vector2 = TARGETS[work%6]
    button.position = SCREEN + Vector3(p.x,p.y,-.006)
    caption.position = button.position + Vector3(0,0,-.004)
    caption.text = TASKS[work%6]
    count_text.text = "%02d / 24" % work

func aims_at(pos: Vector3, bounds: Vector2) -> bool:
    var ray := -seat.global_basis.z
    if ray.z <= .001:
        return false
    var delta := pos-seat.global_position
    var hit := ray*(delta.z/ray.z)-delta
    return absf(hit.x)<=bounds.x and absf(hit.y)<=bounds.y

func away() -> bool:
    return not aims_at(SCREEN,Vector2(.49,.22))

func _physics_process(_dt: float) -> void:
    chair_hit = false
    if seated or moving or finished or not near(HOME):
        return
    var eyes: Camera3D = $"../Player/Eyes"
    var start := eyes.global_position
    var query := PhysicsRayQueryParameters3D.create(start,start-eyes.global_basis.z*2.65,1,[player.get_rid()])
    var hit := get_world_3d().direct_space_state.intersect_ray(query)
    if not hit.is_empty():
        chair_hit = hit.collider.get_parent().name == &"Task_chair_desk_006"

func move_seat(sit: bool, side := 0.0) -> void:
    if moving or removing or stage < 2 or opening.mode!="" or (not sit and stage==2 and not opening.closed):
        return
    moving = true
    sitting_down = sit
    held = 0
    message_time = 0
    player.velocity = Vector3.ZERO
    if sit:
        var eyes: Camera3D = $"../Player/Eyes"
        seat.global_transform = eyes.global_transform
        motion_to = EYE
    else:
        player.position = HOME+Vector3(side*.65,-.99,-.96)
        motion_to = player.position + Vector3.UP*1.66
    motion_from = seat.position
    old_rotation = seat.rotation
    seat.current = true
    var tween := create_tween()
    tween.tween_method(seat_motion,0.0,1.0,.95)
    tween.tween_callback(finish_motion)

func seat_motion(t: float) -> void:
    var mix := smoothstep(0,1,t)
    work_pose(smoothstep(.62,1,t) if sitting_down else 1.0-smoothstep(0,.38,t))
    var lift := smoothstep(.18,.95,t) if sitting_down else smoothstep(.05,.72,t)
    seat.position = motion_from.lerp(motion_to,mix)
    seat.position.y = lerpf(motion_from.y,motion_to.y,lift)-.045*sin(t*PI)
    var end_angles := Basis.looking_at(SCREEN-EYE).get_euler() if sitting_down else Vector3(-.08,0,0)
    seat.rotation = Vector3(lerp_angle(old_rotation.x,end_angles.x,mix)-.15*sin(t*PI),lerp_angle(old_rotation.y,end_angles.y,mix),.022*sin(t*TAU))

func finish_motion() -> void:
    seated = sitting_down
    if seated: warning_pending=false
    work_pose(1.0 if seated else 0.0)
    if not seated:
        opening.stand()
        player.rotation.y = seat.rotation.y
        $"../Player/Eyes".rotation.x = seat.rotation.x
        $"../Player/Eyes".current = true
    moving = false

func setup_hands() -> void:
    # The headset stays under Quest, in office coordinates, even after release.
    headset.name = "DeskHeadset"
    headset.hide()
    arms = Node3D.new()
    arms.name = "PlayerArms"
    add_child(arms)
    for i in 2:
        var wrist := ARM.new()
        arms.add_child(wrist)
        hands.append(wrist)
        wrist.build(i == 1)
    work_pose(1.0)

func work_wrist(i: int) -> Transform3D:
    # Local +Y runs down the fingers and -Z is the palm.
    var side := 2.0*i - 1.0
    var pos := EYE + (Vector3(.157,-.469,.605) if i == 0 else Vector3(-.383,-.463,.632))
    var press := sin(PI*clampf(click_time/.18,0,1))
    pos.y -= press * (.005 if i == 0 else .008)
    var rotation := Basis(Vector3.UP,side*.12) * Basis(Vector3.RIGHT,PI/2) * Basis(Vector3.UP,PI)
    return Transform3D(rotation,pos)

func work_pose(amount: float) -> void:
    arms.visible = amount > 0
    for i in 2:
        var pose := work_wrist(i)
        pose.origin.z -= (1-amount)*.5
        pose.origin.y += .06*sin(PI*amount) - .21*(1-amount)
        hands[i].pose(pose,EYE,Basis(Vector3.UP,PI))

func take_off() -> void:
    if removing or stage != 1 or opening.intro():
        return
    removing = true
    held = 0
    headset.show()
    old_rotation = seat.rotation
    remove_pose(0.0)
    var tween := create_tween()
    tween.tween_method(remove_pose,0.0,1.0,2.65)
    tween.tween_callback(done_removing)

func remove_pose(t: float) -> void:
    var grip := smoothstep(0,.24,t)
    var lift := smoothstep(.24,.54,t)
    var down := smoothstep(.54,.81,t)
    var release := smoothstep(.81,1,t)
    var target := Basis.looking_at(REST-EYE).get_euler()
    # Straighten up before clearing the headband, then follow it to the desk.
    var yaw := lerp_angle(old_rotation.y,target.y,smoothstep(0,.49,t))
    var pitch := lerp_angle(old_rotation.x,0,smoothstep(0,.24,t))
    seat.rotation = Vector3(lerpf(pitch,target.x,smoothstep(.35,.76,t)),yaw,0)
    var heading := Basis(Vector3.UP,yaw)
    var center := EYE + heading*Vector3(0,-.035-.095*lift,.016-.435*lift)
    center.y += .137*sin(PI*lift)
    headset.position = center.lerp(REST,down) + Vector3.UP*(.074*sin(PI*down))
    # Tip the headband down until it rests on the same plane as the ear pads.
    headset.basis = heading * Basis(Vector3.RIGHT,-.41*lift - 1.35*down)
    if t >= .32 and playing(false):
        stop_song()
    for i in 2:
        var side := float(i*2-1)
        var work := work_wrist(i)
        var sweep := grip*(1-release)
        var palm := headset.position + heading * Vector3(.112*side,.011*down,0)
        var fingers := heading * Basis(Vector3.RIGHT,-.78*lift-.84*down) * Basis(Vector3.UP,side*PI/2)
        var grasp := Transform3D(fingers,palm - fingers.y*.077)
        var pose := work.interpolate_with(grasp,sweep)
        # Open out to clear the cups before coming back to the keyboard.
        pose.origin += heading*Vector3(side*.126,.14,.026)*sin(PI*sweep)
        hands[i].pose(pose,EYE,Basis(Vector3.UP,lerp_angle(PI,yaw,sweep)))

func done_removing() -> void:
    remove_pose(1.0)
    headset.position = REST
    headset.show()
    removing = false
    stage = 2
    remaining = 5.
    laptop_pending = true
    opening.begin("look")
    points += 1
    note("Headset removed   +1 SP")

func aimed_device(pos: Vector3, size: Vector3) -> bool:
    var cam: Camera3D = seat if seated else $"../Player/Eyes"
    var start := cam.global_position
    var ray := -cam.global_basis.z
    var box := AABB(pos-size*.5,size)
    var point: Variant = box.intersects_segment(start,start+ray*2.7)
    if point == null:
        return false
    return true

func focus() -> String:
    if dialogue or opening.mode!="" or opening.intro() or (opening.greeting and warning_pending): return ""
    if shopping and not finished:
        return shop_focus()
    if removing or moving or finished:
        return ""
    if seated and stage==1 and away():
        return "headphones"
    if stage==2 and playing(true) and aimed_device(laptop.global_position,LAPTOP_SIZE):
        return "laptop"
    if not seated:
        if stage==3 and remaining<=0 and hunt.aim():return "device"
        if near(manager(1)) and aimed_device(manager(1),Vector3(.65,1.5,.65)):
            return "boss"
        if not warning_pending and near(manager(0)) and aimed_device(manager(0),Vector3(.65,1.5,.65)):
            return "scrum"
        if chair_hit:
            return "chair"
    return ""

var last_focus := ""
var left_down := false
func update_hold(what: String, delta: float) -> void:
    if what != last_focus or not left_down or what=="":
        held = 0
    last_focus = what
    if shopping or what=="boss" or what=="" or not left_down or (what=="device" and not equipped()):
        return
    var duration := .5 if what=="chair" else 2.0
    if what=="scrum":duration=5.
    if what in ["device","laptop"]:duration=SECONDS[levels[1]]
    held = 1. if duration==0 else minf(1,held+delta/duration)
    if held < .99999:
        return
    left_down = false
    held = 0
    match what:
        "headphones": take_off()
        "laptop": opening.begin("close")
        "chair": move_seat(true)
        "device": opening.begin("tap")
        "scrum": request_time()

# Shop actions consume one press, including clicks on the empty panel.
func press_primary(what: String) -> void:
    held = 0
    left_down = false
    if shopping:
        if what=="close":
            shopping = false
            message_time = 0
        elif what.begins_with("buy"):
            buy(int(what.right(1)))
    elif what=="boss":
        shopping = true
        message_time = 0
        pointer = Vector2(576,167)
    elif hunt.can_fire() and what in ["","device"]:
        hunt.fire()
    elif what=="device" and levels[1]==3 and equipped():
        silence()
    elif seated and not removing and not moving and aims_at(button.position,PIN):
        complete_task()
    else:
        left_down = true

func _input(event: InputEvent) -> void:
    if audio.mixer and event is InputEventMouseButton and event.pressed: audio.mixer.unlock()
    if finished:
        if event is InputEventKey and event.pressed and event.keycode == KEY_R:
            if OS.has_feature("web"):
                JavaScriptBridge.eval("window.location.reload()")
            else:
                get_tree().change_scene_to_file("res://launch.tscn")
        return
    if event.is_action_pressed("ui_cancel"):
        hunt.thermal.raised=false
        shopping = false
        Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
        left_down = false
        held = 0
        return
    if opening.mode!="" or opening.greeting: return
    if event is InputEventMouseButton and event.pressed and event.button_index in [MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN] and Input.mouse_mode==Input.MOUSE_MODE_CAPTURED:
        if owned[4] and hunt.available():
            hunt.armed=not hunt.armed
            held=0.
            left_down=false
        return
    if event is InputEventMouseButton and event.button_index==MOUSE_BUTTON_RIGHT and event.pressed and Input.mouse_mode==Input.MOUSE_MODE_CAPTURED:
        hunt.ping()
        return
    if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
        if event.pressed and Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
            Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
            return
        if event.pressed:
            if dialogue: answer_warning(excuse_at_pointer())
            else: press_primary(focus())
        else:
            left_down = false
            held = 0
        return
    if moving or removing or Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
        return
    if shopping or dialogue:
        if event is InputEventMouseMotion:
            pointer = (pointer+event.relative).clamp(Vector2(4,4),Vector2(1148,644))
        return
    if event is InputEventMouseMotion:
        var movement: Vector2 = event.relative * .0024
        if seated:
            seat.rotation.y -= movement.x
            seat.rotation.x = clampf(seat.rotation.x-movement.y,-1.45,1.45)
        else:
            player.rotate_y(-movement.x)
            var eyes: Camera3D = $"../Player/Eyes"
            eyes.rotation.x = clampf(eyes.rotation.x-movement.y,-1.5,1.5)
    if event is InputEventKey and event.pressed and not event.echo:
        if seated and event.physical_keycode in [KEY_A,KEY_S,KEY_D]:
            if stage==2 and not opening.closed:
                note("Close the laptop first")
            elif stage<2:
                note("Look away to remove the headset" if stage==1 else "File a task to start")
            else:
                move_seat(false,1.0 if event.physical_keycode==KEY_A else (-1.0 if event.physical_keycode==KEY_D else 0.0))

func quiet_gap() -> float:
    return randf_range(5.,10.)

func tick_audio(delta: float) -> void:
    if finished or awaiting_work: return
    if opening.mode!="" or opening.greeting: return
    if stage==3 and remaining>0:
        remaining = maxf(0.,remaining-delta)
        if remaining==0:
            hunt.start_wave()
        return
    if started and not removing and (stage==0 or (stage==2 and opening.closed)):
        remaining -= delta
        if remaining <= 0:
            remaining = 0.
            advance()

func _process(delta: float) -> void:
    audio.duck=0.12 if opening.greeting else 1.
    if hunt.voices.is_empty() and source.playing:
        var dist:=get_viewport().get_camera_3d().global_position.distance_to(source.position)
        source.volume_db=normal_db+linear_to_db(audio.duck*audio.gain_at(dist))
    audio.update(get_viewport().get_camera_3d(),source.position)
    if opening.mode!="": opening.cut(delta)
    opening.update_blur()
    update_outline()
    hunt.update(delta)
    ui.queue_redraw()
    if finished:
        return
    if click_time > 0:
        click_time = maxf(0,click_time-delta)
        if seated and not moving and not removing:
            work_pose(1.0)
    message_time -= delta
    tick_audio(delta)
    if opening.greeting and not dialogue:
        var eyes:Camera3D=$"../Player/Eyes"
        var towards:Vector3=people[0].position+Vector3.UP*1.43-eyes.global_position
        var target:=Basis.looking_at(towards).get_euler()
        player.rotation.y=lerp_angle(player.rotation.y,target.y,1.-exp(-delta*3.))
        eyes.rotation.x=lerp_angle(eyes.rotation.x,target.x,1.-exp(-delta*3.))
        return
    if opening.mode!="":return
    if dialogue:
        if opening.greeting: opening.conversation(delta)
        else: turn_to_june(delta)
        return
    if Input.mouse_mode!=Input.MOUSE_MODE_CAPTURED:
        left_down = false
        held = 0
        return
    if not Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT):
        left_down = false
    update_hold(focus(),delta)
    if not seated and not moving and not shopping:
        tick_clock(delta)

func instruction() -> String:
    if finished:
        return result+"   ·   R to restart"
    if Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
        return "Click to take control"
    match focus():
        "chair": return "Hold to sit down"
        "headphones": return "Hold to remove headset"
        "laptop": return "Hold 5s to close laptop"
        "boss": return "Click to browse Axel’s equipment"
        "scrum": return "Hold 5s to request time" if message_time<=0 else message
        "device":
            if hunt.can_fire():return hunt.fire_hint()
            return ("Click to silence " if levels[1]==3 else "Hold %ds to silence "%int(SECONDS[levels[1]]))+str(hunt.selected.label)
    if awaiting_work:
        return "Click the green task to resume work" if seated else "Return to desk 06 and file a task"
    if seated and aims_at(button.position,PIN):
        return "Click to file"
    if message_time > 0:
        return message
    if seated:
        if not started:
            return "Aim at the green task and click"
        if stage==1:
            return "Keep working or look away"
        if stage==2 and playing(true):
            return "Aim at the laptop to close it"
        if stage>=2:
            return "A / S / D   Stand up"
        return ""
    if near(HOME):
        return "Aim at your chair to sit"
    if near(manager(1)) or near(manager(0)):
        return "Aim at the boss to shop" if near(manager(1)) else "Aim at Carina for time"
    if stage==2 and playing(true):
        return "Mute the laptop at your desk"
    if stage>=2 and not playing(true):
        return "Quiet for now   ·   %ds approved" % ceili(seconds)
    if hunt.can_fire():return hunt.fire_hint()
    if stage==3 and near(hunt.closest()):
        return "Aim at the music source"
    if seconds<=0:
        return "Ask Carina for time   ·   %d%% pressure" % int(pressure)
    if owned[0] and stage==3:
        var offset: Vector3 = hunt.closest()-player.position
        var local := player.basis.inverse()*offset
        var arrow := "ahead" if absf(local.x)<-local.z*.35 else ("behind" if local.z>absf(local.x) else ("left" if local.x<0 else "right"))
        return "Follow signal %s   ·   %.1f m" % [arrow,offset.length()]
    return "Follow the music   ·   %ds approved" % ceili(seconds)

func current_lyric() -> String:
    # The stream position follows handoffs, seeking and the 22-second repeat.
    var position_seconds: float
    if finished:
        return ""
    if audio.active: return CAPTIONS.at(playhead())
    if playing(false) and not phones.stream_paused:
        position_seconds = phones.get_playback_position()
    elif playing(true) and not source.stream_paused:
        position_seconds = source.get_playback_position()
    else:
        return ""
    return CAPTIONS.at(position_seconds + AudioServer.get_time_since_last_mix() - output_latency)

var output_latency := AudioServer.get_output_latency()

func draw_lyric() -> void:
    var lyric := current_lyric()
    if lyric.is_empty():
        return
    var font := ThemeDB.fallback_font
    var size := 23
    var extent := font.get_string_size(lyric,HORIZONTAL_ALIGNMENT_LEFT,-1,size)
    var corner := Vector2((ui.size.x-extent.x)*.5,ui.size.y*.75-extent.y*.5).floor()
    card(Rect2(corner-Vector2(16,8),extent+Vector2(32,16)),Color("0a141fde"))
    write(lyric,corner+Vector2.DOWN*font.get_ascent(size),size,Color.WHITE)

func paint() -> void:
    if opening.intro() and (not current_lyric().is_empty() or Input.mouse_mode==Input.MOUSE_MODE_CAPTURED):
        opening.titles()
        return
    if opening.mode!="":
        if opening.mode=="look" and opening.time>1.38 and opening.time<2.86:
            opening.line("What was that?",486,29)
        draw_lyric()
        return
    if opening.greeting and not dialogue:
        draw_lyric()
        return
    if dialogue and opening.greeting:
        if warning_elapsed>=.42:
            opening.line("We are very busy. You need to go back to work.",402,27)
        draw_lyric()
        return
    if moving or removing:
        draw_lyric()
        return
    card(Rect2(824 if stage==3 else 1030,18,307 if stage==3 else 101,50),INK)
    write("%d SP"%points,Vector2(1045,50),18,MINT)
    hunt.draw()
    if dialogue:
        draw_warning()
        draw_lyric()
        return
    if shopping:draw_shop()
    else:draw_lyric()
    var center := pointer if shopping else ui.size*.5
    var text := "" if shopping or hunt.thermal.visible else instruction()
    var font := ThemeDB.fallback_font
    if not finished:
        ui.draw_circle(center,3.8,INK)
        ui.draw_circle(center,2.2,CREAM)
    if held>0:
        ui.draw_arc(center,16,0,TAU,64,INK,5,true)
        ui.draw_arc(center,16,-PI/2,-PI/2+TAU*held,64,MINT,3,true)
    if not text.is_empty():
        var pos := center-Vector2(font.get_string_size(text,HORIZONTAL_ALIGNMENT_LEFT,-1,17).x*.5,27)
        ui.draw_string_outline(font,pos,text,HORIZONTAL_ALIGNMENT_LEFT,-1,17,5,INK)
        ui.draw_string(font,pos,text,HORIZONTAL_ALIGNMENT_LEFT,-1,17,CREAM)

func update_outline() -> void:
    var key := ""
    if not finished and not shopping and not removing and not moving and Input.mouse_mode==Input.MOUSE_MODE_CAPTURED:
        key = focus()
        if seated and not opening.intro() and opening.mode=="" and aims_at(button.position,PIN):
            key = "task"
    if key==focused:
        return
    focused = key
    for part in outlined:
        part.material_overlay = null
    outlined.clear()
    var target: Node3D
    match key:
        "task": target = button
        "scrum": target = people[0]
        "boss": target = people[1]
        "chair": target = $"../Office/Task_chair_desk_006"
        "laptop": target = laptop
        _: return
    if target is MeshInstance3D:
        outlined.append(target)
    for child in target.find_children("*","MeshInstance3D",true,false):
        if child is MeshInstance3D:
            outlined.append(child)
    for part in outlined:
        part.material_overlay = outline

func card(rect: Rect2, color: Color) -> void:
    var style := StyleBoxFlat.new()
    style.bg_color = color
    style.set_corner_radius_all(10)
    ui.draw_style_box(style,rect)

func write(text: String,pos: Vector2,size: int,color: Color) -> void:
    ui.draw_string(ThemeDB.fallback_font,pos,text,HORIZONTAL_ALIGNMENT_LEFT,-1,size,color)

func shop_focus()->String:
    for i in ITEMS.size():
        if Rect2(205,109+i*82,742,73).has_point(pointer):return "buy"+str(i)
    return "close" if Rect2(205,566,742,46).has_point(pointer) else ""

func details(i:int)->String:
    var n:int=levels[i]
    match i:
        0:return "Direction and distance to the closest sound"
        1:return ["5 seconds   →   3 seconds","3 seconds   →   1 second","1 second   →   Instant","Instant on click"][n]
        2:return "Right-click to raise or lower   ·   5s power, 8s recharge"
        3:return "%.1f m   →   %.1f m"%[RANGES[n],RANGES[n+1]] if n<4 else "Visible within 12 m"
        _:return "Scroll to switch   ·   Click to fire   ·   %d m reach"%int(REACH[mini(n+1,3)])

func draw_shop():
    ui.draw_rect(Rect2(0,0,1152,648),Color(0,0,.03,.53))
    card(Rect2(181,27,790,603),INK)
    write("Axel’s equipment desk",Vector2(207,78),29,CREAM)
    write("%d SP"%points,Vector2(824,78),24,MINT)
    var selected:=shop_focus()
    for i in ITEMS.size():
        var y:=109+i*82
        var hot:=selected=="buy"+str(i)
        var rank:int=levels[i]
        var cap:int=COSTS[i].size()
        var done:=rank==cap
        card(Rect2(205,y,742,73),MINT if hot else Color("20404a"))
        write(ITEMS[i],Vector2(225,y+26),19,INK if hot else CREAM)
        write(details(i),Vector2(225,y+50),15,INK if hot else Color("c2d6d7"))
        var base:=1 if i==1 else 0
        for j in cap+base:
            ui.draw_rect(Rect2(662+j*33,y+28,28,9),(INK if hot else MINT) if j<rank+base else Color("477078"))
        var tag:=("Owned" if cap==1 else "MAX") if done else "%d SP"%COSTS[i][rank]
        write(tag,Vector2(846,y+39),18,INK if hot else (MINT if done else GOLD))
    write(message if message_time>0 else "Click a row to purchase the next upgrade.",Vector2(216,549),16,GOLD)
    card(Rect2(205,566,742,46),CREAM if selected=="close" else Color("294c55"))
    write("Return to office",Vector2(511,596),18,INK if selected=="close" else CREAM)

const EXCUSES := [
    "I’m testing the wireless range of my chair.",
    "This is a walking meeting. Attendance is down.",
    "I’m looking for the person who scheduled this song."
]
var used_excuses: Array[int] = []
var warning_pending := false
var dialogue := false
var warning_elapsed := 0.
var warned := false

func begin_warning() -> void:
    dialogue=true
    if not opening.greeting: warned=true
    warning_pending=false
    warning_elapsed=0.
    pointer=Vector2(576,392)
    held=0.
    left_down=false
    player.velocity=Vector3.ZERO

func turn_to_june(delta: float) -> void:
    warning_elapsed+=delta
    var eyes := player.get_node("Eyes") as Camera3D
    var offset := people[0].global_position+Vector3.UP*1.43-eyes.global_position
    var target := Basis.looking_at(offset).get_euler()
    var weight := 1.-exp(-delta*9.)
    player.rotation.y=lerp_angle(player.rotation.y,target.y,weight)
    eyes.rotation.x=lerp_angle(eyes.rotation.x,target.x,weight)

func excuse_rect(i:int) -> Rect2:
    return Rect2(256,409+48*i,640,42)

func excuse_at_pointer() -> int:
    if warning_elapsed<.65: return -1
    for i in 3:
        if excuse_rect(i).has_point(pointer): return i
    return -1

func answer_warning(index:int) -> void:
    if opening.greeting or not dialogue or warning_elapsed<.65: return
    if used_excuses.size()==3:
        if index!=0: return
        note("Carina: No more excuses. Back to work!")
    else:
        if index<0 or index>=3 or index in used_excuses: return
        used_excuses.append(index)
        pressure=0.
        seconds=20.
        warned=false
        note("Carina: Fair enough. You have 20 seconds.")
    dialogue=false
    left_down=false
    held=0.

func draw_warning() -> void:
    if warning_elapsed<.42: return
    var exhausted := used_excuses.size()==3
    card(Rect2(237,328,678,142 if exhausted else 244),INK)
    write("CARINA   /   SCRUM MASTER",Vector2(260,353),15,MINT)
    write("You need to get back to work.",Vector2(260,380),23,CREAM)
    write("No excuses left." if exhausted else "Choose an excuse. Each can only be used once.   %d left" % (3-used_excuses.size()), Vector2(260,401),16,GOLD)
    for i in (1 if exhausted else 3):
        var used := not exhausted and i in used_excuses
        var hover := not used and excuse_at_pointer()==i
        var rect := excuse_rect(i)
        card(rect,MINT if hover else Color("152631" if used else "254456"))
        var line: String = "Understood. Back to work." if exhausted else EXCUSES[i]
        write(line,rect.position+Vector2(13,27),17,Color("98a7af") if used else (INK if hover else CREAM))
        if used: write("USED",rect.position+Vector2(573,27),14,GOLD)
    ui.draw_circle(pointer,5,CREAM)
