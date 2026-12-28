extends Node3D

const SONG = preload("res://prep.ogg")
const HOME := Vector3(0.52,1,11.54)
const SCRUM := Vector3(0.52,1,6.41)
const BOSS := Vector3(0.52,1,3.04)
const SOURCES := [Vector3(6.7,1.51,11),Vector3(-2.2,0.98,-11.55),Vector3(15.92,1.11,9.8)]
const TASKS := ["Approve approval","Align synergies","Move to Thursday","Estimate estimate","Flag as urgent","Close this ticket"]
const TARGETS := [Vector2(374,326),Vector2(564,238),Vector2(581,375),Vector2(363,251),Vector2(472,310),Vector2(388,385)]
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
var badges: Array[Label3D] = []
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

func badge(pos: Vector3, title: String, color: Color) -> void:
    var label := Label3D.new()
    label.text = title
    label.position = Vector3(pos.x,2.1,pos.z)
    label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
    label.pixel_size = 0.006
    label.font_size = 32
    label.outline_size = 11
    label.modulate = color
    label.no_depth_test = true
    add_child(label)
    badges.append(label)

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
    seat.position = HOME + Vector3(0,.22,0)
    seat.rotation = Vector3(-.14,PI,0)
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
    headset.position = Vector3(1.24,.704,12.42)
    headset.hide()
    for i in 12:
        var angle: float = i*PI/11
        block(headset,Vector3(.11*cos(angle),0,.11*sin(angle)),Vector3(.043,.027,.043),INK)
    for i in [-1,1]:
        block(headset,Vector3(i*.11,0,0),Vector3(.074,.085,.12),INK,true)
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
    badge(HOME,"MY DESK",MINT)
    badge(SCRUM,"SCRUM MASTER",GOLD)
    badge(BOSS,"BOSS  /  SUPPLIES",Color("a8ddff"))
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
    var offset := 0.0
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
            remaining = 5
        2:
            transfer(true,Vector3(-.17,.85,12.4))
            remaining = 5
        3:
            transfer(true,SOURCES[0])
            note("Music reported elsewhere. E to investigate or keep working.")

func prompt_action() -> void:
    if stage == 1 and phones.playing:
        headset.show()
        phones.stop()
        remaining = 1.6
        note("Headset removed. A moment of peace.")
    elif stage == 2 and source.playing:
        source.stop()
        remaining = 1.6
        note("Laptop muted. Surely that was it.")

func end_shift(text: String) -> void:
    result = text
    finished = true
    phones.stop()
    source.stop()
    Input.mouse_mode = Input.MOUSE_MODE_VISIBLE

func complete_task() -> void:
    if not started:
        started = true
        remaining = 2.4
    work += 1
    pressure = maxf(0,pressure-9)
    if work >= 24:
        end_shift("Work complete. Nobody asked you to fix the music.")

func stand() -> void:
    seated = false
    seat.current = false
    $"../Player/Eyes".current = true
    player.position = Vector3(2.2,.02,11)
    player.rotation.y = 0
    player.velocity = Vector3.ZERO
    $"../Player/Eyes".rotation.x = 0
    Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
    note("WASD to walk  /  E to interact  /  Ask the Scrum Master for time")

func near(point: Vector3) -> bool:
    return Vector2(player.position.x-point.x,player.position.z-point.z).length() < 2.08

func action() -> String:
    if near(HOME):
        return "Sit down and work"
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
    if near(HOME):
        seated = true
        seat.current = true
        Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
        message_time = 0
    elif near(SCRUM):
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
    elif cleared < 3 and near(SOURCES[cleared]):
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

func _input(event: InputEvent) -> void:
    if finished:
        if event.is_action_pressed("ui_accept") or (event is InputEventKey and event.pressed and event.keycode == KEY_R):
            get_tree().reload_current_scene()
        return
    if seated and event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
        if Rect2(TARGETS[work%6],Vector2(203,52)).has_point(event.position):
            complete_task()
    if event is InputEventKey and event.pressed and not event.echo:
        if seated and event.keycode == KEY_SPACE:
            prompt_action()
        elif seated and stage==3 and event.keycode in [KEY_TAB,KEY_E]:
            stand()
        elif not seated and event.keycode==KEY_E and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
            interact()

func _process(delta: float) -> void:
    ui.queue_redraw()
    if finished:
        return
    message_time -= delta
    if started and stage < 3:
        remaining -= delta
        if remaining <= 0:
            advance()
    for i in 3:
        badges[i].visible = not seated
        leds[i].visible = stage==3 and i==cleared and sin(Time.get_ticks_msec()*.008)>0
    if not seated and Input.mouse_mode==Input.MOUSE_MODE_CAPTURED:
        tick_clock(delta)

func tick_clock(delta: float) -> void:
    if seconds > 0:
        seconds = maxf(0,seconds-delta)
    else:
        pressure = minf(100,pressure+delta*2)
        if pressure >= 100:
            end_shift("Fired for unauthorised audio research.")

func panel(x: float,y: float,w: float,h: float,color: Color) -> void:
    var box := StyleBoxFlat.new()
    box.bg_color = color
    box.set_corner_radius_all(9)
    ui.draw_style_box(box,Rect2(x,y,w,h))

func line(text: String, x: float,y: float,size: int,color: Color, width := 0.0) -> void:
    ui.draw_string(ThemeDB.fallback_font,Vector2(x,y),text,HORIZONTAL_ALIGNMENT_CENTER if width>0 else HORIZONTAL_ALIGNMENT_LEFT,width if width>0 else -1.0,size,color)

func paint() -> void:
    if finished:
        ui.draw_rect(Rect2(0,0,1152,648),Color(0.02,.08,.105,.94))
        line("SHIFT REPORT",0,214,17,GOLD,1152)
        line(result,0,296,32,CREAM,1152)
        line("%d / 24 tasks      ·      %d / 3 sources      ·      %d SP" % [work,cleared,points],0,350,21,MINT,1152)
        line("R   /   Start another shift",0,451,18,CREAM,1152)
        return
    panel(22,18,1108,52,INK)
    line("QUIET  /  OPS",44,51,19,MINT)
    line("Work   %02d / 24      ·      Quiet   %d / 3      ·      %d SP" % [work,cleared,points],228,51,18,CREAM)
    line("Time   %ds     ·     Pressure   %d%%" % [ceili(seconds),int(pressure)],810,51,17,GOLD if pressure<70 else Color.CORAL)
    if seated:
        panel(286,130,580,358,INK)
        panel(299,143,554,330,CREAM)
        line("PREP TEAM     /     WEEKLY PLANNING",322,178,16,INK)
        line("Ticket %03d" % (work+1),723,178,15,INK)
        ui.draw_rect(Rect2(320,196,510,6),Color("d4ddd6"))
        ui.draw_rect(Rect2(320,196,510*work/24.0,6),Color("188268"))
        var pos: Vector2 = TARGETS[work%6]
        panel(pos.x,pos.y,203,52,Color("096657") if not Rect2(pos,Vector2(203,52)).has_point(ui.get_local_mouse_position()) else INK)
        line(TASKS[work%6],pos.x,pos.y+33,18,Color.WHITE,203)
        line("Click the task to file it. All 24 are mandatory.",299,454,15,INK,554)
        var hint := "Click the green button to begin your shift"
        if started:
            hint = "Headset connected    /    Keep filing"
        if stage==1 and phones.playing:
            hint = "SPACE   Remove headset    ·    %.1fs    /    or keep working" % remaining
        if stage==2 and source.playing:
            hint = "SPACE   Mute laptop    ·    %.1fs    /    or keep working" % remaining
        if stage==3:
            hint = "E   Leave desk to investigate     /     or keep working"
        footer(message if message_time>0 else hint)
    elif Input.mouse_mode==Input.MOUSE_MODE_CAPTURED:
        ui.draw_circle(Vector2(576,324),3,CREAM)
        var hot := action()
        var hint := "Follow the music   /   Ask the Scrum Master for time"
        if kit > 0:
            var offset: Vector3 = SOURCES[cleared]-player.position
            var local := player.basis.inverse()*offset
            var arrow := "ahead" if absf(local.x)<-local.z*.35 else ("behind" if local.z>absf(local.x) else ("left" if local.x<0 else "right"))
            hint = "Signal   ·   %s   ·   %.1f m" % [arrow,offset.length()]
        if hot!="":
            hint = "E   /   " + hot
        footer(hint)
        if message_time>0:
            panel(250,84,652,40,INK)
            line(message,250,111,16,GOLD,652)

func footer(text: String) -> void:
    panel(205,557,742,55,INK)
    line(text,205,591,18,MINT,742)
