extends SceneTree

func _initialize():
	call_deferred("run")

func run():
	var initial_buses := AudioServer.bus_count
	var front = load("res://front.tscn").instantiate()
	root.add_child(front)
	assert(front.page == "splash" and front.game == null)
	front.menu(true)
	front.screen.get_child(2).pressed.emit()
	assert(not front.sound)
	var canvas_size := root.get_visible_rect().size
	assert(front.buttons.size() == 5)
	assert(front.buttons[3] is CheckBox and front.buttons[3].button_pressed)
	front.buttons[3].button_pressed = false
	assert(not front.experimental_handling)
	front.buttons[3].button_pressed = true
	var quality: Label = front.buttons[2].get_child(1)
	assert(quality.text == "High" and root.scaling_3d_scale == 1.0 and root.msaa_3d == Viewport.MSAA_2X)
	for preset in [["Ultra", 1.0, Viewport.MSAA_4X], ["Low", 0.5, Viewport.MSAA_DISABLED]]:
		front.buttons[2].pressed.emit()
		assert(quality.text == preset[0] and root.scaling_3d_scale == preset[1] and root.msaa_3d == preset[2])
		assert(root.get_visible_rect().size == canvas_size)
	front.menu()
	await check_gravity(front)
	for solo in [true,false]:
		front.phone = solo
		front.buttons[1 if solo else 0].pressed.emit()
		assert(front.page == "tracks" and front.game == null)
		assert(front.buttons.size() == front.COURSE_KEYS.size() and front.notice.text.begins_with("TIME TRIAL" if solo else "RACE"))
		front.buttons[0].pressed.emit()
		assert(front.page == "loading" and front.caption.text == "Loading")
		var milestones: Array[float] = [front.progress.value]
		front.progress.value_changed.connect(func(amount: float):
			assert(amount > milestones.back())
			milestones.append(amount)
		)
		var stages := {}
		while front.page == "loading":
			var label: Label = front.loading_stage
			assert(label.text != "" and label.get_combined_minimum_size().x <= 540)
			stages[label.text] = true
			await process_frame
		for stage in ["Mapping the road", "Mapping the beach", "Mapping the boardwalk",
				"Planting trees", "Building city streets", "Applying surface materials",
				"Preparing kart 4 of 4", "Placing item boxes", "Shading landscape", "Shading trees",
				"Shading buildings", "Shading the road", "Shading karts", "Shading effects", "Ready to race!"]:
			assert(stages.has(stage))
		for stage in ["Loading trees and coastline","Loading city buildings","Loading the harbor"]:
			assert(stages.has(stage) == solo) # Only the first launch imports the models.
		assert(milestones.size() >= 30 and milestones.back() == 100)
		assert(root.scaling_3d_scale == (0.5 if solo else 1.0))
		assert(root.get_visible_rect().size == canvas_size)
		assert(front.game.state == "intro" and front.game.trial == solo and not front.game.ui.sound)
		assert(front.game.ui.experimental.button_pressed == solo)
		for racer in front.game.racers: assert((racer.original != null) == solo)
		for node in ["Tarmac","Granite","Spruce","Bay water","Beacon lens"]:
			assert(front.game.track.find_child(node,true,false).visible)
		assert(front.game.cars[1].visible == (not solo))
		if solo:
			front.game._process(15.0)
			assert(front.game.state == "driver" and front.game.cam.fov == 65.0)
			var pos: Vector3 = front.game.cars[0].position
			var heading: Vector3 = front.game.slope_heading(front.game.player)
			assert((front.game.cam.position - pos).dot(heading) > 0.0)
			front.game._process(2.0)
			var orbit_end: Transform3D = front.game.cam.transform
			assert(is_equal_approx((pos - orbit_end.origin).dot(heading), front.game.chase_rig.DISTANCE))
			front.game.chase(1.0)
			assert(front.game.cam.transform.is_equal_approx(orbit_end))
			check_touch(front.game)
			front.game.ui.set_paused(true)
			front.game.ui.experimental.button_pressed = false
			front.game.ui.set_paused(false)
		front.game.menu()
		await process_frame
		assert(front.page == "menu" and front.find_children("*","Node3D",true,false).is_empty())
		if solo:
			front.menu(true)
			quality = front.buttons[2].get_child(1)
			assert(quality.text == "Low")
			front.buttons[2].pressed.emit()
			assert(quality.text == "Medium" and root.scaling_3d_scale == 0.75 and root.msaa_3d == Viewport.MSAA_2X)
			front.buttons[2].pressed.emit()
			assert(quality.text == "High" and root.msaa_3d == Viewport.MSAA_2X)
			assert(not front.buttons[3].button_pressed)
			front.buttons[4].pressed.emit()
			assert(front.page == "menu" and root.scaling_3d_scale == 1.0)
	front.queue_free()
	await process_frame
	assert(AudioServer.bus_count == initial_buses)
	print("Menu and loading checks passed")
	var game = load("res://main.tscn").instantiate()
	root.add_child(game)
	game.ui.sound = false
	assert(game.ui.experimental.button_pressed)
	# Exercise the classic handling regression suite after checking the new default.
	game.ui.experimental.button_pressed = false
	check_grass(game.track)
	check_scenery_paint(game.track)
	var tunnel = game.tunnel_audio
	assert(game.engine.motor.bus == game.tour.beds[0].bus)
	assert(game.score.decks[0].bus != game.engine.motor.bus)
	for portal in [443,505]:
		tunnel.update(portal)
		assert(tunnel.mix>0 and tunnel.mix<1)
		tunnel.update(474)
		assert(tunnel.mix == 1)
		if not OS.has_feature("web"):
			assert(is_equal_approx(tunnel.rooms[1].wet, tunnel.rooms[0].wet*0.2))
		tunnel.update(430 if portal == 443 else 520)
		assert(tunnel.mix == 0)
	print("Tunnel audio checks passed")
	game.persist_records = false
	assert(game.state == "menu")
	assert(absf(game.track.length - 2016.0) < 1)
	assert(game.track.pads.is_empty())
	for meters in range(-34,35):
		var grid_point: Vector3 = game.track.sample(meters / game.track.length)
		assert(is_zero_approx(grid_point.y) and is_equal_approx(grid_point.z,170.0))
	for meters in 31:
		assert(is_equal_approx(game.track.half_width(-meters / game.track.length), 8.4))
	assert(game.track.half_width(258.0/1800) == 10.0)
	for i in range(1800):
		var w: float = game.track.widths[i]
		assert(w >= 7.0 and w <= 11.0 and absf(w-game.track.widths[i-1]) < 0.28)
		if (i >= 956 and i <= 1750) or (i >= 433 and i <= 515): assert(w == 7.0)
	var gaps := 0
	var was_open := false
	for i in range(710,887):
		var t:float = float(i)/game.track.sample_count
		assert(game.track.half_width(t)==11)
		var center:Vector3 = game.track.sample(t)
		var clearance:float = game.track.constrain(center,t,.85).distance_to(center)
		var is_open := clearance<0.001
		if is_open and not was_open: gaps+=1
		was_open = is_open
		if i in [720,770,820,875]: assert(clearance>2.49)
		for side in [-1,1]:
			var lane:Vector3 = center+game.forward(t).cross(Vector3.UP)*5.6*side
			assert(game.track.constrain(lane,t,.85).is_equal_approx(lane))
	assert(gaps==3)
	for midpoint in [747,798,849]:
		for side in [-1,1]:
			for step in range(-36,37):
				var t:float = (midpoint+step*.25)/game.track.sample_count
				var pos:Vector3 = game.track.sample(t)+game.forward(t).cross(Vector3.UP)*side*step*.155
				assert(game.track.constrain(pos,t,.85).is_equal_approx(pos))
	assert(game.track.find_child("Beacon gulls",true,false) == null)
	print("Three two-way campus crossings passed")
	assert(game.track.find_children("Dock crane *","MeshInstance3D",true,false).size() == 3)
	for part in ["Garden gallery 745","Garden gallery 753","Garden gallery 773","Garden gallery 774","Sky garden","Bay flower island","Bay cafe terraces","Pinecrest guardian","Guardian hydrangeas","Tunnel garden","Mill wildflowers","Mill shallows","Watermill","Mill footbridge","Mill spray 0","Mill spray 1","Mill chimney plume","Mill storm drains","Mill viaduct","Mill lanterns","Beacon lens", "Keepers landing", "Falls ledge", "Beacon reef", "Beacon falls", "Bay water", "Greenway splitter", "Freight gate", "Pipe bridge", "Shoulder", "Cedar", "Pier regatta", "Midway crown", "Midway lamps", "Midway arrows", "Pier roller coaster", "Pier garlands", "Pier bulbs", "Pier boulevard", "Sunset Live", "Festival LEDs", "Festival pier", "Promenade festival audience",
			"Port rising tower", "Port lattice crane", "Northern freighter", "Western freighter"]:
		assert(game.track.find_child(part, true, false) is MeshInstance3D)
	# The children's coaster belongs on the 18 m concession deck behind the shops.
	var ride: MeshInstance3D = game.track.find_child("Pier roller coaster", true, false)
	var ride_bounds := ride.global_transform * ride.get_aabb()
	assert(ride_bounds.position.y >= 0 and ride_bounds.size.y < 10)
	var seam := PackedVector3Array()
	for i in range(1575,1600):
		seam.append(game.track._park_point(i,game.track.quay_width(float(i)/game.track.sample_count)))
	for vertex in ride.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]:
		var point: Vector3 = ride.global_transform * vertex
		var distance := INF
		var offset := 0.0
		for i in range(seam.size()-1):
			var along := seam[i+1]-seam[i]
			var delta := point-Geometry3D.get_closest_point_to_segment(point,seam[i],seam[i+1])
			if delta.length_squared() < distance:
				distance = delta.length_squared()
				offset = delta.dot(along.cross(Vector3.UP).normalized())
		assert(offset > 7 and offset < 18)
	var arcade = game.track.find_child("Avenue ENGINEERING 773", true, false)
	assert(arcade.material_override is ShaderMaterial and arcade.material_override.shader == preload("res://campus.gdshader"))
	# Turn each rotor without moving the hub or the building under it.
	var mills = game.scenery
	assert(mills.rotors.size() == 5)
	var before := {}
	for rotor in mills.rotors:
		before[rotor.name] = rotor.global_transform
	var house: Node3D = game.track.find_child("Watermill",true,false)
	var fixed := house.global_transform
	mills.turn_mills(0.5)
	for rotor in mills.rotors:
		var old: Transform3D = before[rotor.name]
		assert(rotor.global_position.is_equal_approx(old.origin))
		assert(rotor.global_basis.z.is_equal_approx(old.basis.z))
		assert(not rotor.global_basis.x.is_equal_approx(old.basis.x))
	assert(house.global_transform.is_equal_approx(fixed))
	var viaduct: AABB = game.track.find_child("Mill viaduct",true,false).get_aabb()
	var high_pass: AABB = game.track.find_child("Pinecrest high pass",true,false).get_aabb()
	assert(high_pass.end.z < viaduct.position.z and high_pass.end.y > viaduct.end.y)
	var stream: AABB = game.track.find_child("Mill stream",true,false).get_aabb()
	assert(viaduct.end.z < stream.position.z and viaduct.end.y > stream.end.y)
	var drains: AABB = game.track.find_child("Mill storm drains",true,false).get_aabb()
	var crossing: Vector3 = game.track.sample(526.0/game.track.sample_count)
	assert(drains.end.y < crossing.y)
	for side in [-1,1]:
		assert(drains.has_point(crossing+Vector3(0,-2,side*10)))
	assert(game.track.find_child("Guardian light",true,false).material_override.emission_enabled)
	assert(game.track.find_child("Mill stream",true,false).material_override.get_shader_parameter("mill_race"))
	var lens = game.track.find_child("Beacon lens", true, false)
	assert(lens.material_override.emission_enabled)
	var falls = game.track.find_child("Beacon falls", true, false)
	assert(falls.material_override.shader == preload("res://waterfall.gdshader"))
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
		check_wind_cards(group.mesh)
	assert(game.score.decks.size() == 3)
	for deck in game.score.decks: assert(deck.stream.loop and deck.stream.get_length() > 180)
	assert(game.scenery.blockers.size() > 40)
	var wall = preload("res://scenery.gd")
	assert(wall.blocked(AABB(Vector3(-0.2,-0.2,-4),Vector3.ONE*0.4),Transform3D.IDENTITY,Vector3(0,0,3)))
	assert(not wall.blocked(AABB(Vector3(-2,-2,-4),Vector3.ONE*4),Transform3D.IDENTITY,Vector3(0,0,3)))
	for far_tree in game.track.find_children("Distant_*","MeshInstance3D",true,false):
		assert(far_tree.visibility_range_begin > 0 and far_tree.material_override != null)
		check_wind_cards(far_tree.mesh)
	for driver in 4:
		assert(game.cars[driver].driver == driver)
		assert(game.cars[driver].find_child("Pilot", true, false) != null)
	var threshold: float = root.mesh_lod_threshold
	var distance: float = game.sun.directional_shadow_max_distance
	var race_sun := Vector3(-33, 10, 0)
	assert(game.sun.rotation_degrees.is_equal_approx(race_sun))
	game.begin_tour(false)
	assert(game.grid_lights.size() == 2)
	for lamp in game.grid_lights: assert(lamp.visible)
	var paint_vertices: PackedVector3Array = game.track.get_node("Start brackets").mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
	assert(paint_vertices.size() == 24)
	var grid_gap: float = game.cars[0].position.distance_to(game.cars[1].position)
	for slot in 4:
		var racer = game.racers[slot]
		var paint_center := (paint_vertices[slot*6] + paint_vertices[slot*6+2])*0.5
		assert(paint_center.distance_to(racer.car.position + racer.heading*2.16) < 0.03)
		assert(is_equal_approx(racer.progress_m, -5.0 - slot * 2.2))
		assert(is_equal_approx(racer.lateral, (slot - 1.5) * 3.08))
		if slot > 0:
			assert(absf(game.cars[slot].position.distance_to(game.cars[slot-1].position) - grid_gap) < 0.04)
	assert(root.mesh_lod_threshold < threshold and game.sun.directional_shadow_max_distance > distance)
	assert(game.tour.TITLES.size()==5 and game.tour.SECONDS*5==15)
	var inland := [Vector3.FORWARD, Vector3.LEFT, Vector3.FORWARD, Vector3.FORWARD, Vector3.FORWARD]
	for shot in 5:
		assert(game.state == "intro" and game.ui.tour_bar.visible and game.elapsed == -3)
		assert(int(game.tour.time/game.tour.SECONDS) == shot)
		assert(game.ui.tour_bar.visible and game.ui.tour_bar.get_child_count() == 1)
		assert(game.ui.tour_bar.get_child(0).text.to_lower().contains("skip"))
		for frame in 16:
			assert(game.tour.leaves.visible and game.tour.leaves.multimesh.mesh == game.leaves.mesh)
			var visible_leaves := 0
			var leaves: MultiMesh = game.tour.leaves.multimesh
			for i in leaves.visible_instance_count:
				# The headless rendering server returns identity for GPU instance reads.
				var pos: Vector3 = game.tour.leaves.leaf_transform(
					game.track, shot, frame*game.tour.SECONDS/16, i, leaves.visible_instance_count
				).origin
				var next_pos: Vector3 = game.tour.leaves.leaf_transform(
					game.track, shot, (frame+1)*game.tour.SECONDS/16, i, leaves.visible_instance_count
				).origin
				assert((next_pos - pos).dot(inland[shot]) > 0.0)
				if DisplayServer.get_name() != "headless":
					assert(pos.is_equal_approx(leaves.get_instance_transform(i).origin))
				var t: float = game.track.closest_meters(pos)/game.track.length
				var height: float = pos.y - game.track.surface_y(pos,t)
				assert(height > 0.1 and height < 2.1)
				if game.cam.is_position_in_frustum(pos): visible_leaves += 1
			assert(visible_leaves >= 6)
			assert(game.sun.rotation_degrees.is_equal_approx(race_sun))
			if shot==0:
				assert(game.cam.is_position_in_frustum(Vector3(160,34,215)))
				assert(game.cam.is_position_in_frustum(Vector3(160,0,215)))
			if shot==1:
				assert(game.cam.is_position_in_frustum(Vector3(96,63,-267)))
				assert(game.cam.is_position_in_frustum(Vector3(104,43,-241)))
				assert(game.cam.is_position_in_frustum(Vector3(96,22,-119)))
				assert(game.cam.is_position_in_frustum(Vector3(155,24,-148)))
			if shot==2:
				assert(game.cam.position.y>10 and game.cam.fov == 53)
				assert(game.cam.is_position_in_frustum(game.track.sample(790.0/1800)+Vector3.UP*6))
			if shot==3:
				assert(game.cam.is_position_in_frustum(Vector3(-262,18,198)))
				assert(game.cam.is_position_in_frustum(ride_bounds.get_center()))
				var view:Vector3 = -game.cam.global_basis.z
				assert(view.dot(game.forward(1574.0/1800))>0.9)
			game._process(game.tour.SECONDS/16)
	assert(game.state == "driver" and game.cam.fov == 43.0)
	assert(not game.tour.leaves.visible)
	assert(game.sun.rotation_degrees.is_equal_approx(race_sun))
	assert(root.mesh_lod_threshold == threshold and game.sun.directional_shadow_max_distance == distance)
	game._process(2)
	assert(game.cam.fov == 62.0)
	var settled: Vector3 = game.cam.position
	game._process(1.99)
	assert(game.state == "driver" and game.cam.position.is_equal_approx(settled))
	game._process(0.01)
	assert(game.state == "race" and game.elapsed == -3 and game.ui.message_label.text == "3")
	assert(game.sun.rotation_degrees.is_equal_approx(race_sun))
	var minimap = game.ui.minimap
	assert(minimap.icons.size() == 4 and minimap.route[0] == minimap.route[-1])
	assert(minimap.point_at(-0.25).is_equal_approx(minimap.point_at(0.75)))
	var road_vertices: PackedVector2Array = minimap.ribbon.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
	for i in minimap.SAMPLES:
		var width := road_vertices[i*8+3].distance_to(road_vertices[i*8+4])+1
		var t: float = float(i)/minimap.SAMPLES
		assert(absf(width-(game.track.half_width(t)+game.track.right_width(t))*3/7)<0.001)
	assert(minimap.draw_order == [3,2,1,0])
	assert(minimap.icons[0].distance_to(minimap.icons[1]) < 1)
	var escape := InputEventAction.new()
	escape.action = "ui_cancel"
	escape.pressed = true
	game.ui._input(escape)
	assert(paused and game.ui.pause_overlay.visible and not game.can_process())
	game.ui.resume.pressed.emit()
	assert(not paused and game.state == "race")
	game.ui._input(escape)
	game.ui._exit_race()
	assert(not paused and game.state == "menu")
	game.ui.sound = true
	game.start(false)
	assert(game.ui.message_label.text == "3")
	assert(game.score.signal_player.stream == preload("res://soundtrack/tick.wav"))
	for i in 3: game.pilots[i].press_at = [-1.6,-0.6,-2.3][i]
	for frame in 180:
		if frame % 60 == 0: game.score.signal_player.stream = null
		game.step(1.0/60,0,frame>=84,false,false)
		if frame%60 != 59:
			assert(game.score.signal_player.stream == null)
		elif frame < 179:
			assert(game.score.signal_player.stream == preload("res://soundtrack/tick.wav"))
		assert(game.ui.message_label.text == ["3","2","1","GO!"][floori((frame+1)/60.0)])
	assert(game.score.signal_player.stream == preload("res://soundtrack/go.wav"))
	for lamp in game.grid_lights: assert(not lamp.visible)
	assert(game.racers[1].boost == game.player.boost and game.player.boost > 0)
	assert(game.racers[2].boost == 0 and game.racers[2].spin == 0)
	assert(game.racers[3].spin > 0 and game.racers[3].boost == 0)
	for racer in game.racers:
		assert(racer.car._jets.size() == 2)
		for jet in racer.car._jets:
			assert(jet.emitting == (racer.boost > 0) and jet.get_parent() == racer.car.model)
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
	assert(game.leaves.is_visible_in_tree())
	for frame in 120: game.step(1.0/60,0,true,false,false)
	for jet in game.player.car._jets: assert(not jet.emitting)
	print("Tour, score and rival launch checks passed")
	for solo in [true,false]:
		game.start(solo)
		game.elapsed = 1
		for point in [[0,1],[1,2],[-1,2],[1,2],[2,3],[-2,3],[2,3]]:
			game.player.progress_m = abs(point[0])*game.track.length + (-2.0 if point[0]<0 else 2.0)
			game.place(game.cars[0],game.player.progress_m,0,0)
			game.step(1.0/60,0,false,false,false)
			assert(game.ui.lap_label.text == "LAP %d / 3" % point[1])
			assert(game.state == "race")
	print("Lap rollback and recrossing checks passed")
	check_driver(game)
	check_moves(game)
	check_bay(game)
	check_items(game)
	check_impacts_and_rewards(game)
	for i in 1000:
		var fraction := i / 1000.0
		var dist:float = game.track.closest_meters(game.track.sample(fraction))
		assert(absf(wrapf(dist - fraction * game.track.length, -game.track.length/2, game.track.length/2)) < 0.1)
	assert(game.track.sample(0).distance_to(game.track.sample(1)) < 0.001)
	game.start(true)
	assert(game.player.progress_m == 0 and game.player.lateral == 0)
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
	for i in 68: game.step(1.0/60,1,true,false,true)
	assert(game.player.charge>0.4)
	game.step(1.0/60,0,true,false,false)
	assert(game.player.boost>0 and not game.player.drift)
	# Verify the former pad locations behave like ordinary asphalt.
	for index in [156,516,912,1176,1488]:
		var pad: float = float(index)/game.track.sample_count
		game.player.speed = 22
		game.player.boost = 0
		game.player.progress_m = game.track.length*pad-0.1
		game.place(game.cars[0],game.player.progress_m,0,0)
		game.player.heading = game.forward(pad).slide(Vector3.UP).normalized()
		game.step(1.0/60,0,true,false,false)
		assert(game.player.boost == 0)
	check_original(game)
	for variant in 3:
		var trial := variant == 0
		game.ui.experimental.button_pressed = variant == 2
		game.start(trial)
		assert(game.cars[1].visible != trial)
		assert(minimap.icons.size() == (1 if trial else 4))
		for frame in 16000:
			var ahead:float = (game.player.progress_m+10)/game.track.length
			var target:Vector3 = game.track.sample(ahead)+game.forward(ahead).cross(Vector3.UP)*game.track.campus_lane(ahead,0)
			var direction:Vector3 = (target-game.cars[0].position).normalized()
			var steering := clampf(-game.player.heading.signed_angle_to(direction,Vector3.UP)*6,-1,1)
			game.step(1.0/60,steering,true,false,false)
			assert(absf(game.cars[0].position.y-game.track.sample(game.player.progress_m/game.track.length).y)<0.02)
			assert(absf(game.player.lateral)<game.track.half_width(game.player.progress_m/game.track.length)-0.8)
			if frame % 60 == 0:
				for i in minimap.icons.size():
					assert(minimap.draw_order.back() == 0)
					if i > 0 and i < minimap.draw_order.size()-1:
						assert(game.racers[minimap.draw_order[i-1]].progress_m <= game.racers[minimap.draw_order[i]].progress_m)
					var fraction: float = game.racers[i].progress_m / game.track.length
					assert(minimap.icons[i].is_equal_approx(minimap.point_at(fraction)))
			if game.state=="finish": break
		assert(game.state=="finish" and game.ui.results.visible)
		print("Experimental=",variant == 2," Trial=",trial," time=",game.elapsed," place=",game.rank)
		if not trial:
			for pilot in game.pilots:
				print("Drift boosts earned ", pilot.releases)
				assert(pilot.releases > 0)
		game.menu()
		assert(game.state == "menu" and not game.ui.results.visible)
	print("Race checks passed")
	quit()

func check_wind_cards(mesh: Mesh):
	var arrays := mesh.surface_get_arrays(0)
	var colors: PackedColorArray = arrays[Mesh.ARRAY_COLOR]
	var triangles: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
	assert(colors.size() == mesh.surface_get_array_len(0))
	var varied := false
	for i in range(0, triangles.size(), 3):
		# Adjacent triangles in a connected plane must agree at every vertex.
		var phase := colors[triangles[i]]
		assert(phase == colors[triangles[i+1]] and phase == colors[triangles[i+2]])
		if phase != colors[0]: varied = true
	assert(varied)

func check_scenery_paint(track: Node3D):
	var palette := preload("res://scenery_finish.gd").new()
	var lens := track.find_child("Beacon lens", true, false) as MeshInstance3D
	var src := lens.material_override.duplicate() as StandardMaterial3D
	src.cull_mode = BaseMaterial3D.CULL_DISABLED
	var lamp := palette.shared(src) as ShaderMaterial
	assert(lamp and lamp == palette.shared(src))
	assert(lamp.get_shader_parameter("glow") == src.emission)
	assert(is_equal_approx(lamp.get_shader_parameter("intensity"), src.emission_energy_multiplier))
	var sign := src.duplicate() as StandardMaterial3D
	sign.albedo_texture = preload("res://landmarks_bay_flags.png")
	sign.emission_texture = sign.albedo_texture
	sign.emission_operator = BaseMaterial3D.EMISSION_OP_MULTIPLY
	var banner := palette.shared(sign) as ShaderMaterial
	assert(banner.shader == lamp.shader and banner.get_shader_parameter("glow_from_atlas"))
	assert(banner.get_shader_parameter("multiply_glow"))
	var separate := sign.duplicate() as StandardMaterial3D
	separate.emission_texture = preload("res://landmarks_bay_gold.png")
	assert(palette.shared(separate) == separate)
	var cutout := sign.duplicate() as StandardMaterial3D
	cutout.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
	assert(palette.shared(cutout) == cutout)

func check_grass(track: Node3D):
	var shader := preload("res://grass.gdshader")
	var shoulder := track.find_child("Shoulder",true,false) as MeshInstance3D
	var median := track.find_child("Greenway 720",true,false) as MeshInstance3D
	var verge := shoulder.get_active_material(0) as ShaderMaterial
	var lawn := median.get_active_material(0) as ShaderMaterial
	assert(verge.shader == shader and lawn.shader == shader)
	assert(verge.get_shader_parameter("strands") == preload("res://strand_bump.png"))
	assert(verge.get_shader_parameter("cells") == preload("res://grass_cells.png"))
	assert(verge.get_shader_parameter("shoulder") and not lawn.get_shader_parameter("shoulder"))
	assert(lawn.get_shader_parameter("height_m") < verge.get_shader_parameter("height_m"))
	var island := track.find_child("Sunberry",true,false) as MeshInstance3D
	var meadows := 0
	for i in island.mesh.get_surface_count():
		var base := island.mesh.surface_get_material(i) as StandardMaterial3D
		if base.resource_name == "Wild meadow":
			var grass := island.get_active_material(i) as ShaderMaterial
			assert(grass.shader == shader and grass.get_shader_parameter("ground_texture") == base.albedo_texture)
			meadows += 1
		else:
			assert(island.get_active_material(i) == base)
	assert(meadows == 1)
	print("Grass material checks passed")

func bone_in_kart(kart: Node3D, rig: Skeleton3D, bone: String) -> Transform3D:
	return kart.global_transform.affine_inverse() * rig.global_transform * rig.get_bone_global_pose(rig.find_bone(bone))

# Check the packing assumptions of the shared browser shader even in native CI.
func check_web_finishes(game):
	for kart in game.cars:
		var checked := 0
		for part in kart.model.find_children("*", "MeshInstance3D", true, false):
			for i in part.mesh.get_surface_count():
				var src := part.mesh.surface_get_material(i) as StandardMaterial3D
				if not src: continue
				assert(src.roughness_texture == src.metallic_texture)
				if src.metallic_texture:
					assert(src.roughness_texture_channel == BaseMaterial3D.TEXTURE_CHANNEL_GREEN)
					assert(src.metallic_texture_channel == BaseMaterial3D.TEXTURE_CHANNEL_BLUE)
				if src.ao_enabled:
					assert(src.ao_texture_channel == BaseMaterial3D.TEXTURE_CHANNEL_RED)
				if src.emission_texture:
					assert(src.emission_operator == BaseMaterial3D.EMISSION_OP_MULTIPLY)
				var lacquer := src.resource_name in ["Tangerine", "Bonnet"]
				var paint: ShaderMaterial = kart.web_finish(src, lacquer)
				assert(paint.shader == preload("res://karts/finish.gdshader"))
				assert(paint.get_shader_parameter("baked") == src.ao_enabled)
				assert(paint.get_shader_parameter("secondary_uv") == src.ao_on_uv2)
				assert(paint.get_shader_parameter("relief") == src.normal_texture)
				assert(is_equal_approx(paint.get_shader_parameter("coat"), 0.35 if lacquer else 0.0))
				checked += 1
		assert(checked > 0)

func check_driver(game):
	check_web_finishes(game)
	var kart: Node3D = game.cars[0]
	var rig: Skeleton3D = kart.find_child("Skeleton3D", true, false)
	var wheel: Node3D = kart.find_child("Steering", true, false)
	for part in kart.model.find_children("*", "MeshInstance3D", true, false):
		if not part.name.begins_with("Tire") and part.name not in ["Suit", "Jaw", "Chassis", "Steering"]:
			continue
		for i in part.mesh.get_surface_count():
			var material := part.get_active_material(i) as BaseMaterial3D
			var receives_ao: bool = not part.name.begins_with("Tire")
			assert(material.ao_enabled == receives_ao)
			assert((material.ao_texture != null) == receives_ao)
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
	var volume: float = game.engine.motor.volume_linear
	game.engine.drive(0.0, 0, true, true, false, 0, 0, true)
	assert(is_equal_approx(game.engine.motor.volume_linear,volume*0.5))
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
		for i in 14: game.step(dt, 0, true, false, false)
		assert(game.cars[0]._glitter.visible)
		assert(game.player.air == 0 and not game.player.drift)
		assert(game.engine.suspension.stream == preload("res://land.wav"))
	game.ui.sound = false
	for i in 14: game.step(dt, 1, true, false, true)
	assert(game.player.air > 0 and not game.player.drift)
	game.step(dt, 1, true, false, true)
	assert(game.player.drift and game.player.slip > 0 and game.player.slip < 0.1)
	assert(game.marks.multimesh.visible_instance_count == 4)
	for i in 10: game.step(dt, 1, true, false, true)
	for i in 4:
		var wheel: Vector3 = game.cars[0]._wheels[i].global_position
		var point: Vector3 = game.marks.previous[i]
		assert(Vector2(point.x,point.z).distance_to(Vector2(wheel.x,wheel.z)) < 0.001)
		if DisplayServer.get_name() != "headless":
			var mark: Transform3D = game.marks.multimesh.get_instance_transform(game.marks.cursor-4+i)
			var lead := (mark.origin - mark.basis.z*0.5 - point).dot(-mark.basis.z.normalized())
			assert(is_equal_approx(lead,0.14) or absf(lead-0.14)<0.001)
	var wide: float = game.player.slip
	for i in 12: game.step(dt, -1, true, false, true)
	assert(game.player.drift and game.player.slip > 0 and game.player.slip < wide)
	assert(game.marks.multimesh.visible_instance_count >= 4)
	for i in 22: game.player.update_slide(game,dt,true)
	game.step(dt, 0, true, false, false)
	assert(not game.player.drift and game.player.boost > 0)
	print("Launch, hop, skid and countersteer checks passed")

func check_impacts_and_rewards(game):
	var dt := 1.0/60
	game.start(false)
	var a = game.player
	var b = game.racers[1]
	a.speed = 25
	b.speed = 23
	b.lateral = a.lateral
	game.place(b.car,b.progress_m,b.lateral,0)
	var first: Vector3 = a.heading
	var second: Vector3 = b.heading
	game.separate_karts()
	assert(a.heading == first and b.heading == second and a.speed == 25 and b.speed == 23)
	assert(a.car._glitter.visible and b.car._glitter.visible)
	assert(is_equal_approx(absf(a.lateral-b.lateral),1.6))
	a.heading = Vector3.RIGHT
	for i in 30: a.glance(Vector3.RIGHT,1,dt)
	assert(is_equal_approx(a.speed,23) and is_equal_approx(a.heading.x,-sin(deg_to_rad(5))))
	for ticks in [41,42,85,86,129,130]:
		game.start(true)
		var r = game.player
		r.speed = 21
		r.steer = 1
		for i in ticks+14: r.update_slide(game,dt,true)
		r.update_slide(game,dt,false)
		assert(r.boost == {41:0,42:0.9,85:0.9,86:1.3,129:1.3,130:1.7}[ticks])
	print("Contact and drift rewards passed")

func check_items(game):
	var dt := 1.0/60
	game.start(false)
	var kit = game.items
	assert(kit.rows.size() == 4)
	var slot = kit.slots[0]
	var last := 0
	for cycle in 50:
		var seen := {}
		for j in 4:
			var kind: int = slot.draw_item()
			assert(kind != last and not seen.has(kind))
			seen[kind] = true
			last = kind
	for index in kit.ROWS:
		game.start(false)
		game.player.progress_m = index*game.track.length/game.track.sample_count
		game.player.lateral = 0
		game.place(game.cars[0],game.player.progress_m,0,0)
		kit.tick(dt)
		var winner: int = slot.pending
		assert(winner > 0 and slot.kind == 0 and kit.hud._kind == 5)
		assert(kit.cooldowns.size() == 1)
		for j in 68: kit.tick(dt)
		assert(slot.pending == 0 and slot.kind == winner)
	game.start(false)
	kit.grant(0,kit.TURBO)
	assert(game.player.boost == 0)
	kit.control(dt,true)
	game.elapsed = 1
	for j in 599:
		game.player.drive(game,1,dt,0,true,false,false)
		kit.tick(dt)
	assert(game.player.boost > 0 and slot.kind == kit.EMPTY)
	kit.tick(dt)
	assert(slot.kind == kit.EMPTY)
	game.start(false)
	var r = game.player
	r.speed = 26
	kit.hit(0)
	assert(r.speed == 13)
	for j in 120:
		r.drive(game,1,dt,1,true,false,true)
		game.grid(dt,0)
		if j in [59,95,119]:
			assert(absf(r.car.model.position.y)<0.001 and r.speed < 0.001)
		if j < 119: assert(r.damage > 0)
	assert(r.damage == 0 and r.heading.dot(game.forward(r.progress_m/game.track.length))>0.99)
	game.start(false)
	game.elapsed = 1
	kit.grant(0,kit.HAND)
	for i in [1,2]:
		game.cars[i].position = game.cars[0].to_global(Vector3(i*2-3,0,-6))
	kit.control(dt,true)
	assert(slot.kind == kit.EMPTY)
	kit.control(dt,false)
	assert(slot.arm.reach == 4 and slot.arm.anchor == Vector3.INF)
	for j in 35: kit.tick(dt)
	assert(game.racers[1].damage > 0 and game.racers[2].damage > 0)
	assert(game.player.dash_left == 0 and not slot.arm.hand.visible)
	for frames in [30,60,90]:
		game.start(false)
		kit.grant(0,kit.HAND)
		for j in frames: kit.control(dt,true)
		kit.control(dt,false)
		assert(is_equal_approx(slot.arm.reach,40 if frames==30 else 80))
		for j in 75: kit.tick(dt)
		assert(game.player.speed == 0 and slot.arm.phase == kit.Arm.IDLE)
	var trunk := Vector3(162.485,13.865,9.067)
	var from_road:Vector3 = game.track.sample(254.0/1800)+Vector3.UP*1.25
	assert(game.track.grapple_point(from_road,from_road.direction_to(trunk),40).is_equal_approx(trunk))
	# Shoot through a kart and snap to the seafront lamp beside the grid.
	game.start(false)
	var lamp := Vector3(2.1,1.7,181.41)
	assert(game.track.anchors.has(lamp))
	game.player.heading = (lamp-game.cars[0].position).slide(Vector3.UP).normalized()
	game.cars[1].position = game.cars[0].position+game.player.heading*4
	kit.grant(0,kit.HAND)
	for j in 60: kit.control(dt,true)
	kit.control(dt,false)
	assert(slot.arm.anchor.distance_to(lamp)<0.1)
	for j in 16: kit.tick(dt)
	assert(game.racers[1].damage and slot.arm.phase == kit.Arm.PULL)
	assert(game.player.speed == game.Racer.DASH_SPEED)
	# A fresh pickup survives both the charge and the release of the previous arm.
	for item in [kit.HAND,kit.TURBO]:
		game.start(false)
		game.player.progress_m = kit.ROWS[0]*game.track.length/game.track.sample_count
		game.player.lateral = 0
		game.place(game.cars[0],game.player.progress_m,0,0)
		kit.grant(0,item)
		kit.control(dt,true)
		kit.tick(dt)
		var fresh:int = slot.pending
		assert(fresh != 0 and slot.kind == kit.EMPTY)
		for j in 70:
			kit.control(dt,true)
			kit.tick(dt)
		assert(slot.kind == fresh)
		kit.control(dt,false)
		assert(slot.kind == fresh)
		if item == kit.TURBO: assert(game.player.boost > 0)
	game.start(false)
	kit.grant(0,kit.BALL)
	kit.fire(0,-1)
	var shot = kit.shots[0]
	shot.velocity = game.player.heading.cross(Vector3.UP)*40
	for j in 120:
		assert(not kit.advance(shot,dt))
	assert(shot.strikes >= 3 and shot.deflate <= 0)
	for j in 479: assert(not kit.advance(shot,dt))
	assert(shot.deflate <= 0 and not shot.physics.bursts.is_empty())
	for j in 27: kit.tick(dt)
	assert(kit.shots.is_empty())
	game.start(false)
	kit.grant(0,kit.BALL)
	game.cars[1].position = game.cars[0].position+game.player.heading*6
	kit.control(dt,true)
	for j in 10: kit.tick(dt)
	assert(game.racers[1].damage > 0 and kit.shots.size() == 1)
	game.start(false)
	kit.grant(0,kit.ROCKET)
	game.elapsed = 1
	game.player.speed = 15
	var old_heading:Vector3 = game.player.heading
	game.step(dt,1,true,false,true,true)
	assert(game.player.air > 0 and game.player.heading != old_heading)
	game.step(dt,0,true,false,false,false)
	assert(kit.shots.size()==1 and kit.shots[0].target == -1)
	assert(kit.shots[0].velocity.normalized().dot(game.player.heading)>0.99)
	assert(slot.ammo == 2)
	# Continuous sight required even after the timer fills.
	game.start(false)
	kit.grant(0,kit.ROCKET)
	var front:Vector3 = game.cars[0].position+game.player.heading*16
	game.cars[1].position = front
	for j in 120: kit.control(dt,true)
	assert(slot.target == 1 and slot.tracking == 2)
	game.cars[1].position = front+Vector3.RIGHT*60
	kit.control(dt,true)
	assert(slot.tracking == 0 and slot.target == -1)
	game.cars[1].position = front
	for j in 120: kit.control(dt,true)
	kit.control(dt,false)
	assert(kit.shots[0].target == 1)
	game.cars[2].position = front+Vector3.BACK*0.7
	for j in 20: kit.tick(dt)
	assert(game.racers[1].damage > 0 and game.racers[2].damage == 0)
	assert(not kit.bursts.is_empty())
	for j in 2:
		kit.control(dt,true)
		kit.control(dt,false)
		assert(kit.shots[-1].target == -1)
	assert(slot.kind == kit.EMPTY and slot.ammo == 0)
	# The median blocks line of sight and both ballistic and homing rockets.
	for guided in [false,true]:
		game.start(false)
		var t:float = 721.0/game.track.sample_count
		game.place(game.cars[0],t*game.track.length,-5,0)
		game.place(game.cars[1],(t+0.01)*game.track.length,5,0)
		game.player.progress_m = t*game.track.length
		game.player.heading = (game.cars[1].position-game.cars[0].position).slide(Vector3.UP).normalized()
		assert(not kit.visible_target(0,1))
		kit.grant(0,kit.ROCKET)
		kit.fire(0,1 if guided else -1)
		for j in 23: kit.tick(dt)
		assert(kit.shots.is_empty() and not kit.bursts.is_empty() and not game.racers[1].damage)
	game.start(true)
	game.elapsed = 1
	game.player.heading *= -1
	game.step(dt,0,false,false,false)
	assert(game.ui.wrong_way.visible)
	game.player.heading *= -1
	game.step(dt,0,false,false,false)
	assert(not game.ui.wrong_way.visible)
	game.start(true)
	assert(not kit.rows[0].visible and kit.shots.is_empty())
	assert(kit.hidden_boxes.size() == 2 and not kit.hidden_boxes[0].visible)
	for prize in game.track.park_prizes():
		game.start(false)
		var t: float = game.track.closest_meters(prize)/game.track.length
		assert(game.track.constrain(prize,t,0.85).is_equal_approx(prize))
		game.player.progress_m = t*game.track.length
		game.cars[0].position = prize
		game.player.move(game,dt,t)
		kit.tick(dt)
		assert(slot.pending and game.player.lateral > 28)
	print("Park, pickups, aim, impacts and recovery passed")

func check_bay(game):
	game.start(true)
	game.elapsed = 1
	var dt := 1.0/60
	var road = game.track
	var r = game.player
	for point in road.bridge:
		var t: float = road.closest_meters(point)/road.length
		assert(road.on_bridge(point) and not road.is_water(point,t))
		assert(road.constrain(point,t,0.85).distance_to(point)<0.02)
		assert(absf(road.surface_y(point,t)-point.y)<0.02)
	# Both green approaches carry the kart at road height outside the old curb.
	for i in range(1493,1664):
		if i >= 1542 and i < 1622: continue
		var t: float = float(i)/road.sample_count
		var d: float = road.right_width(t)-3.0
		if i in [1532,1640]: assert(d > 15.0)
		var pos: Vector3 = road._park_point(i,d)
		var projected: float = road.closest_meters(pos)/road.length
		assert(road.constrain(pos,projected,0.85).distance_to(pos)<0.01)
		assert(absf(road.surface_y(pos,projected)-pos.y)<0.03)
		assert(not road.is_water(pos,projected))
	# Keep the lighthouse meadow outside the driving area.
	for i in range(1382,1420):
		var t: float = float(i)/road.sample_count
		var inside: Vector3 = road._park_point(i,5.9)
		assert(road.constrain(inside,t,0.85).distance_to(inside)<0.01)
		assert(not road.on_bridge(inside))
	for i in range(1382,1391):
		var shoulder: Vector3 = road._park_point(i,18)
		assert(road.constrain(shoulder,float(i)/road.sample_count,0.85).distance_to(shoulder)>1)
	for i in range(4,46):
		var right: Vector3 = (road.bridge[i+1]-road.bridge[i-1]).cross(Vector3.UP).normalized()
		var wall: Vector3 = road.bridge[i]+right*(road.DECK_HALF-0.1)
		var t: float = road.closest_meters(wall)/road.length
		assert((wall-road.constrain(wall,t,0.85)).dot(right)>0.6)
	# Neither the port behind the hotels nor the festival deck is a driving surface.
	for i in range(1180,1375):
		var t: float = float(i)/road.sample_count
		var wall: Vector3 = road._park_point(i,road.right_width(t))
		assert(wall.distance_to(road.constrain(wall,t,0.85))>0.75)
	for i in range(1565,1665):
		var t: float = float(i)/road.sample_count
		var wall: Vector3 = road._park_point(i,road.right_width(t))
		assert(wall.distance_to(road.constrain(wall,t,0.85))>0.75)
	# The old rail line and the first metre of the shop apron are now open.
	for i in range(1568,1619):
		var t: float = float(i)/road.sample_count
		var apron: Vector3 = road._park_point(i,road.quay_width(t)+1.0)
		assert(road.constrain(apron,t,0.85).distance_to(apron)<0.01)
		assert(not road.is_water(apron,t))
	# Follow the open lane past the wheel, carousel and last booth.
	for i in range(1564,1640):
		var t: float = float(i)/road.sample_count
		var lane: float = road.right_width(t)-lerpf(8,4.5,smoothstep(1608,1617,i))
		if i >= 1622: lane = maxf(0,33-2.4*(i-1622))
		var pos: Vector3 = road._park_point(i,lane)
		assert(road.constrain(pos,t,0.85).distance_to(pos)<0.01)
	var coast: float = 1465.0/road.sample_count
	r.progress_m = (1+coast)*road.length
	r.car.position = road._park_point(1465,18)
	r.heading = game.forward(coast).cross(Vector3.UP).normalized()
	r.speed = 22
	game.chase(1)
	for i in 55:
		game.step(dt,0,true,false,false)
		if r.lost: break
		game.chase(dt)
	assert(r.lost == 0.5)
	var camera: Transform3D = game.cam.transform
	var nearest: float = road.closest_meters(r.car.position)
	for i in 29:
		game.step(dt,0,true,false,false)
		game.chase(dt)
		assert(game.cam.transform == camera and r.lost > 0)
	game.step(dt,0,true,false,false)
	assert(r.lost == 0 and game.blackout.color.a == 1)
	assert(absf(r.progress_m-road.length-nearest)<0.01)
	assert(r.car.position.distance_to(road.sample(nearest/road.length))<0.01)
	for i in 22: game.step(dt,0,false,false,false)
	assert(game.blackout.color.a == 0)
	print("Bridge clearance, beach drive and water recovery passed")

func finger(id: int, point: Vector2, down := true):
	var event := InputEventScreenTouch.new()
	event.index = id
	event.position = point
	event.pressed = down
	root.push_input(event,true)

func check_touch(game):
	finger(0,Vector2(470,350))
	finger(0,Vector2(470,350),false)
	assert(game.state == "race")
	var pad = game.ui.touch
	finger(1,pad.origin)
	var drag := InputEventScreenDrag.new()
	drag.index = 1
	drag.position = pad.origin + Vector2(48,-80)
	root.push_input(drag,true)
	finger(2,pad.jump)
	finger(3,pad.item)
	assert(pad.axis.y < -0.2 and pad.steer() > 0 and pad.steer() < 1)
	assert(pad.jump_id == 2 and pad.item_id == 3)
	game._physics_process(1.0/60)
	finger(2,pad.jump,false)
	assert(pad.jump_id == -1 and pad.item_id == 3 and pad.stick_id == 1)
	finger(2,pad.ESC)
	assert(paused and pad.axis == Vector2.ZERO and pad.item_id == -1)
	game.ui.resume.pressed.emit()
	assert(not paused and pad.is_visible_in_tree())
	print("Touch skip, analog steering, three fingers and pause checks passed")

func check_original(game):
	const DT := 1.0/60
	game.start(false)
	game.elapsed = 0
	var r = game.player
	r.speed = 12
	var location: Vector3 = r.car.position
	game.ui.set_paused(true)
	assert(not game.ui.experimental.button_pressed)
	game.ui.experimental.button_pressed = true
	for racer in game.racers: assert(racer.original != null)
	assert(paused and r.car.position == location and r.speed == 12)
	game.ui.set_paused(false)
	game.start(true)
	game.elapsed = 0
	r = game.player
	for i in 168: game.step(DT,0,true,false,false)
	assert(is_equal_approx(r.speed,26.0))
	for i in 42: game.step(DT,0,false,true,false)
	assert(absf(r.speed)<0.001)
	for i in 60: game.step(DT,0,false,true,false)
	assert(is_equal_approx(r.speed,-3.0*26/14))
	r.speed = 26
	var initial: Vector3 = r.heading
	for i in 10: game.step(DT,1,true,false,true)
	var momentum: Vector3 = r.heading*r.speed + r.heading.cross(Vector3.UP)*r.original.sideways
	assert(momentum.distance_to(initial*26)<0.001 and r.slip>0)
	for i in 10: game.step(DT,-1,true,false,true)
	assert(r.drift and r.drift_side == 1 and r.air == 0)
	game.step(DT,0,true,false,false)
	assert(not r.drift and r.boost == 0)
	for duration in [1.0,1.7,4.2]:
		game.start(true)
		game.elapsed = 0
		r = game.player
		r.speed = 26
		r.steer = 1
		for i in int(duration*60):
			r.original.advance(r,game,DT,true,false,true)
		r.original.advance(r,game,DT,true,false,false)
		assert(is_equal_approx(r.boost,0.0 if duration<1.5 else (0.8 if duration<4.0 else 2.0)))
	# Drive actual countdown ticks, including both exact launch boundaries.
	for ticks in [60,61,126,131,132,133]:
		game.start(true)
		r = game.player
		var start: Vector3 = r.car.position
		for i in 179: game.step(DT,0,i >= 180-ticks,false,false)
		assert(r.car.position == start and game.marks.multimesh.visible_instance_count == 4)
		game.step(DT,0,true,false,false)
		if ticks > 132:
			for i in 59:
				assert(r.car.position == start and r.speed == 0)
				game.step(DT,0,true,false,false)
			assert(r.spin == 0)
		elif ticks > 60 and ticks < 132:
			assert(is_equal_approx(r.boost,(ticks-1)*DT) and r.speed > 0)
		else: assert(r.boost == 0 and r.spin == 0)
	game.ui.set_paused(true)
	game.ui.experimental.button_pressed = false
	assert(r.original == null and paused)
	game.ui.set_paused(false)
	print("Live switching, original acceleration, braking, reverse, hop momentum and drift checks passed")

func check_gravity(front):
	for tree in ["maple1", "maple5", "pine4"]:
		check_wind_cards(load("res://gravity/"+tree+".obj"))
	front.lab_button.pressed.emit()
	assert(front.page == "loading" and front.caption.text == "Loading")
	var stages := []
	while front.page == "loading":
		stages.append(front.loading_stage.text)
		await process_frame
	assert(front.page == "playing" and stages.has("Planting the forest") and stages.has("Shading landscape") and stages.has("Shading trees") and stages.has("Shading the kart"))
	var lab = front.game
	lab.set_physics_process(false)
	var garden := preload("res://gravity/garden.gd").new()
	for ob in lab.course.obstacles:
		var n := Vector3(ob.x,ob.y,ob.z).normalized()
		garden.orient(n)
		assert(garden.frame.basis.y.dot(n)>0.99999)
		assert(is_equal_approx(garden.frame.basis.determinant(),1.0))
	garden.free()
	var c = lab.course
	var inverted := false
	var climbed := false
	var dt := 1.0/60
	for i in 650:
		var old: Vector3 = c.up
		lab.step(dt,0,true,false,i==287)
		assert(old.dot(c.up)>0.998)
		assert(absf(lab.player.heading.dot(c.up))<0.0001)
		assert(lab.car.basis.y.dot(c.up)>0.999 and lab.cam.basis.y.dot(c.up)>0.97)
		if c.zone == c.Zone.TOWER: climbed = true
		if c.zone == c.Zone.RING and c.up.y < -0.99: inverted = true
	assert(climbed and inverted and c.zone == c.Zone.RING)
	lab.reset()
	while c.zone != c.Zone.RING and lab.clock < 20: lab.step(dt,0,true,false,false)
	assert(c.zone == c.Zone.RING)
	for i in 35: lab.step(dt,0,true,false,false)
	lab.player.heading *= -1
	for i in 260: lab.step(dt,0,true,false,false)
	assert(c.zone == c.Zone.GLOBE and c.point.z>0)
	lab.reset()
	Input.action_press("camera_back")
	lab.step(dt,0,false,false,false)
	assert(lab.cam.basis.z.dot(lab.player.heading)>0.9)
	Input.action_release("camera_back")
	for i in 140: lab.step(dt,1,true,false,false)
	assert(absf(c.point.x)>2 and is_equal_approx(c.point.length(),c.R))
	lab.reset(true)
	var peak := 0.0
	for i in 330:
		lab.step(dt,0,true,false,false)
		if c.zone == c.Zone.FLIGHT: peak = maxf(peak,c.point.length()-c.R)
	assert(peak>4 and c.zone == c.Zone.GLOBE)
	for side in [-1,1]:
		for height in [60,82]:
			c.zone = c.Zone.TOWER
			var s: float = c.ARC+height-c.ELBOW
			c.point = c.ramp(side*5.99,s)
			c.up = c.normal(side*5.99,s)
			var v := Vector3(side*3,0,0).slide(c.up)
			c.contact(c.point+v*dt,v)
			assert(c.zone == c.Zone.FLIGHT)
			c.fall(dt)
			assert(c.up.dot(c.release_up)>0.999)
			for i in 420:
				if c.zone != c.Zone.FLIGHT: break
				c.fall(dt)
			assert(c.zone == (c.Zone.RING if height==82 else c.Zone.GLOBE))
	print("Jump pad, landing and both tower edges passed at two heights")
	lab.leave()
	assert(front.page == "menu" and front.game == null)
	print("Gravity Lab passed both transitions, inverted loop, steering and rear view")
