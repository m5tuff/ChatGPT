extends SceneTree

func _initialize():
	call_deferred("run")

func run():
	var front = load("res://front.tscn").instantiate()
	root.add_child(front)
	assert(front.page == "splash" and front.game == null)
	front.menu(true)
	front.screen.get_child(2).pressed.emit()
	assert(not front.sound)
	front.menu()
	for solo in [true,false]:
		front.launch(solo)
		assert(front.page == "loading" and front.caption.text == "Loading")
		while front.page == "loading": await process_frame
		assert(front.game.state == "intro" and front.game.trial == solo and not front.game.ui.sound)
		front.game.menu()
		await process_frame
		assert(front.page == "menu" and front.find_children("*","Node3D",true,false).is_empty())
	front.queue_free()
	await process_frame
	print("Menu and loading checks passed")
	var game = load("res://main.tscn").instantiate()
	root.add_child(game)
	game.ui.sound = false
	game.persist_records = false
	assert(game.state == "menu")
	assert(game.track.length > 1343 and game.track.length < 1345)
	for part in ["Shoulder", "Cedar"]:
		assert(game.track.find_child(part, true, false) is MeshInstance3D)
	var surface = game.track.find_child("Tarmac", true, false).material_override
	assert(surface.shader == preload("res://road/asphalt.gdshader"))
	assert(surface.get_shader_parameter("indirect") is Texture2D)
	assert(surface.get_shader_parameter("baked_bounce") == (RenderingServer.get_current_rendering_method() != "forward_plus"))
	var ridges: Array = game.track.find_children("Alpine ridge *","MeshInstance3D",true,false)
	assert(ridges.size() == 10)
	for ridge in ridges:
		assert(ridge.material_override.shader == preload("res://alpine.gdshader"))
		assert(ridge.material_override.get_shader_parameter("summits") is Texture2D)
	assert(game.track.find_child("Granite", true, false).material_override.shader == preload("res://outcrop.gdshader"))
	var crowns: Array = game.track.find_children("Canopy_*", "MeshInstance3D", true, false)
	assert(not crowns.is_empty())
	for group in Array(crowns) + [game.track.find_child("Spruce",true,false),game.track.find_child("Garden foliage",true,false)]:
		assert(group.material_override is ShaderMaterial)
		assert(group.material_override.shader == preload("res://canopy.gdshader"))
		assert(group.material_override.get_shader_parameter("boughs") is Texture2D)
	assert(game.score.decks.size() == 3)
	for deck in game.score.decks: assert(deck.stream.loop and deck.stream.get_length() > 180)
	assert(game.scenery.blockers.size() > 40)
	var wall = preload("res://scenery.gd")
	assert(wall.blocked(AABB(Vector3(-0.2,-0.2,-4),Vector3.ONE*0.4),Transform3D.IDENTITY,Vector3(0,0,3)))
	assert(not wall.blocked(AABB(Vector3(-2,-2,-4),Vector3.ONE*4),Transform3D.IDENTITY,Vector3(0,0,3)))
	for far_tree in game.track.find_children("Distant_*","MeshInstance3D",true,false):
		assert(far_tree.visibility_range_begin > 0 and far_tree.material_override != null)
	for driver in 4:
		assert(game.cars[driver].driver == driver)
		assert(game.cars[driver].find_child("Pilot", true, false) != null)
	game.begin_tour(false)
	for shot in 4:
		assert(game.state == "intro" and game.ui.tour_bar.visible and game.elapsed == -3)
		game._process(3.75)
	assert(game.state == "driver")
	game._process(5)
	var settled: Vector3 = game.cam.position
	game._process(1.99)
	assert(game.state == "driver" and game.cam.position.is_equal_approx(settled))
	game._process(0.01)
	assert(game.state == "race" and game.elapsed == -3)
	var minimap = game.ui.minimap
	assert(minimap.icons.size() == 4 and minimap.route[0] == minimap.route[-1])
	assert(minimap.point_at(-0.25).is_equal_approx(minimap.point_at(0.75)))
	for i in 4:
		for j in i:
			assert(minimap.icons[i].distance_to(minimap.icons[j]) >= 26)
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
	assert(game.score.lap == 1)
	for next in [2,3]:
		game.score.advance(next)
		game.score._process(0.25)
		assert(is_equal_approx(game.score.decks[next-1].volume_linear,game.score.decks[next-2].volume_linear))
		game.score._process(0.25)
		assert(not game.score.decks[next-2].playing)
	print("Tour, score and rival launch checks passed")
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
		assert(minimap.icons.size() == (1 if trial else 4))
		for frame in 16000:
			var target:Vector3 = game.track.sample((game.player.progress_m+10)/game.track.length)
			var direction:Vector3 = (target-game.cars[0].position).normalized()
			var steering := clampf(-game.player.heading.signed_angle_to(direction,Vector3.UP)*6,-1,1)
			game.step(1.0/60,steering,true,false,false)
			assert(absf(game.cars[0].position.y-game.track.sample(game.player.progress_m/game.track.length).y)<0.02)
			assert(absf(game.player.lateral)<6.2)
			if frame % 60 == 0:
				for i in minimap.icons.size():
					for j in i:
						assert(minimap.icons[i].distance_to(minimap.icons[j]) >= 31.9)
					var fraction: float = game.racers[i].progress_m / game.track.length
					assert(minimap.anchors[i].is_equal_approx(minimap.point_at(fraction)))
			if game.state=="finish": break
		assert(game.state=="finish" and game.ui.results.visible)
		print("Trial=",trial," time=",game.elapsed," place=",game.rank)
		if not trial:
			for pilot in game.pilots:
				print("Drift boosts earned ", pilot.releases)
				assert(pilot.releases > 0)
		game.menu()
		assert(game.state == "menu" and not game.ui.results.visible)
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
