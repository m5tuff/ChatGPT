extends Node3D
## A solo sandbox. No racing line, progress, lap gates or AI required.
signal return_requested
const Racer = preload("res://racer.gd")
const Touch = preload("res://touch_drive.gd")
const Chase = preload("res://gravity/chase.gd")
var track = preload("res://custom/course.gd").new()
var items = preload("res://items.gd").new()
var car = preload("res://kart.gd").new()
var engine = preload("res://kart_audio.gd").new()
var cam := Camera3D.new()
var rig := Chase.new()
var ui := {"hud":Control.new(), "phone":false, "sound":true}
var cars := [car]
var player := Racer.new()
var racers := [player]
var body := CharacterBody3D.new()
var touch: Touch
var status := Label.new()
var elapsed := 0.0
var experimental := true
var spawn := Vector3.ZERO
var up := Vector3.UP
var airborne := 0.0
var reset_pending := false

func setup(model: Node3D, report: Callable) -> String:
	add_child(car)
	add_child(cam)
	add_child(engine)
	var layer := CanvasLayer.new()
	add_child(layer)
	layer.add_child(ui.hud)
	ui.hud.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	ui.hud.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui.hud.add_child(status)
	status.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	status.grow_horizontal = Control.GROW_DIRECTION_BOTH
	status.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	status.position.y = 16
	status.add_theme_font_override("font",preload("res://type/Lilita.ttf"))
	status.add_theme_font_size_override("font_size",22)
	status.add_theme_constant_override("outline_size",7)
	status.add_theme_color_override("font_outline_color",Color("152045"))
	add_child(items)
	add_child(body)
	add_child(model)
	add_child(track)
	var reason: String = track.build(model)
	if not reason.is_empty(): return reason
	await report.call("Checking the start",72)
	var shape := CollisionShape3D.new()
	shape.shape = SphereShape3D.new()
	shape.shape.radius = 0.85
	shape.position.y = 0.85
	body.collision_layer = 0
	body.collision_mask = 1
	body.floor_snap_length = 0.38
	body.floor_max_angle = deg_to_rad(52)
	body.floor_constant_speed = true
	body.add_child(shape)
	await get_tree().physics_frame
	await get_tree().physics_frame
	var road: Dictionary = track.ray(Vector3.UP*0.45,Vector3.DOWN*4)
	if road.is_empty() or road.normal.y < 0.6:
		return "Place a drivable surface at the Blender world origin (0, 0, 0)."
	spawn = road.position
	await report.call("Placing items and kart",84)
	var prizes := PackedVector3Array()
	for point in track.markers:
		# Place road-level markers at pickup height. Preserve suspended boxes.
		var floor_hit: Dictionary = track.ray(point+Vector3.UP*0.2,point-Vector3.UP)
		if not floor_hit.is_empty(): point.y = maxf(point.y, floor_hit.position.y+1)
		prizes.append(point-Vector3.UP)
	items.setup(self,prizes)
	if ui.phone:
		touch = Touch.new()
		layer.add_child(touch)
		touch.pause_requested.connect(leave)
	lighting()
	reset()
	await report.call("Shading the track",96)
	return ""

func lighting():
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	env.sky = Sky.new()
	var sky := ShaderMaterial.new()
	sky.shader = preload("res://seascape.gdshader")
	sky.set_shader_parameter("horizon",preload("res://summer.jpg"))
	env.sky.sky_material = sky
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.tonemap_white = 6.0
	env.tonemap_exposure = 0.82 if OS.has_feature("web") else 1.0
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("d9e8ff")
	env.ambient_light_energy = 0.35 if OS.has_feature("web") else 0.65
	cam.environment = env
	cam.far = 2500
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-33,10,0)
	sun.light_color = Color("ffe6c6")
	sun.light_energy = 0.71 if OS.has_feature("web") else 1.3
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 85
	add_child(sun)

func leave():
	engine.active(false)
	process_mode = Node.PROCESS_MODE_DISABLED
	return_requested.emit()

func reset():
	reset_pending = false
	player = Racer.new()
	player.car = car
	player.human = true
	player.set_experimental(experimental)
	racers[0] = player
	body.position = spawn
	body.velocity = Vector3.ZERO
	up = Vector3.UP
	airborne = 0
	car.position = spawn
	car.basis = Basis.IDENTITY
	car.reset_bonk()
	items.reset(false)
	rig.follow(cam,0,spawn,player.heading,up)
	reset_physics_interpolation()

func _input(event):
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_ESCAPE:
			get_viewport().set_input_as_handled()
			leave()
		elif event.keycode == KEY_R: reset_pending = true

func _physics_process(dt):
	if reset_pending: reset()
	var steer := float(Input.is_key_pressed(KEY_RIGHT) or Input.is_key_pressed(KEY_D))-float(Input.is_key_pressed(KEY_LEFT) or Input.is_key_pressed(KEY_A))
	var gas := Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP)
	var brake := Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN)
	var hop := Input.is_key_pressed(KEY_SPACE)
	var fire := Input.is_key_pressed(KEY_F)
	if touch:
		if touch.stick_id>=0: steer = touch.steer()
		gas = gas or touch.axis.y < -0.2
		brake = brake or touch.axis.y > 0.2
		hop = hop or touch.jump_id >= 0 or touch.tap_jump
		fire = fire or touch.item_id >= 0 or touch.tap_item
		touch.tap_jump = false
		touch.tap_item = false
	step(dt,steer,gas,brake,hop,fire)

func slope_heading(r) -> Vector3:
	return r.heading.slide(up).normalized()

func beep(_frequency: int):
	if ui.sound: engine.bounce(true)

func step(dt: float, steer: float, gas: bool, brake: bool, hop: bool, fire: bool):
	elapsed += dt
	player.steer = steer
	player.boost = maxf(0,player.boost-dt)
	player.dash_left = maxf(0,player.dash_left-dt)
	player.wall_cooldown = maxf(0,player.wall_cooldown-dt)
	var old_air := player.air
	if player.original:
		player.original.drive_surface(player,dt,gas,brake,hop,Vector3.UP,false,engine.bounce if ui.sound else Callable(),Callable())
	else:
		player.drive_classic(self,dt,gas,brake,hop)
	var motion := player.heading*player.speed
	if player.original: motion += player.heading.cross(Vector3.UP)*player.original.sideways
	var vy := body.velocity.y
	if body.is_on_floor(): vy = 0
	if old_air<=0 and player.air>0 and body.is_on_floor(): vy = 4.65
	body.velocity = motion + Vector3.UP*(vy-37.0*dt)
	body.move_and_slide()
	var normal := Vector3.UP
	if body.is_on_floor():
		normal = body.get_floor_normal()
		airborne = 0
	else:
		airborne += dt
	if airborne > 3 or body.position.y < track.lowest-8:
		reset()
		return
	if body.is_on_wall():
		var outward := -body.get_wall_normal().slide(Vector3.UP).normalized()
		player.glance(outward,1,dt)
		if player.original: player.original.sideways = 0
	up = up.lerp(normal,1-exp(-12*dt)).normalized()
	car.position = body.position
	car.look_at(car.position+slope_heading(player).rotated(up,-player.slip),up)
	car.motion(0,elapsed,0,0,0)
	car.animate(player.speed,steer,player.drift,player.boost>0,dt)
	items.control(dt,fire)
	items.tick(dt)
	if ui.sound: engine.drive(dt,player.speed,gas,false,player.boost>0,absf(player.slip),elapsed,experimental)
	var view := get_viewport().get_visible_rect().size
	cam.fov = Chase.PORTRAIT_FOV if view.y>view.x else Chase.FOV
	rig.follow(cam,dt,car.position,slope_heading(player),up)
	var aim: Vector3 = car.position+up*1.35
	var wall: Dictionary = track.ray(aim,cam.position)
	if not wall.is_empty(): cam.position = wall.position.move_toward(aim,0.22)
	var help := "Stick   Drive     Space   Hop / drift     F   Item" if ui.phone else "WASD   Drive     Space   Hop / drift     F   Item     R   Reset     Esc   Menu"
	status.text = "TEST DRIVE    /    %d km/h    /    %d pickups\n%s" % [roundi(absf(player.speed)*3.6),track.markers.size(),help]
