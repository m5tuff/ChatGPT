extends Node3D

const CAPTIONS := preload("res://song_captions.gd")
const SONG = preload("res://anthem.mp3")
var opening := preload("res://opening.gd").new()
var audio := preload("res://soundtrack.gd").new()
const HOME := Vector3(0.52,1,11.54)
var staff := preload("res://staff.gd").new()
const NAMES := ["conference speaker","paperclip","coffee mug","alarm clock","stapler","pocket radio","calculator","desk fan","tissue box","singing paper tray",
    "toy car","leather planner","water bottle","spiral checklist","book collection","pencil organizer","succulent","budget handbook","picture frame",
    "puzzle cube","desk bell","smartphone","rubber duck","apple","miniature headquarters"]
const ITEMS := ["Signal meter","Precision screwdriver","Acoustic blanket"]
const PRICES := [6,12,21]
const DESCRIPTIONS := ["Direction and range to the active object","Opens locked electronics","Wraps objects that refuse to stop"]
const NEED := [-1,-1,-1,-1,-1,-1,1,1,-1,1,1,-1,1,2,2,1,2,2,1,1,2,1,2,2,2]
var sources: Array[Vector3] = []
var owned := [false,false,false]
var shopping := false
var pointer := Vector2(576,324)
var people: Array[Node3D] = []
var laptop: MeshInstance3D
const LAPTOP_SIZE := Vector3(.418,.241,.414)
var outlined: Array[MeshInstance3D] = []
var outline := ShaderMaterial.new()
var focused := ""
var dims: Array[Vector3] = []
const TASKS := ["Approve approval","Align synergies","Move to Thursday","Estimate estimate","Flag as urgent","Close this ticket"]
const TARGETS := [Vector2(0,0),Vector2(.16,.065),Vector2(-.15,-.085),Vector2(-.14,.055),Vector2(.15,-.084),Vector2(0,.046)]
const EYE := Vector3(.519,1.22,11.54)
const SCREEN := Vector3(.162,1.07,12.65)
const REST := Vector3(1.097,.709,12.131)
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

var devices: Array[Node3D] = []
var leds: Array[MeshInstance3D] = []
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

func _ready() -> void:
    var layer := CanvasLayer.new()
    layer.layer = 3
    add_child(layer)
    layer.add_child(ui)
    ui.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    ui.mouse_filter = Control.MOUSE_FILTER_IGNORE
    ui.draw.connect(paint)
    add_child(seat)
    seat.position = EYE
    seat.look_at(SCREEN)
    setup_screen()
    seat.current = true
    seat.near = .035
    var track := SONG.duplicate() as AudioStreamMP3
    track.loop = true
    track.loop_offset = 22.0
    audio.prepare(track)
    # Native stream fallback when browser decoding is unavailable.
    phones.playback_type = AudioServer.PLAYBACK_TYPE_STREAM
    source.playback_type = AudioServer.PLAYBACK_TYPE_STREAM
    phones.stream = track
    phones.volume_db = -10
    add_child(phones)
    source.stream = track
    source.unit_size = 3.2
    source.volume_db = -6
    source.panning_strength = 1.6
    source.max_db = -5
    normal_db=source.volume_db
    add_child(source)
    add_child(headset)
    setup_hands()
    # Retain the original contoured desktop as the physics surface.
    var original := $"../Office/desk_020"
    original.hide()
    var station := preload("res://Workstation.glb").instantiate() as Node3D
    add_child(station)
    station.global_position = original.global_position
    station.rotation.y = PI
    laptop = station.get_node("BroadcastLaptop")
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

    staff.populate(self,$"../Office")
    opening.setup(self,layer)
    outline.shader = preload("res://outline.gdshader")
    build_sources()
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
            transfer(true,sources[0])
            note("A / S / D   Stand up to investigate")

func mute_laptop() -> void:
    stop_song()
    remaining = quiet_gap()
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
    refresh_screen()
    pressure = maxf(0,pressure-9)
    if pressure<50: warned=false
    if work >= 24:
        end_shift("Work complete. Nobody asked you to fix the music.")

func near(point: Vector3) -> bool:
    return Vector2(player.position.x-point.x,player.position.z-point.z).length() < 2.08

func buy(index: int) -> void:
    if owned[index]:
        note("Already issued")
    elif points < PRICES[index]:
        note("Need %d more SP" % (PRICES[index]-points))
    else:
        points -= PRICES[index]
        owned[index] = true
        note(ITEMS[index]+" issued")

func request_time() -> void:
    if permit_work < work:
        permit_work = work
        seconds = 55 + work*5
        note("Approved for %ds" % int(seconds))
    else:
        note("Complete another task before renewing")

func equipped() -> bool:
    return NEED[cleared] < 0 or owned[NEED[cleared]]

func silence() -> void:
    if stage!=3 or finished or remaining>0 or not equipped() or not near(sources[cleared]):
        return
    if NEED[cleared]==2:
        block(devices[cleared],Vector3(0,.14,0),Vector3(.4,.28,.32),Color("bd683b"))
        for k in [-1,1]:
            block(devices[cleared],Vector3(k*.12,.285,0),Vector3(.043,.012,.33),GOLD)
    stop_song()
    leds[cleared].hide()
    points += 3
    cleared += 1
    if cleared == sources.size():
        end_shift("Silence achieved. All 25 sources contained.")
    else:
        remaining = quiet_gap()
        note("+3 SP   ·   %d of %d quiet" % [cleared,sources.size()])

func tick_clock(delta: float) -> void:
    if seated or moving or shopping or dialogue or finished or warning_pending: return
    if seconds > 0:
        seconds = maxf(0,seconds-delta)
    else:
        pressure = minf(100,pressure+delta*2)
        if pressure >= 50 and not warned:
            pressure=50
            warning_pending=true
            note("June is coming to find you.")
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
    return not aims_at(Vector3(.519,1.07,12.65),Vector2(.72,.22))

func _physics_process(_dt: float) -> void:
    chair_hit = false
    if seated or moving or finished or not near(HOME):
        return
    var eyes: Camera3D = $"../Player/Eyes"
    var start := eyes.global_position
    var query := PhysicsRayQueryParameters3D.create(start,start-eyes.global_basis.z*2.65,1,[player.get_rid()])
    var hit := get_world_3d().direct_space_state.intersect_ray(query)
    if not hit.is_empty():
        chair_hit = hit.collider.get_parent().name == &"Task_chair_desk_020"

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
        player.position = Vector3(.52+side*.65,.01,10.58)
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
    var pos := Vector3(.676,.751,12.145) if i == 0 else Vector3(.136,.757,12.172)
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
        if near(manager(1)) and aimed_device(manager(1),Vector3(.65,1.5,.65)):
            return "boss"
        if not warning_pending and near(manager(0)) and aimed_device(manager(0),Vector3(.65,1.5,.65)):
            return "scrum"
        if chair_hit:
            return "chair"
        if stage==3 and remaining<=0 and cleared<sources.size() and near(sources[cleared]) and aimed_device(sources[cleared]+Vector3.UP*dims[cleared].y*.5,dims[cleared]):
            return "device"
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
    if what=="scrum":
        duration = 5.0
    held = minf(1,held+delta/duration)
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
    elif seated and not removing and not moving and aims_at(button.position,PIN):
        complete_task()
    else:
        left_down = true

func _input(event: InputEvent) -> void:
    if audio.mixer and event is InputEventMouseButton and event.pressed: audio.mixer.unlock()
    if finished:
        if event is InputEventKey and event.pressed and event.keycode == KEY_R:
            get_tree().reload_current_scene()
        return
    if event.is_action_pressed("ui_cancel"):
        shopping = false
        Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
        left_down = false
        held = 0
        return
    if opening.mode!="" or opening.greeting: return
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
    if finished: return
    if opening.mode!="" or opening.greeting: return
    if stage==3 and remaining>0:
        remaining = maxf(0.,remaining-delta)
        if remaining==0:
            transfer(true,sources[cleared])
        return
    if started and not removing and (stage==0 or (stage==2 and opening.closed)):
        remaining -= delta
        if remaining <= 0:
            remaining = 0.
            advance()

func _process(delta: float) -> void:
    audio.duck=0.12 if opening.greeting else 1.
    source.volume_db=-20. if opening.greeting else normal_db
    audio.update(get_viewport().get_camera_3d(),source.position)
    if opening.mode!="": opening.cut(delta)
    opening.update_blur()
    update_outline()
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
    for i in sources.size():
        leds[i].visible = stage==3 and remaining<=0 and i==cleared and sin(Time.get_ticks_msec()*.008)>0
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
        "laptop": return "Hold to close laptop"
        "boss": return "Click to browse equipment"
        "scrum": return "Hold 5s to request time" if message_time<=0 else message
        "device":
            if not equipped():
                return "Need "+str(ITEMS[NEED[cleared]])+" from the boss"
            return "Hold to silence "+str(NAMES[cleared])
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
        return "Aim at the boss to shop" if near(manager(1)) else "Aim at the Scrum Master for time"
    if stage==2 and playing(true):
        return "Mute the laptop at your desk"
    if stage>=2 and not playing(true):
        return "Quiet for now   ·   %ds approved" % ceili(seconds)
    if stage==3 and near(sources[cleared]):
        return "Aim at the music source"
    if seconds<=0:
        return "Ask the Scrum Master for time   ·   %d%% pressure" % int(pressure)
    if owned[0] and stage==3:
        var offset: Vector3 = sources[cleared]-player.position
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
    card(Rect2(967,18,164,50),INK)
    write("%d SP   ·   %d/%d" % [points,cleared,sources.size()],Vector2(984,50),19,MINT)
    if dialogue:
        draw_warning()
        draw_lyric()
        return
    if shopping:
        draw_shop()
    draw_lyric()
    var center := pointer if shopping else ui.size*.5
    var text := "" if shopping else instruction()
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
        "chair": target = $"../Office/Task_chair_desk_020"
        "device": target = devices[cleared]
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

func shop_focus() -> String:
    for i in 3:
        if Rect2(286,196+i*83,580,74).has_point(pointer):
            return "buy"+str(i)
    return "close" if Rect2(286,481,580,47).has_point(pointer) else ""

func draw_shop() -> void:
    ui.draw_rect(Rect2(0,0,1152,648),Color(0,0,.03,.44))
    card(Rect2(260,100,632,452),INK)
    write("Equipment desk",Vector2(287,148),30,CREAM)
    write("%d SP" % points,Vector2(765,147),24,MINT)
    write("Click an item to purchase",Vector2(288,177),16,CREAM)
    var selected := shop_focus()
    for i in 3:
        var y := 196+i*83
        var hover := selected=="buy"+str(i)
        card(Rect2(286,y,580,74),MINT if hover else Color("20404a"))
        write(ITEMS[i],Vector2(306,y+30),20,INK if hover else CREAM)
        write(DESCRIPTIONS[i],Vector2(306,y+55),15,INK if hover else Color("b0c9cc"))
        var price := "Owned" if owned[i] else "%d SP" % PRICES[i]
        write(price,Vector2(763,y+44),18,INK if hover else GOLD)
    if message_time>0:
        write(message,Vector2(300,465),17,GOLD)
    card(Rect2(286,481,580,47),CREAM if selected=="close" else Color("294c55"))
    write("Click to return to office",Vector2(472,512),17,INK if selected=="close" else CREAM)

func build_sources() -> void:
    var desks := [0,1,3,4,5,6,7,9,11,12,13,14,15,16,18,19,21,23,24,25,26,28,29,30,31,33,34,35,36,38,40,41,43,45,47,48,49]
    desks.shuffle()
    for i in NAMES.size():
        var yaw := 0.
        var base := Vector3(6.7,1.35,11)
        if i==3:
            base = Vector3(-2.2,.795,-11.55)
        elif i==9:
            base = Vector3(15.92,.925,9.8)
        elif i!=0:
            var id: int = desks.pop_back()
            var desk := $"../Office".get_node("desk" if id==0 else "desk_%03d" % id) as Node3D
            base = desk.to_global(Vector3(-.78,.661,-.178))
            yaw = desk.rotation.y+PI
        sources.append(base)
        var obj := Node3D.new()
        add_child(obj)
        devices.append(obj)
        obj.position = base
        obj.rotation.y = yaw
        var size := Vector3(.3,.26,.25)
        var red := Color("bd4332")
        var metal := Color("c4d2da")
        match i:
            0,5:
                block(obj,Vector3(0,.117,0),Vector3(.32,.23,.17),INK if i==0 else red)
                for side in [-1,1]:
                    block(obj,Vector3(0,.12,.087*side),Vector3(.17,.17,.019),Color("354957"),true)
                    block(obj,Vector3(0,.12,.1*side),Vector3(.09,.09,.014),INK,true)
                if i==5:
                    block(obj,Vector3(.11,.34,0),Vector3(.009,.23,.009),metal).rotation.z = -.24
            1:
                size = Vector3(.18,.115,.16)
                for k in 3:
                    block(obj,Vector3(-.004+k*.008,.004,.005*k),Vector3(.003,.004,.038-.007*k),GOLD)
                for side in [-1,1]:
                    for j in 9:
                        var a: float = j*PI/8
                        var r: float = .008 if side<0 else .004
                        block(obj,Vector3(.004+r*cos(a),.004,side*(.014+r*sin(a))),Vector3(.004,.004,.004),GOLD,true)
            2:
                for j in 20:
                    var a: float = j*TAU/20
                    block(obj,Vector3(.05*cos(a),.065,.05*sin(a)),Vector3(.014,.13,.021),GOLD).rotation.y = -a
                block(obj,Vector3(0,.115,0),Vector3(.098,.006,.098),Color("38221b"),true)
                for j in 11:
                    var a: float = j*PI/10
                    block(obj,Vector3(.05+.044*sin(a),.065+.04*cos(a),0),Vector3(.02,.02,.02),GOLD,true)
            3:
                block(obj,Vector3(0,.087,0),Vector3(.26,.17,.12),red)
                for side in [-1,1]:
                    block(obj,Vector3(0,.09,.062*side),Vector3(.225,.11,.008),INK)
                    for j in 4:
                        block(obj,Vector3(-.075+j*.05,.09,.07*side),Vector3(.013,.06,.008),GOLD)
            4:
                block(obj,Vector3(0,.012,0),Vector3(.17,.024,.056),INK)
                block(obj,Vector3(.065,.039,0),Vector3(.034,.065,.05),metal)
                block(obj,Vector3(0,.067,0),Vector3(.18,.038,.06),red).rotation.z = -.12
            6:
                block(obj,Vector3(0,.014,0),Vector3(.123,.028,.184),INK)
                block(obj,Vector3(0,.03,.063),Vector3(.104,.006,.035),MINT)
                for k in 16:
                    block(obj,Vector3(-.042+(k%4)*.028,.034,-.068+floori(k/4.0)*.029),Vector3(.021,.012,.021),GOLD if k==3 else CREAM)
            7:
                block(obj,Vector3(0,.013,0),Vector3(.18,.026,.13),INK)
                block(obj,Vector3(0,.114,0),Vector3(.03,.213,.03),metal)
                for k in 30:
                    var a: float = k*TAU/30
                    block(obj,Vector3(.114*cos(a),.21+.114*sin(a),0),Vector3(.029,.013,.046),INK).rotation.z = a+PI/2
                for k in 3:
                    var a: float = k*TAU/3
                    block(obj,Vector3(.051*cos(a),.21+.051*sin(a),-.02),Vector3(.107,.052,.022),MINT,true).rotation.z = a
            8:
                block(obj,Vector3(0,.06,0),Vector3(.22,.12,.14),Color("497f89"))
                block(obj,Vector3(.01,.152,0),Vector3(.093,.108,.015),CREAM).rotation.z = .29
            9:
                block(obj,Vector3(0,.091,0),Vector3(.34,.18,.24),INK)
                block(obj,Vector3(0,.196,0),Vector3(.31,.03,.21),CREAM)
                block(obj,Vector3(0,.11,.14),Vector3(.23,.012,.116),CREAM)
            10,11,12,13,14,15,16,17,18:
                var keys := ["Coupe","Journal","Flask4","List","Books","Organizer","Succulent","Volume1","Print"]
                var part := MeshInstance3D.new()
                part.mesh = $"../IndustrialCeiling/Workstations".parts[keys[i-10]]
                obj.add_child(part)
                var factor := 2.35 if i==16 else .82
                part.scale = Vector3.ONE*factor
                var bounds := part.get_aabb()
                part.position = -bounds.get_center()*factor
                part.position.y = -bounds.position.y*factor
                size = (bounds.size*factor).max(Vector3(.15,.09,.15))
            19: # Puzzle cube
                size = Vector3(.135,.135,.135)
                var colors := [GOLD,red,CREAM,MINT,Color("487add"),Color("fc892b")]
                block(obj,Vector3(0,.067,0),Vector3.ONE*.126,INK)
                for side in 6:
                    var face := Basis(Vector3.UP,side*PI/2) if side<4 else Basis(Vector3.RIGHT,PI/2 if side==4 else -PI/2)
                    for k in 9:
                        var tile := face*Vector3((k%3-1)*.042,(floori(k/3.)-1)*.042,.064)
                        block(obj,Vector3.UP*.067+tile,Vector3(.037,.037,.003),colors.pick_random()).basis = face.scaled_local(Vector3(.037,.037,.003))
            20: # Desk bell
                size = Vector3(.154,.121,.154)
                block(obj,Vector3.UP*.018,Vector3(.153,.036,.153),INK,true)
                block(obj,Vector3.UP*.055,Vector3(.136,.09,.136),metal,true)
                block(obj,Vector3.UP*.106,Vector3(.012,.025,.012),INK)
                block(obj,Vector3.UP*.121,Vector3(.04,.014,.04),GOLD,true)
            21: # Smartphone
                size = Vector3(.135,.08,.166)
                block(obj,Vector3.UP*.008,Vector3(.083,.016,.16),INK)
                block(obj,Vector3.UP*.017,Vector3(.076,.003,.149),Color("3966aa"))
                for k in 4:
                    block(obj,Vector3(0,.02,-.042+.025*k),Vector3(.062,.002,.017),MINT if k==2 else CREAM)
            22: # Rubber duck
                size = Vector3(.151,.15,.149)
                block(obj,Vector3.UP*.051,Vector3(.128,.103,.15),GOLD,true)
                block(obj,Vector3(0,.109,.032),Vector3.ONE*.094,GOLD,true)
                block(obj,Vector3(0,.096,.082),Vector3(.071,.023,.044),Color("ff7824"),true)
                for sign_x in [-1,1]:
                    block(obj,Vector3(.025*sign_x,.119,.068),Vector3.ONE*.013,INK,true)
                    block(obj,Vector3(.059*sign_x,.055,-.015),Vector3(.028,.057,.086),Color("ffb633"),true)
            23: # Apple
                size = Vector3(.14,.124,.14)
                for sign_x in [-1,1]:
                    block(obj,Vector3(.018*sign_x,.053,0),Vector3(.085,.103,.098),red,true)
                block(obj,Vector3.UP*.111,Vector3(.006,.036,.006),Color("6d4321")).rotation.z=.22
                block(obj,Vector3(.023,.12,0),Vector3(.048,.011,.024),Color("75ae43"),true).rotation.z=.3
            24: # The last source is an absurdly small office building.
                size = Vector3(.18,.212,.14)
                block(obj,Vector3.UP*.103,Vector3(.17,.206,.126),Color("435472"))
                for floor_id in 5:
                    block(obj,Vector3.UP*(.041+floor_id*.041),Vector3(.18,.007,.14),metal)
                    for col in 4:
                        for side in [-1,1]:
                            block(obj,Vector3((col-1.5)*.039,.021+floor_id*.041,.064*side),Vector3(.028,.02,.003),GOLD if (col+floor_id)%3 else MINT)
        if absf(sin(yaw))>.5: size=Vector3(size.z,size.y,size.x)
        dims.append(size)
        var led := block(obj,Vector3(0,size.y+.023,0),Vector3(.026,.026,.026),GOLD,true)
        led.hide()
        leds.append(led)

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
        note("June: No more excuses. Back to work!")
    else:
        if index<0 or index>=3 or index in used_excuses: return
        used_excuses.append(index)
        pressure=0.
        seconds=20.
        warned=false
        note("June: Fair enough. You have 20 seconds.")
    dialogue=false
    left_down=false
    held=0.

func draw_warning() -> void:
    if warning_elapsed<.42: return
    var exhausted := used_excuses.size()==3
    card(Rect2(237,328,678,142 if exhausted else 244),INK)
    write("JUNE   /   SCRUM MASTER",Vector2(260,353),15,MINT)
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
