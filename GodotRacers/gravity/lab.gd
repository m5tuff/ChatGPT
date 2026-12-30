extends Node3D
signal return_requested
const Racer = preload("res://racer.gd")
const Course = preload("res://gravity/course.gd")
const Touch = preload("res://touch_drive.gd")
var phone := false
var sound := true
var touch: Touch
var course := Course.new()
var player: Racer
var car := preload("res://kart.gd").new()
var engine := preload("res://kart_audio.gd").new()
var cam := Camera3D.new()
var hud := Label.new()
var clock := 0.0
var rig := preload("res://gravity/chase.gd").new()

var staged := false

func _ready():
	if not staged: setup()

func setup(report := Callable()):
	add_child(preload("res://gravity/scenery.gd").new())
	if report.is_valid(): await report.call("Planting the forest",55)
	var garden := preload("res://gravity/garden.gd").new()
	add_child(garden)
	garden.build()
	course.obstacles = garden.obstacles
	if report.is_valid(): await report.call("Preparing the kart",75)
	add_child(car)
	if report.is_valid():
		garden.hide()
		car.hide()
		await report.call("Shading landscape",80)
	add_child(cam)
	add_child(engine)
	engine.active(sound and not staged)
	var layer := CanvasLayer.new()
	add_child(layer)
	layer.add_child(hud)
	hud.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	hud.grow_horizontal = Control.GROW_DIRECTION_BOTH
	hud.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hud.position.y = 18
	hud.add_theme_font_override("font",preload("res://type/Lilita.ttf"))
	hud.add_theme_font_size_override("font_size",24)
	hud.add_theme_constant_override("outline_size",7)
	hud.add_theme_color_override("font_outline_color",Color("152045"))
	if phone:
		touch = Touch.new()
		layer.add_child(touch)
		touch.pause_requested.connect(leave)
	reset()
	if report.is_valid():
		await get_tree().process_frame
		await report.call("Shading trees",87)
		garden.show()
		await get_tree().process_frame
		await report.call("Shading the kart",94)
		car.show()

func leave():
	engine.active(false)
	set_physics_process(false)
	set_process_input(false)
	return_requested.emit()

func reset(jump_run := false):
	course.reset()
	player = Racer.new()
	player.car = car
	player.set_experimental(true)
	player.heading = course.up.cross(Vector3.RIGHT)
	if jump_run: player.heading *= -1
	cam.fov = base_fov()
	step(0,0,false,false,false)
	reset_physics_interpolation()

func _input(event):
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_ESCAPE:
			get_viewport().set_input_as_handled()
			leave()
		elif event.keycode == KEY_B:
			reset(true)
		elif event.keycode in [KEY_R,KEY_F]:
			reset()

func _physics_process(dt):
	var turn := float(Input.is_key_pressed(KEY_RIGHT) or Input.is_key_pressed(KEY_D))-float(Input.is_key_pressed(KEY_LEFT) or Input.is_key_pressed(KEY_A))
	var gas := Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP)
	var brake := Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN)
	var held := Input.is_key_pressed(KEY_SPACE)
	if touch:
		if touch.stick_id >= 0: turn = touch.steer()
		gas = gas or touch.axis.y < -0.2
		brake = brake or touch.axis.y > 0.2
		held = held or touch.jump_id >= 0 or touch.tap_jump
		if touch.tap_item: reset(player.heading.dot(Vector3.FORWARD)>0)
		touch.tap_jump = false
		touch.tap_item = false
	step(dt,turn,gas,brake,held)

func step(dt: float, turn: float, gas: bool, brake: bool, held: bool):
	clock += dt
	player.steer = turn
	player.boost = maxf(0,player.boost-dt)
	var old_up := course.up
	var velocity := course.velocity
	var flying := course.zone == Course.Zone.FLIGHT
	if flying:
		course.fall(dt)
		velocity = course.velocity
	else:
		var s := Course.approach(course.point)
		if course.zone == Course.Zone.GLOBE and absf(course.point.x)<Course.WIDTH and s>=-5 and s<0 and player.heading.dot(Vector3.BACK.rotated(Vector3.RIGHT,Course.LIP))>0.4:
			player.boost = 1.25
			player.speed = Racer.Original.TOP*1.4
		player.original.drive_surface(player,dt,gas,brake,held,old_up,false,engine.bounce if sound else Callable(),Callable())
		# Return the circuit's scaled velocity to the original 14 m/s test scale.
		velocity = (player.heading*player.speed+player.heading.cross(old_up)*player.original.sideways)/Racer.Original.SCALE
		course.contact(course.point+velocity*dt,velocity)
		if course.zone == Course.Zone.FLIGHT:
			player.air = 0
			player.drift = false
			player.original.reset()
			player.slip = 0
	# Parallel transport both directions across the seam before applying camera lag.
	var transport := Quaternion(old_up,course.up)
	player.heading = (transport*player.heading).slide(course.up).normalized()
	if flying and course.zone != Course.Zone.FLIGHT:
		velocity = velocity.slide(course.up).limit_length(19.6)
		player.speed = velocity.dot(player.heading)*Racer.Original.SCALE
		player.original.sideways = velocity.dot(player.heading.cross(course.up))*Racer.Original.SCALE
		car.land_glitter()
		if sound: engine.bounce(false)
	var height := 0.5*20.0*Racer.Original.SCALE*player.air*(Racer.HOP-player.air)
	car.position = course.point+course.up*height
	car.look_at(car.position+player.heading.rotated(course.up,-player.slip),course.up)
	car.motion(0,clock,player.air/Racer.HOP,0,0)
	car.animate(player.speed,turn,player.drift,player.boost>0,dt)
	if sound: engine.drive(dt,player.speed,gas,false,player.boost>0,absf(player.slip),clock,true)
	cam.fov = move_toward(cam.fov,base_fov()*(1.1 if player.boost > 0 else 1.0),16*dt)
	rig.follow(cam,dt,car.position,player.heading,course.up)
	var help := "Stick   Drive     Space   Hop / drift     F   Switch run" if phone else "WASD   Drive      Space   Hop / drift      B   Jump run      R   Reset      Esc   Menu"
	hud.text = "GRAVITY LAB    /    %s    /    %02d km/h\n%s" % [["Globe","Tower","Ring","Free fall"][course.zone],roundi(velocity.length()*3.6),help]

func base_fov() -> float:
	var size := get_viewport().get_visible_rect().size
	return 85.0 if size.y > size.x else 65.0
