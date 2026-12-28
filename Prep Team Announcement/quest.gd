extends Node3D

const SONG = preload("res://prep.ogg")
const HOME := Vector3(0.52,1,11.54)
const SCRUM := Vector3(0.52,1,6.41)
const BOSS := Vector3(0.52,1,3.04)
const SOURCES := [Vector3(6.7,1.51,11),Vector3(-2.2,0.98,-11.55),Vector3(15.92,1.11,9.8)]
const TASKS := ["Approve approval","Align synergies","Move to Thursday","Estimate estimate","Flag as urgent","Close this ticket"]
const TARGETS := [Vector2(0,0),Vector2(.16,.065),Vector2(-.15,-.085),Vector2(-.14,.055),Vector2(.15,-.084),Vector2(0,.046)]
const EYE := Vector3(.519,1.22,11.54)
const SCREEN := Vector3(.162,1.07,12.65)
const REST := Vector3(1.235,.727,12.22)
const PIN := Vector2(.134,.049)
var moving := false
var removing := false
var chair_hit := false
var held := 0.0
var button: MeshInstance3D
var caption: Label3D
var count_text: Label3D
var arms: Node3D
var limbs := []
var hands := []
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
var kit := 0
var result := ""
var message := ""
var message_time := 0.0
var ui := Control.new()
var seat := Camera3D.new()
var phones := AudioStreamPlayer.new()
var source := AudioStreamPlayer3D.new()
var headset := Node3D.new()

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

func coworker(pos: Vector3, yaw: float, index: int) -> void:
    var person := Node3D.new()
    add_child(person)
    person.position = pos
    person.rotation.y = yaw
    var shirt: Color = [Color("de8742"),Color("32648b"),Color("6b5a87"),Color("23837b")][index%4]
    var skin: Color = [Color("bb785b"),Color("e4b491"),Color("855139")][index%3]
    block(person,Vector3(0,.82,0),Vector3(.44,.62,.32),shirt,true)
    block(person,Vector3(0,1.21,.04),Vector3(.29,.34,.29),skin,true)
    block(person,Vector3(0,1.32,.01),Vector3(.31,.18,.31),INK,true)
    for side in [-1,1]:
        block(person,Vector3(side*.063,1.23,.174),Vector3(.029,.032,.02),INK,true)
        block(person,Vector3(side*.215,.82,.04),Vector3(.11,.34,.12),shirt,true)
        block(person,Vector3(side*.2,.71,.34),Vector3(.1,.1,.56),skin,true)
        block(person,Vector3(side*.105,.56,.18),Vector3(.17,.15,.54),INK)
        block(person,Vector3(side*.105,.30,.39),Vector3(.15,.55,.16),INK)
    var body := StaticBody3D.new()
    var shape := CollisionShape3D.new()
    var capsule := CapsuleShape3D.new()
    capsule.radius = .245
    capsule.height = 1.36
    shape.shape = capsule
    shape.position.y = .69
    person.add_child(body)
    body.add_child(shape)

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
    var track := SONG.duplicate() as AudioStreamOggVorbis
    track.loop = true
    phones.stream = track
    phones.volume_db = -10
    add_child(phones)
    source.stream = track
    source.unit_size = 3.2
    source.volume_db = -6
    source.panning_strength = 1.6
    source.max_db = -5
    add_child(source)
    add_child(headset)
    setup_hands()
    block(self,Vector3(-.17,.679,12.32),Vector3(.42,.027,.28),INK)
    block(self,Vector3(-.17,.815,12.45),Vector3(.42,.27,.024),INK)
    block(self,Vector3(-.17,.815,12.435),Vector3(.39,.24,.006),Color("437687"))
    coworker(Vector3(SCRUM.x,0,SCRUM.z),0,0)
    coworker(Vector3(BOSS.x,0,BOSS.z),PI,1)
    var index := 2
    for part in $"../Office".get_children():
        if str(part.name).begins_with("Task_chair") and part.position.x > 3 and index < 36:
            if index%3 != 0:
                coworker(part.position,part.rotation.y,index)
            index += 1
    for i in 3:
        var device := Node3D.new()
        add_child(device)
        devices.append(device)
        device.position = SOURCES[i]
        block(device,Vector3.ZERO,Vector3(.39,.32,.27),INK if i<2 else Color("dedaca"))
        for side in [-1,1]:
            block(device,Vector3(0,0,.137*side),Vector3(.245,.245,.023),Color("475655"),true)
            block(device,Vector3(0,0,.151*side),Vector3(.128,.128,.018),INK,true)
        if i==1:
            for j in 5:
                block(device,Vector3(-.16+.08*j,0,0),Vector3(.018,.36,.33),Color("889999"))
        if i==2:
            block(device,Vector3(0,.18,0),Vector3(.29,.06,.21),CREAM)
        leds.append(block(device,Vector3(.13,.185,0),Vector3(.053,.05,.052),GOLD))
    Input.mouse_mode = Input.MOUSE_MODE_VISIBLE

func note(text: String) -> void:
    message = text
    message_time = 3.2

func transfer(to_room: bool, pos: Vector3) -> void:
    var offset := resume_at
    if phones.playing:
        offset = phones.get_playback_position()
    elif source.playing:
        offset = source.get_playback_position()
    source.stop()
    phones.stop()
    if to_room:
        source.position = pos
        source.play(offset)
    else:
        phones.play(offset)

func advance() -> void:
    stage += 1
    match stage:
        1:
            transfer(false,HOME)
            remaining = INF
        2:
            transfer(true,Vector3(-.17,.85,12.4))
            remaining = 5
        3:
            transfer(true,SOURCES[0])
            note("A / S / D   Stand up to investigate")

func mute_laptop() -> void:
    resume_at = source.get_playback_position()
    source.stop()
    remaining = 1.6
    note("Laptop muted")

func end_shift(text: String) -> void:
    result = text
    finished = true
    phones.stop()
    source.stop()

func complete_task() -> void:
    if moving or removing or finished:
        return
    if not started:
        started = true
        remaining = 2.4
    work += 1
    refresh_screen()
    pressure = maxf(0,pressure-9)
    if work >= 24:
        end_shift("Work complete. Nobody asked you to fix the music.")

func near(point: Vector3) -> bool:
    return Vector2(player.position.x-point.x,player.position.z-point.z).length() < 2.08

func action() -> String:
    if near(SCRUM):
        return "Request investigation time" if permit_work < work else "Complete another task before renewing"
    if near(BOSS):
        if kit == 0:
            return "Buy signal meter + screwdriver  /  2 SP"
        return "Buy acoustic blanket  /  2 SP" if kit == 1 else "Expense report pending"
    if cleared < 3 and near(SOURCES[cleared]):
        return ["Unplug the speaker","Unscrew the locked speaker","Wrap the singing paper tray"][cleared]
    return ""

func interact() -> void:
    if near(SCRUM):
        if permit_work < work:
            permit_work = work
            seconds = 55 + work*5
            note("Approved. Please investigate efficiently.")
        else:
            note("Request denied. Finish one more task first.")
    elif near(BOSS):
        if kit < 2 and points >= 2:
            points -= 2
            kit += 1
            note("Signal meter and screwdriver issued" if kit==1 else "Acoustic blanket issued")
        else:
            note("Silence a source to earn 2 SP." if kit<2 else "No further budget.")
    elif stage==3 and cleared < 3 and near(SOURCES[cleared]):
        if kit < cleared:
            note("Visit the boss for equipment.")
            return
        if cleared==2:
            block(devices[2],Vector3(0,.044,0),Vector3(.49,.42,.39),Color("bd683b"))
            for k in [-1,1]:
                block(devices[2],Vector3(k*.14,.26,0),Vector3(.043,.012,.39),GOLD)
        points += 2
        cleared += 1
        if cleared==3:
            end_shift("Silence achieved. The paper tray is under a blanket.")
        else:
            transfer(true,SOURCES[cleared])
            note("+2 SP   /   Visit the boss for the next tool.")

func tick_clock(delta: float) -> void:
    if seconds > 0:
        seconds = maxf(0,seconds-delta)
    else:
        pressure = minf(100,pressure+delta*2)
        if pressure >= 100:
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
    luminous(SCREEN,Vector3(.65,.365,.003),INK)
    screen_text(SCREEN+Vector3(.117,.139,-.006),"PREP   /   WEEKLY QUEUE",25,CREAM)
    count_text = screen_text(SCREEN+Vector3(-.237,.139,-.006),"",24,MINT)
    luminous(SCREEN+Vector3(0,.114,-.004),Vector3(.608,.003,.001),MINT)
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
    if moving or removing or stage < 2:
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
    var lift := smoothstep(.18,.95,t) if sitting_down else smoothstep(.05,.72,t)
    seat.position = motion_from.lerp(motion_to,mix)
    seat.position.y = lerpf(motion_from.y,motion_to.y,lift)-.045*sin(t*PI)
    var end_angles := Basis.looking_at(SCREEN-EYE).get_euler() if sitting_down else Vector3(-.08,0,0)
    seat.rotation = Vector3(lerp_angle(old_rotation.x,end_angles.x,mix)-.15*sin(t*PI),lerp_angle(old_rotation.y,end_angles.y,mix),.022*sin(t*TAU))

func finish_motion() -> void:
    seated = sitting_down
    if not seated:
        player.rotation.y = seat.rotation.y
        $"../Player/Eyes".rotation.x = seat.rotation.x
        $"../Player/Eyes".current = true
    moving = false

func setup_hands() -> void:
    arms = Node3D.new()
    add_child(arms)
    arms.hide()
    headset.position = REST
    headset.hide()
    for i in 21:
        var a: float = i*PI/20
        var piece := block(headset,Vector3(.112*cos(a),.132*sin(a),0),Vector3(.019,.028,.04),INK)
        piece.rotation.z = a
    var skin := Color("bd805e")
    for side in [-1,1]:
        block(headset,Vector3(side*.115,0,0),Vector3(.066,.14,.118),INK,true)
        block(headset,Vector3(side*.088,0,0),Vector3(.032,.122,.098),Color("354348"),true)
        block(headset,Vector3(side*.145,0,0),Vector3(.012,.077,.073),MINT,true)
        var hand := Node3D.new()
        arms.add_child(hand)
        hands.append(hand)
        block(hand,Vector3.ZERO,Vector3(.052,.109,.099),skin,true)
        for j in 4:
            var y: float = .038-j*.023
            block(hand,Vector3(-side*.017,y,.046),Vector3(.029,.024,.069),skin,true)
            block(hand,Vector3(-side*.044,y,.071),Vector3(.059,.021,.022),skin,true)
        block(hand,Vector3(-side*.014,-.012,-.048),Vector3(.044,.045,.077),skin,true)
        limbs.append(block(arms,Vector3.ZERO,Vector3.ONE,Color("224b59"),true))
        limbs.append(block(arms,Vector3.ZERO,Vector3.ONE,Color("316773"),true))
        limbs.append(block(arms,Vector3.ZERO,Vector3.ONE,skin,true))

func segment(part: MeshInstance3D, a: Vector3, b: Vector3, radius: float) -> void:
    var direction := b-a
    part.transform = Transform3D(Basis(Quaternion(Vector3.UP,direction.normalized()))*Basis.from_scale(Vector3(radius,direction.length()+.045,radius)),(a+b)*.5)

func take_off() -> void:
    removing = true
    held = 0
    arms.show()
    headset.show()
    old_rotation = seat.rotation
    remove_pose(0.0)
    var tween := create_tween()
    tween.tween_method(remove_pose,0.0,1.0,2.25)
    tween.tween_callback(done_removing)

func remove_pose(t: float) -> void:
    var grip := smoothstep(0,.23,t)
    var lift := smoothstep(.22,.51,t)
    var down := smoothstep(.50,.84,t)
    var release := smoothstep(.84,1,t)
    var turn := smoothstep(.17,.65,t)
    var target := Basis.looking_at(REST-EYE).get_euler()
    seat.rotation = Vector3(lerp_angle(old_rotation.x,target.x,turn),lerp_angle(old_rotation.y,target.y,turn),0)
    var head := seat.global_basis
    var center := EYE+head*Vector3(0,.015,-.004)
    var carry := EYE+head*Vector3(0,.01,-.46)
    center = center.lerp(carry,lift) + Vector3.UP*.135*sin(PI*lift)
    headset.position = center.lerp(REST,down)
    headset.quaternion = head.get_rotation_quaternion().slerp(Basis(Vector3.RIGHT,-PI/2).get_rotation_quaternion()*Quaternion(Vector3.FORWARD,PI),down)
    if t >= .32 and phones.playing:
        resume_at = phones.get_playback_position()
        phones.stop()
    for i in 2:
        var side := float(i*2-1)
        var hand: Node3D = hands[i]
        var shoulder := EYE + head*Vector3(.195*side,-.23,.035)
        var rest := EYE + head*Vector3(.27*side,-.48,-.31)
        var reach := grip*(1-release)
        var palm := headset.position + headset.basis.x*(.173*side)
        hand.position = rest.lerp(palm,reach)
        hand.quaternion = headset.quaternion
        var wrist := hand.position + Vector3.DOWN*.039
        var elbow := (shoulder+wrist)*.5+head*Vector3(side*.105,-.145,.017)
        var cuff := elbow.lerp(wrist,.69)
        segment(limbs[i*3],shoulder,elbow,.116)
        segment(limbs[i*3+1],elbow,cuff,.098)
        segment(limbs[i*3+2],cuff,wrist,.067)

func done_removing() -> void:
    arms.hide()
    removing = false
    stage = 2
    remaining = 5.0
    laptop_pending = true
    note("Headset removed")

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
    if removing or moving or finished:
        return ""
    if seated and stage==1 and away():
        return "headphones"
    if stage==2 and source.playing and aimed_device(Vector3(-.17,.805,12.34),Vector3(.44,.315,.30)):
        return "laptop"
    if not seated:
        if chair_hit:
            return "chair"
        if stage==3 and cleared<3 and near(SOURCES[cleared]) and aimed_device(SOURCES[cleared],Vector3(.46,.45,.37)):
            return "device"
    return ""

var last_focus := ""
var left_down := false
func update_hold(what: String, delta: float) -> void:
    if what != last_focus or not left_down or what=="":
        held = 0
    last_focus = what
    if what=="" or not left_down or (what=="device" and kit<cleared):
        return
    held = minf(1,held+delta/(.5 if what=="chair" else 2.0))
    if held < .99999:
        return
    left_down = false
    held = 0
    match what:
        "headphones": take_off()
        "laptop": mute_laptop()
        "chair": move_seat(true)
        "device": interact()

func _input(event: InputEvent) -> void:
    if finished:
        if event is InputEventKey and event.pressed and event.keycode == KEY_R:
            get_tree().reload_current_scene()
        return
    if event.is_action_pressed("ui_cancel"):
        Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
        left_down = false
        held = 0
        return
    if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
        if event.pressed and Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
            Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
            return
        left_down = event.pressed
        if not left_down:
            held = 0
        elif seated and not removing and not moving and aims_at(button.position,PIN):
            complete_task()
        return
    if moving or removing or Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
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
            if stage<2:
                note("Look away to remove the headset" if stage==1 else "File a task to start")
            else:
                move_seat(false,1.0 if event.physical_keycode==KEY_A else (-1.0 if event.physical_keycode==KEY_D else 0.0))
        elif not seated and event.keycode==KEY_E and (near(BOSS) or near(SCRUM)):
            interact()

func _process(delta: float) -> void:
    ui.queue_redraw()
    if finished:
        return
    message_time -= delta
    if started and not removing and (stage==0 or (stage==2 and not source.playing)):
        remaining -= delta
        if remaining <= 0:
            if stage==2 and laptop_pending:
                laptop_pending = false
                transfer(true,Vector3(-.17,.85,12.4))
            else:
                advance()
    for i in 3:
        leds[i].visible = stage==3 and i==cleared and sin(Time.get_ticks_msec()*.008)>0
    if Input.mouse_mode!=Input.MOUSE_MODE_CAPTURED:
        left_down = false
        held = 0
        return
    if not Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT):
        left_down = false
    update_hold(focus(),delta)
    if not seated and not moving:
        tick_clock(delta)

func instruction() -> String:
    if finished:
        return result+"   ·   R to restart"
    if Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
        return "Click to take control"
    match focus():
        "chair": return "Hold to sit down"
        "headphones": return "Hold to remove headset"
        "laptop": return "Hold to mute laptop"
        "device":
            if kit<cleared:
                return "Ask the boss for equipment"
            return "Hold to " + str(["unplug speaker","remove speaker lock","wrap singing paper tray"][cleared])
    if seated and aims_at(button.position,PIN):
        return "Click to file"
    if message_time > 0:
        return message
    if seated:
        if not started:
            return "Aim at the green task and click"
        if stage==1:
            return "Keep working or look away"
        if stage==2 and source.playing:
            return "Aim at the laptop to mute it"
        if stage>=2:
            return "A / S / D   Stand up"
        return ""
    if near(HOME):
        return "Aim at your chair to sit"
    if near(BOSS) or near(SCRUM):
        return "E   "+ action()+"   ·   %d SP" % points
    if stage==2 and source.playing:
        return "Mute the laptop at your desk"
    if stage==3 and near(SOURCES[cleared]):
        return "Aim at the music source"
    if seconds<=0:
        return "Ask the Scrum Master for time   ·   %d%% pressure" % int(pressure)
    if kit>0 and stage==3:
        var offset: Vector3 = SOURCES[cleared]-player.position
        var local := player.basis.inverse()*offset
        var arrow := "ahead" if absf(local.x)<-local.z*.35 else ("behind" if local.z>absf(local.x) else ("left" if local.x<0 else "right"))
        return "Follow signal %s   ·   %.1f m" % [arrow,offset.length()]
    return "Follow the music   ·   %ds approved" % ceili(seconds)

func paint() -> void:
    if moving or removing:
        return
    var center := ui.size*.5
    var text := instruction()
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
