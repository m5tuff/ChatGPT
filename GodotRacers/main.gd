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
const HOP := 0.36
var leaves = preload("res://breeze.gd").new()
var marks = preload("res://skid_marks.gd").new()
var launch_start := 0.0
var spin := 0.0
var air := 0.0
var space_down := false
var drift_side := 0.0
var slip := 0.0
var drift := false
var trial := false
var elapsed := 0.0
var state := "menu"
var timer := 0.0
var rank := 1
var rivals := [0.0, 0.0, 0.0]
var engine = preload("res://kart_audio.gd").new()
var music := AudioStreamPlayer.new()
var note := AudioStreamPlayer.new()
var record := ConfigFile.new()
var persist_records := true
var clock := 0.0

func _ready():
	add_child(marks)
	add_child(leaves)
	var world := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	env.sky = Sky.new()
	var sky := ProceduralSkyMaterial.new()
	sky.sky_top_color = Color("2398ff")
	sky.sky_horizon_color = Color("92d4ff")
	sky.sky_curve = 0.09
	sky.ground_bottom_color = Color("695444")
	sky.ground_horizon_color = Color("bad8ff")
	sky.sun_angle_max = 9.0
	env.sky.sky_material = sky
	env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_energy = 0.95
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.tonemap_exposure = 1.15
	env.glow_enabled = true
	env.glow_bloom = 0.065
	env.glow_intensity = 0.68
	env.glow_hdr_threshold = 1.18
	env.fog_enabled = true
	env.fog_light_color = Color("bedaff")
	env.fog_density = 0.0026
	env.fog_sky_affect = 0.12
	if RenderingServer.get_current_rendering_method() == "forward_plus":
		env.sdfgi_enabled = true
		env.sdfgi_use_occlusion = true
		env.sdfgi_bounce_feedback = 0.62
		env.sdfgi_min_cell_size = 0.55
		env.sdfgi_cascades = 4
		env.ssao_enabled = true
		env.ssao_radius = 1.4
		env.ssao_intensity = 1.25
	else:
		# Compatibility processes lighting in a narrower range than Forward+.
		env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
		env.ambient_light_sky_contribution = 0.42
		env.ambient_light_color = Color("e2ecff")
		env.ambient_light_energy = 0.41
		env.tonemap_exposure = 0.87
		env.glow_intensity = 0.27
		env.fog_density = 0.0015
	world.environment = env
	add_child(world)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-33, 54, 0)
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 55
	sun.light_color = Color("ffe2b7")
	sun.light_energy = 1.55 if env.sdfgi_enabled else 0.84
	add_child(sun)
	var fill := DirectionalLight3D.new()
	fill.rotation_degrees = Vector3(-20, -126, 0)
	fill.light_color = Color("b0d7ff")
	fill.light_energy = 0.38 if env.sdfgi_enabled else 0.19
	fill.light_specular = 0.55
	add_child(fill)
	add_child(track)
	for scenery in [preload("res://island.glb"), preload("res://landmarks.glb")]:
		track.add_child(scenery.instantiate())
	for mesh in track.find_children("*","MeshInstance3D",true,false):
		mesh.gi_mode = GeometryInstance3D.GI_MODE_STATIC
	add_child(engine)
	add_child(music)
	music.stream = preload("res://music.ogg")
	music.stream.loop = true
	music.volume_db = -8
	if DisplayServer.get_name() != "headless": music.play()
	for i in 4:
		var car = Kart.new()
		car.driver = i
		add_child(car)
		cars.append(car)
	add_child(cam)
	add_child(note)
	add_child(ui)
	ui.start.connect(start)
	ui.menu_requested.connect(menu)
	record.load("user://sunberry_gp.cfg")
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
	car.position = track.sample(t) + dir.cross(Vector3.UP).normalized()*lane
	car.look_at(car.position+dir.rotated(Vector3.UP,-angle))

func menu():
	marks.reset()
	cars[0].motion(0,0,0,0)
	state = "menu"
	for car in cars: car.visible = car == cars[0]
	place(cars[0], 10, 0, 0)
	cars[0].animate(0,0,false,false,1.0)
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
	heading = forward(0).slide(Vector3.UP).normalized()
	speed = 0
	charge = 0
	boost = 0
	drift = false
	marks.reset()
	launch_start = 0
	spin = 0
	air = 0
	space_down = false
	slip = 0
	rivals = [-0.5,-4.5,-5.0]
	for i in 3: cars[i+1].visible = not trial
	ui.show_race(trial)
	beep(460)
	grid(0,0)
	chase(1.0)

func _input(event):
	if event.is_action_pressed("ui_cancel") and state != "menu": menu()

func _process(delta):
	music.stream_paused = not ui.sound
	engine.active(ui.sound and state == "race")
	clock += delta
	leaves.position = cars[0].position + Vector3.UP*3.1 - cars[0].basis.z * (1.0 if state == "menu" else 10.0) - Vector3.RIGHT*3.0
	if state == "menu":
		preview()
	elif state == "race":
		chase(delta)

func slope_heading() -> Vector3:
	var tangent := forward(progress_m/track.length)
	var grade := tangent.y / tangent.slide(Vector3.UP).length()
	return (heading + Vector3.UP*grade*heading.dot(tangent)).normalized()

func chase(delta:float):
	var dir := slope_heading()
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

func update_launch(before: float, gas: bool):
	if before >= 0: return
	if not gas:
		launch_start = 0.0
	elif launch_start == 0.0:
		launch_start = -before
	if elapsed < 0: return
	if launch_start > 2.00001:
		spin = 0.8
	elif launch_start > 1.00001:
		boost = 1.45
		speed = 19.0
		beep(1100)

func update_slide(dt: float, steer: float, held: bool):
	if held and not space_down and air <= 0 and speed > 0.1:
		air = HOP
		if ui.sound: engine.bounce(true)
		drift_side = signf(steer)
	space_down = held
	if air > 0:
		if drift_side == 0: drift_side = signf(steer)
		air = maxf(0, air - dt)
		if air == 0 and ui.sound: engine.bounce(false)
		if air == 0 and held and drift_side != 0 and speed > 0.1:
			drift = true
	if drift and (not held or speed <= 0.1):
		drift = false
		if charge >= 0.32:
			boost = maxf(boost, 0.55 + charge * 1.15)
			beep(1300)
		charge = 0
	var target := 0.0
	if drift:
		charge = minf(1, charge + dt * 0.93)
		target = drift_side * (0.39 + 0.25 * steer * drift_side)
	slip = lerpf(slip, target, 1.0 - exp(-6.0 * dt))

func step(dt:float, steer:float, gas:bool, brake:bool, slide:bool):
	var before := elapsed
	elapsed += dt
	if absf(elapsed) < 0.00001: elapsed = 0.0
	update_launch(before, gas)
	engine.drive(dt, speed, gas, elapsed < 0 and gas, boost > 0, absf(slip) if drift else 0.0, elapsed)
	if floor(before) != floor(elapsed) and before < 0: beep(920 if elapsed>=0 else 460)
	if elapsed >= 0:
		boost = maxf(0,boost-dt)
		spin = maxf(0, spin - dt)
		update_slide(dt, steer, slide)
		var goal := 46.0 if boost>0 else (31.0 if gas else 0.0)
		if brake:
			# Stop before engaging reverse. Cancel boost so releasing the
			# brake cannot launch the kart forward again.
			boost = 0.0
			goal = 0.0 if speed>0 or gas else -7.0
		speed = move_toward(speed,goal,dt*(38 if brake or boost>0 else (14 if gas else 8)))
		var t:float = progress_m/track.length
		# Steering changes world heading. The spline measures progress and wall clearance only.
		var turn_rate := (clampf(speed * 0.14, -1.85, 1.85) if absf(lateral) < 6.0 else signf(speed) * 1.85) * (1.22 if drift else 1.0)
		var steering := steer
		if drift and steer * drift_side < 0:
			# Countersteering opens the arc without switching drift sides.
			steering = drift_side * 0.18
		heading = heading.rotated(Vector3.UP, -steering * turn_rate * dt).normalized()
		var next := cars[0].position + heading * speed * dt
		var length_m:float = track.length
		var offset:float = track.closest_meters(next)
		# Unwrap the start line in both directions so reversing cannot add laps.
		progress_m += wrapf(offset - progress_m, -length_m/2, length_m/2)
		var fraction := offset / length_m
		var right := forward(fraction).cross(Vector3.UP).normalized()
		next.y = track.sample(fraction).y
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
	var msg := str(ceili(-elapsed - 0.000001)) if elapsed<0 else ("GO!" if elapsed<0.8 else ("BOOST!" if boost>0 else ""))
	ui.update_hud(lap,rank,speed*3.6,maxf(0,elapsed),charge,minf(1,boost/1.7),msg)
	if progress_m>=3*track.length:
		state = "finish"
		var result := "PLACE %d / 4" % rank
		if trial:
			var best:float = record.get_value("trial","best",INF)
			result = "NEW BEST!" if elapsed<best else "BEST %.2f s" % best
			if elapsed<best and persist_records:
				record.set_value("trial","best",elapsed)
				record.save("user://sunberry_gp.cfg")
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
	cars[0].look_at(cars[0].position + slope_heading().rotated(Vector3.UP,-slip))
	var rev := clampf((launch_start + elapsed)*1.5 + 0.2, 0, 1) if elapsed < 0 and launch_start > 0 else 0.0
	cars[0].motion(rev, elapsed, air/HOP, spin/0.8)
	cars[0].animate(speed,steer,drift,boost>0,dt)
	marks.trace(cars[0]._wheels, track, drift and spin == 0)
