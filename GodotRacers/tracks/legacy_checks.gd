extends SceneTree
# End-to-end test through the menu, flyover, lap counter and results.
func _initialize():
	call_deferred("go")

func go():
	var app = load("res://front.tscn").instantiate()
	root.add_child(app)
	app.sound=false
	app.menu()
	for trial in [false,true]:
		for id in [2,3,4,5]:
			app.experimental_handling=not trial
			app.buttons[int(trial)].pressed.emit()
			assert(app.page=="tracks" and app.buttons.size()==app.COURSE_KEYS.size())
			app.buttons[id].pressed.emit()
			while app.page=="loading": await process_frame
			var game = app.game
			game.persist_records=false
			assert(game.leaves == null and game.tour.leaves == null)
			assert(game.trial==trial and game.state=="intro")
			assert(game.best_key==app.COURSE_KEYS[id]+"_best")
			assert(game.items.hidden_boxes.size()==(25 if id == 4 else 20))
			assert(game.items.hidden_boxes[0].visible != trial)
			game.tour.time=0.
			for i in 5:
				game._process(1.5)
				assert(int(game.tour.time/game.tour.SECONDS) == i)
				assert(game.ui.tour_bar.visible and game.ui.tour_bar.get_child_count() == 1)
				assert(game.ui.tour_bar.get_child(0).text.to_lower().contains("skip"))
				game._process(1.5)
			game.countdown()
			game.set_physics_process(false)
			game.set_process(false)
			var track=game.track
			if id == 3: check_boards(track)
			if id == 2: check_grid_contact(track)
			if id == 4:
				check_canyon(track)
				assert(track.outside_sign.text==("WIDE" if trial else "?"))
			var pace_check: bool = id in [4,5] and trial
			if pace_check:
				for experimental in [false,true]:
					game.ui.experimental.set_pressed_no_signal(experimental)
					game.start(true)
					assert((game.player.original!=null)==experimental)
					drive_laps(game,true)
				if id==4: check_crusher(game)
				if id==5: check_loom(game)
			else:
				drive_laps(game,false)
			game.menu()
			await process_frame
	app.queue_free()
	await process_frame
	print("City, Chess, Canyon and Purrloom checks passed")
	quit()

func drive_laps(game, pace_check: bool):
	var track = game.track
	var splits := PackedFloat64Array()
	var last := 0.
	for i in 19000:
		var r = game.player
		var t: float = r.progress_m/track.length
		var up: Vector3 = track.surface_up(r.car.position,t)
		var aim: Vector3 = track.sample(t+10./track.length)
		if pace_check:
			# Hold gas from launch without drift or items. Use the clear centre through the loom.
			var ahead: float = t+14./track.length
			aim = track.contact(ahead,track.campus_lane(ahead,1.9 if game.legacy=="canyon" else 0.))
		elif game.legacy=="canyon":
			var ahead: float = t+10./track.length
			aim = track.contact(ahead,track.campus_lane(ahead,0.))
		var dir: Vector3 = (aim-r.car.position).slide(up).normalized()
		var turn := clampf(-r.heading.signed_angle_to(dir,up)*(4.5 if pace_check else 5.),-1,1)
		var before: float = r.progress_m
		var gas: bool = game.elapsed>=-1.85 if pace_check else game.elapsed>-.3 and r.speed<24
		var old: Vector3 = r.car.position
		game.step(1./60,turn,gas,false,false)
		if pace_check:
			assert(r.car.position.distance_to(old)<1.)
			assert(r.damage==0)
			if r.progress_m >= (1+splits.size())*track.length:
				splits.append(game.elapsed-last)
				last=game.elapsed
		assert(absf(r.progress_m-before)<10.)
		if i%6==0:
			game.chase(.1)
			assert(game.cam.transform.is_finite() and r.heading.is_normalized())
		if game.state=="finish": break
	print(game.best_key," ",game.trial," ",game.state," ",game.racers.map(func(racer):return racer.progress_m/track.length))
	assert(game.state=="finish" and game.lap==3)
	if pace_check:
		print("Full throttle, experimental=",game.player.original!=null," seconds=",game.elapsed," laps=",splits)
		assert(splits.size()==3)
		assert(game.elapsed>=150. and game.elapsed<=210.)
	if not game.trial:
		for r in game.racers.slice(1): assert(r.progress_m>2.5*track.length)

# Contact at both edges and the centre must sit on the tiles, including
# through the turn on the vertical face. The kart runs 25 mm above the mesh.
func check_boards(track):
	var axis := Basis(Vector3.UP,0.3973).z
	for i in range(154,529):
		if i > 244 and i < 378: continue
		var t: float = float(i)/track.sample_count
		var normal := Vector3.UP if i <= 244 else -axis
		assert(track.surface_up(Vector3.ZERO,t).is_equal_approx(normal))
		for lane in [-track.half_width(t), 0., track.right_width(t)]:
			var p: Vector3 = track.contact(t,lane) - normal*.025
			assert(absf(p.y if i <= 244 else p.dot(axis)-102.65) < .001)

# The plaza meets both shoulders on the same plane as the centre line.
func check_grid_contact(track):
	for sample in range(-47,13):
		var t: float = fposmod(float(sample)/track.sample_count,1.0)
		var up: Vector3 = track.surface_up(Vector3.ZERO,t)
		var mid: Vector3 = track.contact(t,0.)
		for lane in [-track.half_width(t),track.right_width(t)]:
			var offset: Vector3 = track.contact(t,lane)-mid
			assert(absf(offset.dot(up))<.001)

# Both lines must remain driveable across the whole fork. Verify that
# item targeting and collision queries agree about the island between them.
func check_canyon(track):
	var savings := 0.
	for i in range(58,113):
		var t: float = float(i)/track.sample_count
		var next: float = float(i+1)/track.sample_count
		for lane in [-3.6,8.5]:
			var point: Vector3 = track.contact(t,lane)
			assert(track.constrain(point,t,.85).distance_to(point)<.001)
			assert(absf(track.closest_meters(point)-t*track.length)<.5)
			savings += point.distance_to(track.contact(next,lane))*(1. if lane<0 else -1.)
	assert(savings>13. and savings<15.)
	var split: float = 86./track.sample_count
	var up: Vector3 = track.surface_up(Vector3.ZERO,split)
	var a: Vector3 = track.contact(split,-3.6)+up
	var b: Vector3 = track.contact(split,8.5)+up
	assert(track.obstruction(a,b).is_finite())
	assert(track.safe_lane(split,track.fork-.1,.85)<track.fork-2.)
	assert(track.safe_lane(split,track.fork+.1,.85)>track.fork+2.)
	for i in 5:
		var pickup: Vector3 = track.pickups[i]
		assert((pickup-track.sample(split)).dot(track.right_at(split))<track.fork-2.)
		assert(track.constrain(pickup,split,.85).distance_to(pickup)<.001)

	assert(track.bridge.is_empty())
	for i in range(620,878):
		var t: float = float(i)/track.sample_count
		assert(is_equal_approx(track.safe_lane(t,20.,.85),track.right_width(t)-.85))
	for hazard in track.hazards:
		var t: float = hazard[0]/track.sample_count
		var lane: float = track.campus_lane(t,0.)
		assert(is_equal_approx(track.safe_lane(t,lane,.85),lane))
		assert(absf(track.safe_lane(t,5.*hazard[1],.85))<2.)

func check_crusher(game):
	var track = game.track
	game.start(true)
	var r = game.player
	r.car.position = track.press_base.origin
	track.update_press(2.5)
	track.check_press(r)
	assert(r.damage==0.)
	track.update_press(0.)
	r.car.position = track.press_base*Vector3(6,0,0)
	track.check_press(r)
	assert(r.damage==0.)
	r.car.position = track.press_base.origin
	track.check_press(r)
	assert(r.damage>0.)

func check_loom(game):
	var track = game.track
	for j in 2:
		var t: float = float(track.LOOM[j])/track.sample_count
		var lane := 5.45 if j==0 else -5.45
		for i in 12:
			track.swing(i*.27)
			game.player.car.position=track.contact(t,0.)
			track.check_yarn(game.player)
			assert(game.player.damage==0.)
		track.swing((PI*.5-j*1.2)/2.15)
		game.player.car.position=track.contact(t,lane-1.76)
		track.check_yarn(game.player)
		assert(game.player.damage==0.)
		game.player.car.position=track.contact(t,lane+1.76)
		track.check_yarn(game.player)
		assert(game.player.damage>0.)
		game.player.damage=0.
