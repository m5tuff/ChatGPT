extends Node3D

const Kart = preload("res://kart.gd")
var track = preload("res://track.gd").new()
var ui = preload("res://ui.gd").new()
var cam := Camera3D.new()
var cars: Array[Node3D] = []
var progress_m := 0.0
var lateral := 0.0
var heading := Vector3.FORWARD
var speed := 0.0
var charge := 0.0
var boost := 0.0
var drift := false
var trial := false
var elapsed := 0.0
var state := "menu"
var timer := 0.0
var rank := 1
var rivals := [0.0, 0.0, 0.0]
var note := AudioStreamPlayer.new()
var record := ConfigFile.new()
var persist_records := true
var clock := 0.0

func _ready():
	var world := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	env.sky = Sky.new()
	var sky := ProceduralSkyMaterial.new()
	sky.sky_top_color = Color("2398ff")
	sky.sky_horizon_color = Color("c2efff")
	sky.sky_curve = 0.16
	env.sky.sky_material = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("fff6fe")
	env.ambient_light_energy = 0.67
	world.environment = env
	add_child(world)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-48, -32, 0)
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 55
	sun.light_energy = 1.05
	add_child(sun)
	add_child(track)
	for color in ["ff464f","ffbc21","9541f7","04c9aa"]:
		var car = Kart.new()
		car.paint = Color(color)
		add_child(car)
		cars.append(car)
	add_child(cam)
	add_child(note)
	add_child(ui)
	ui.start.connect(start)
	ui.menu_requested.connect(menu)
	record.load("user://records.cfg")
	menu()

func beep(hz:float):
	if not ui.sound: return
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = 22050
	var bytes := PackedByteArray()
	bytes.resize(6600)
	for i in 3300:
		bytes.encode_s16(i*2, int(5500*sin(TAU*hz*i/22050.0)*(1.0-i/3300.0)))
	wav.data = bytes
	note.stream = wav
	note.play()

func forward(t:float) -> Vector3:
	return (track.sample(t+0.001)-track.sample(t-0.001)).normalized()

func place(car:Node3D, meters:float, lane:float, angle:float):
	var t:float = meters / track.length
	var dir := forward(t)
	car.position = track.sample(t) + dir.cross(Vector3.UP)*lane
	car.look_at(car.position+dir.rotated(Vector3.UP,-angle))

func menu():
	state = "menu"
	for car in cars: car.visible = car == cars[0]
	place(cars[0], 10, 0, 0)
	cars[0].animate(0,0,false,false,0.1)
	ui.show_menu()
	preview()

func preview():
	var pos := cars[0].position
	var dir := -cars[0].basis.z
	cam.fov = 43
	cam.position = pos + dir.rotated(Vector3.UP,0.75+0.17*sin(clock*0.52))*5.2 + Vector3.UP*2.15
	cam.look_at(pos+Vector3.UP*0.86)
	cam.look_at(pos+Vector3.UP*0.86-cam.basis.x*1.52)

func start(is_trial:bool):
	trial = is_trial
	state = "race"
	elapsed = -3.0
	progress_m = 0
	lateral = 0 if trial else -1.65
	heading = forward(0)
	speed = 0
	charge = 0
	boost = 0
	drift = false
	rivals = [-0.5,-4.5,-5.0]
	for i in 3: cars[i+1].visible = not trial
	ui.show_race(trial)
	beep(460)
	grid(0,0)
	chase(1.0)

func _input(event):
	if event.is_action_pressed("ui_cancel") and state != "menu": menu()

func _process(delta):
	clock += delta
	if state == "menu":
		preview()
	elif state == "race":
		chase(delta)

func chase(delta:float):
	var dir := heading
	var pos := cars[0].position
	var target := pos-dir*6.5+Vector3.UP*3.25
	if ui.camera_shake and boost>0: target.y += sin(clock*80)*0.043
	cam.position = cam.position.lerp(target,1-exp(-delta*14))
	cam.fov = lerpf(cam.fov,62+speed*0.38,1-exp(-delta*5))
	cam.look_at(pos+Vector3.UP*0.95+dir*3.3)

func _physics_process(delta):
	if state != "race": return
	var steer := float(Input.is_key_pressed(KEY_RIGHT) or Input.is_key_pressed(KEY_D))-float(Input.is_key_pressed(KEY_LEFT) or Input.is_key_pressed(KEY_A))
	step(delta,steer,Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP),Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN),Input.is_key_pressed(KEY_SPACE))

func step(dt:float, steer:float, gas:bool, brake:bool, slide:bool):
	var before := elapsed
	elapsed += dt
	if floor(before) != floor(elapsed) and before < 0: beep(920 if elapsed>=0 else 460)
	if elapsed >= 0:
		boost = maxf(0,boost-dt)
		var was := drift
		drift = slide and speed>12 and absf(steer)>0.1
		if drift:
			charge = minf(1,charge+dt*0.93)
		elif was:
			if charge>=0.32:
				boost = maxf(boost,0.55+charge*1.15)
				beep(830)
			charge = 0
		var goal := 0.0 if brake else (46.0 if boost>0 else (31.0 if gas else 0.0))
		speed = move_toward(speed,goal,dt*(38 if brake or boost>0 else (14 if gas else 8)))
		var t:float = progress_m/track.length
		# Steering changes world heading. The spline measures progress and wall clearance only.
		var turn_rate := (minf(speed * 0.14, 1.85) if absf(lateral) < 6.0 else 1.85) * (1.22 if drift else 1.0)
		heading = heading.rotated(Vector3.UP, -steer * turn_rate * dt).normalized()
		var next := cars[0].position + heading * speed * dt
		var length_m:float = track.length
		var offset:float = track.closest_meters(next)
		# Unwrap the start line in both directions so reversing cannot add laps.
		progress_m += wrapf(offset - progress_m, -length_m/2, length_m/2)
		var fraction := offset / length_m
		var right := forward(fraction).cross(Vector3.UP)
		lateral = (next - track.sample(fraction)).dot(right)
		cars[0].position = next
		if absf(lateral)>6.15:
			lateral = signf(lateral)*6.12
			cars[0].position = track.sample(fraction) + right*lateral
			speed *= 0.78
		for pad in track.pads:
			var center:float = (floor(t)+pad)*track.length
			if t*track.length < center and progress_m>=center:
				boost = 1.4
				beep(1050)
	grid(dt,steer)
	var lap := clampi(1+floori(progress_m/track.length),1,3)
	var msg := str(ceili(-elapsed)) if elapsed<0 else ("GO!" if elapsed<0.8 else ("BOOST!" if boost>0 else ""))
	ui.update_hud(lap,rank,speed*3.6,maxf(0,elapsed),charge,minf(1,boost/1.7),msg)
	if progress_m>=3*track.length:
		state = "finish"
		var result := "PLACE %d / 4" % rank
		if trial:
			var best:float = record.get_value("trial","best",INF)
			result = "NEW BEST!" if elapsed<best else "BEST %.2f s" % best
			if elapsed<best and persist_records:
				record.set_value("trial","best",elapsed)
				record.save("user://records.cfg")
		ui.finish("%s   •   %.2f s" % [result,elapsed])
		beep(1300)

func grid(dt:float,steer:float):
	rank = 1
	if not trial:
		for i in 3:
			var lane:float = [2.4,-3.0,0.1][i]+sin(elapsed*0.8+i)*0.45
			var ai_speed := minf(maxf(0,elapsed)*11,25.0+i*1.6+sin(elapsed+i))
			rivals[i] += ai_speed*dt
			if rivals[i]>progress_m: rank += 1
			if absf(rivals[i]-progress_m)<2.45 and absf(lane-lateral)<1.6:
				lateral = lane+1.6*(1 if lateral>=lane else -1)
				place(cars[0],progress_m,lateral,0)
			place(cars[i+1],rivals[i],lane,0)
			cars[i+1].animate(ai_speed,0,false,false,dt)
	if elapsed < 0: place(cars[0],progress_m,lateral,0)
	cars[0].look_at(cars[0].position + heading.rotated(Vector3.UP,-steer*0.39 if drift else 0.0))
	cars[0].animate(speed,steer,drift,boost>0,dt)
