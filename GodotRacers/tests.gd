extends SceneTree

func _initialize():
	call_deferred("run")

func run():
	var game = load("res://main.tscn").instantiate()
	root.add_child(game)
	game.ui.sound = false
	game.persist_records = false
	assert(game.state == "menu")
	assert(game.track.length > 1200 and game.track.length < 1300)
	assert(game.music.stream.loop and game.music.stream.get_length() > 60)
	for driver in 4:
		assert(game.cars[driver].driver == driver)
		assert(game.cars[driver].find_child("Pilot", true, false) != null)
	game.begin_tour(false)
	for shot in 4:
		assert(game.state == "intro" and not game.ui.menu.visible and game.elapsed == -3)
		game._process(3.0)
	assert(game.state == "race" and game.elapsed == -3)
	for i in 3: game.pilots[i].press_at = [-1.6,-0.6,-2.3][i]
	game.ui.sound = true
	for frame in 180: game.step(1.0/60,0,frame>=84,false,false)
	assert(game.racers[1].boost == game.player.boost and game.player.boost > 0)
	assert(game.racers[2].boost == 0 and game.racers[2].spin == 0)
	assert(game.racers[3].spin > 0 and game.racers[3].boost == 0)
	assert(game.engine.spin_sound.playing)
	var origin: Vector3 = game.cars[3].position
	for frame in 29: game.step(1.0/60,0,true,false,false)
	assert(game.cars[3].position == origin and game.racers[3].spin == 0)
	game.step(1.0/60,0,true,false,false)
	assert(game.racers[3].speed > 0)
	game.ui.sound = false
	print("Tour and rival launch checks passed")
	check_driver(game)
	check_moves(game)
	for i in 1000:
		var fraction := i / 1000.0
		var dist:float = game.track.closest_meters(game.track.sample(fraction))
		assert(absf(wrapf(dist - fraction * game.track.length, -game.track.length/2, game.track.length/2)) < 0.1)
	assert(game.track.sample(0).distance_to(game.track.sample(1)) < 0.001)
	game.start(true)
	game.elapsed = 0
	var initial:Vector3 = game.player.heading
	for i in 120: game.step(1.0/60,0,true,false,false)
	assert(game.player.heading.is_equal_approx(initial))
	var displacement:Vector3 = game.cars[0].position - game.track.sample(0)
	displacement.y = 0
	assert(displacement.cross(initial).length() < 0.01 and displacement.length() > 25)
	game.step(1.0/60,1,true,false,false)
	var turned:Vector3 = game.player.heading
	assert(not turned.is_equal_approx(initial))
	for i in 10: game.step(1.0/60,0,true,false,false)
	assert(game.player.heading.is_equal_approx(turned))
	game.start(true)
	game.elapsed = 0
	game.player.speed = 21
	for i in 49: game.step(1.0/60,1,true,false,true)
	assert(game.player.charge>0.4)
	game.step(1.0/60,0,true,false,false)
	assert(game.player.boost>0 and not game.player.drift)
	for pad in game.track.pads:
		game.player.speed = 22
		game.player.boost = 0
		game.player.progress_m = game.track.length*pad-0.1
		game.place(game.cars[0],game.player.progress_m,0,0)
		game.player.heading = game.forward(pad).slide(Vector3.UP).normalized()
		game.step(1.0/60,0,true,false,false)
		assert(game.player.boost>1)
	for trial in [true,false]:
		game.start(trial)
		assert(game.cars[1].visible != trial)
		for frame in 16000:
			var target:Vector3 = game.track.sample((game.player.progress_m+10)/game.track.length)
			var direction:Vector3 = (target-game.cars[0].position).normalized()
			var steering := clampf(-game.player.heading.signed_angle_to(direction,Vector3.UP)*6,-1,1)
			game.step(1.0/60,steering,true,false,false)
			assert(absf(game.cars[0].position.y-game.track.sample(game.player.progress_m/game.track.length).y)<0.02)
			assert(absf(game.player.lateral)<6.2)
			if game.state=="finish": break
		assert(game.state=="finish" and game.ui.results.visible)
		print("Trial=",trial," time=",game.elapsed," place=",game.rank)
		if not trial:
			for pilot in game.pilots:
				print("Drift boosts earned ", pilot.releases)
				assert(pilot.releases > 0)
		game.menu()
		assert(game.ui.menu.visible)
	print("Race checks passed")
	quit()

func bone_in_kart(kart: Node3D, rig: Skeleton3D, bone: String) -> Transform3D:
	return kart.global_transform.affine_inverse() * rig.global_transform * rig.get_bone_global_pose(rig.find_bone(bone))

func check_driver(game):
	var kart: Node3D = game.cars[0]
	var rig: Skeleton3D = kart.find_child("Skeleton3D", true, false)
	var wheel: Node3D = kart.find_child("Steering", true, false)
	assert(rig.get_bone_count() == 26)
	assert(bone_in_kart(kart, rig, "Foot.L").origin.z < -0.15)
	var grips := {}
	for hand in ["Hand.L", "Hand.R"]:
		grips[hand] = wheel.to_local(kart.to_global(bone_in_kart(kart, rig, hand).origin))
	for steer in [-1.0, -0.5, 0.5, 1.0]:
		kart.animate(20, steer, false, false, 1.0)
		assert(bone_in_kart(kart, rig, "Spine").basis.y.x * steer > 0.04)
		assert(wheel.basis.x.y * steer < -0.08)
		for hand in grips:
			var wrist := kart.to_global(bone_in_kart(kart, rig, hand).origin)
			assert(wheel.to_local(wrist).distance_to(grips[hand]) < 0.01)
	game.start(true)
	game.elapsed = 0
	game.player.speed = 6
	game.step(1.0/60, 0, false, true, false)
	assert(game.player.speed > 0 and bone_in_kart(kart, rig, "Head").basis.z.z < -0.9)
	for i in 60: game.step(1.0/60, 0, false, true, false)
	assert(game.player.speed < 0 and game.player.progress_m < 0)
	assert(bone_in_kart(kart, rig, "Head").basis.z.z > 0.15)
	for i in 120: game.step(1.0/60, 0, false, false, false)
	assert(game.player.speed == 0 and bone_in_kart(kart, rig, "Head").basis.z.z < -0.99)
	print("Driver checks passed")

func check_moves(game):
	assert(game.engine.motor.stream.loop_mode == AudioStreamWAV.LOOP_FORWARD)
	assert(game.engine.tires.stream.loop_mode == AudioStreamWAV.LOOP_FORWARD)
	assert(game.engine.motor.stream.loop_end > 0)
	game.engine.drive(0.5, 0, true, true, false, 0, 0)
	assert(game.engine.motor.pitch_scale > 2.0)
	game.engine.drive(0.5, 22, true, false, false, 0.6, 0)
	assert(game.engine.tires.volume_db > -20)
	var dt := 1.0 / 60
	for delay in [30, 60, 85, 130]:
		game.start(true)
		var heading: Vector3 = game.player.heading
		for i in 180:
			game.step(dt, 0, i >= delay, false, false)
		assert((game.player.boost > 0) == (delay in [60,85]))
		assert((game.player.spin > 0) == (delay == 30))
		if delay == 30:
			var start_pos: Vector3 = game.cars[0].position
			for i in 29: game.step(dt, 1, true, false, true)
			assert(game.cars[0].position == start_pos and game.player.speed == 0)
		for i in 50: game.step(dt, 0, true, false, false)
		assert(game.player.heading.is_equal_approx(heading) and game.player.spin == 0)
	game.start(true)
	game.elapsed = 0
	game.player.speed = 18
	game.ui.sound = true
	for hop in 2:
		game.step(dt, 0, true, false, true)
		assert(game.player.air > 0 and not game.player.drift)
		assert(game.engine.suspension.stream == preload("res://hop.wav"))
		for i in 24: game.step(dt, 0, true, false, false)
		assert(game.player.air == 0 and not game.player.drift)
		assert(game.engine.suspension.stream == preload("res://land.wav"))
	game.ui.sound = false
	for i in 21: game.step(dt, 1, true, false, true)
	assert(game.player.air > 0 and not game.player.drift)
	game.step(dt, 1, true, false, true)
	assert(game.player.drift and game.player.slip > 0 and game.player.slip < 0.1)
	for i in 10: game.step(dt, 1, true, false, true)
	var wide: float = game.player.slip
	for i in 12: game.step(dt, -1, true, false, true)
	assert(game.player.drift and game.player.slip > 0 and game.player.slip < wide)
	assert(game.marks.multimesh.visible_instance_count >= 4)
	game.step(dt, 0, true, false, false)
	assert(not game.player.drift and game.player.boost > 0)
	print("Launch, hop, skid and countersteer checks passed")
