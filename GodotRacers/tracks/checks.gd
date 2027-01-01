extends SceneTree
# Run with godot --headless --script tracks/checks.gd
func _initialize():
	call_deferred("go")
func go():
	var app = load("res://front.tscn").instantiate()
	root.add_child(app)
	app.sound=false
	app.menu()
	for trial in [false,true]:
		app.buttons[int(trial)].pressed.emit()
		assert(app.page=="tracks" and app.beach_available())
		assert(app.import_button.is_visible_in_tree() and not app.buttons[1].disabled)
		app.buttons[1].pressed.emit()
		assert(app.page=="loading")
		while app.page=="loading": await process_frame
		var game = app.game
		game.persist_records=false
		assert(game.beach and game.trial==trial)
		assert(game.state=="intro" and game.best_key=="beach_best")
		assert(game.items.hidden_boxes.size()>0 and game.items.hidden_boxes[0].visible != trial)
		assert(game.cars[1].visible != trial)
		assert(game.tour.titles().size()==5 and game.tour.SECONDS==3.0)
		game.tour.time = 0.0
		for shot in 5:
			var start: Vector3 = game.cam.position
			game._process(1.5)
			assert(game.ui.tour_title.text.ends_with(game.tour.titles()[shot]))
			assert(game.cam.position.distance_to(start)>1.0)
			game._process(1.5)
		assert(game.state=="driver" and not game.ui.tour_bar.visible)
		game.countdown()
		game.set_physics_process(false)
		game.set_process(false)
		var total := 0
		var submerged := 0
		assert(game.track.pickups.size() == 20 and game.track.pads.size() == 3)
		for i in 20000:
			var r = game.player
			var target = game.track.sample((r.progress_m+10)/game.track.length)
			var dir = (target - r.car.position).slide(Vector3.UP).normalized()
			var turn = clampf(-r.heading.signed_angle_to(dir,Vector3.UP)*5,-1,1)
			var before: float = r.progress_m
			game.step(1.0/60,turn,game.elapsed>-0.34 and r.speed<24,false,false)
			assert(absf(r.progress_m-before)<10.0)
			if r.car.position.y < game.track.sea_level: submerged += 1
			assert(r.lost == 0)
			total+=1
			if game.state == "finish": break
		print("Track, trial=",trial," distance=",game.track.length," seconds=",total/60.0)
		assert(submerged>1000)
		if not trial:
			for r in game.racers.slice(1): assert(r.progress_m > 2.5*game.track.length)
		assert(game.state=="finish" and game.lap==3)
		game.menu()
		await process_frame
		assert(app.page=="menu")
	app.queue_free()
	await process_frame
	print("Beach Track checks passed")
	quit()
