extends SceneTree

func _initialize():
	call_deferred("run")

func run():
	var game = load("res://main.tscn").instantiate()
	root.add_child(game)
	game.ui.sound = false
	game.persist_records = false
	assert(game.state == "menu")
	assert(game.track.sample(0).distance_to(game.track.sample(1)) < 0.001)
	game.start(true)
	game.elapsed = 0
	var initial:Vector3 = game.heading
	for i in 120: game.step(1.0/60,0,true,false,false)
	assert(game.heading.is_equal_approx(initial))
	var displacement:Vector3 = game.cars[0].position - game.track.sample(0)
	assert(displacement.cross(initial).length() < 0.01 and displacement.length() > 25)
	game.step(1.0/60,1,true,false,false)
	var turned:Vector3 = game.heading
	assert(not turned.is_equal_approx(initial))
	for i in 10: game.step(1.0/60,0,true,false,false)
	assert(game.heading.is_equal_approx(turned))
	game.start(true)
	game.elapsed = 0
	game.speed = 21
	for i in 27: game.step(1.0/60,1,true,false,true)
	assert(game.charge>0.4)
	game.step(1.0/60,0,true,false,false)
	assert(game.boost>0 and not game.drift)
	for pad in game.track.pads:
		game.boost = 0
		game.progress_m = game.track.length*pad-0.1
		game.place(game.cars[0],game.progress_m,0,0)
		game.heading = game.forward(pad)
		game.step(1.0/60,0,true,false,false)
		assert(game.boost>1)
	for trial in [true,false]:
		game.start(trial)
		assert(game.cars[1].visible != trial)
		for frame in 9000:
			var target:Vector3 = game.track.sample((game.progress_m+10)/game.track.length)
			var direction:Vector3 = (target-game.cars[0].position).normalized()
			var steering := clampf(-game.heading.signed_angle_to(direction,Vector3.UP)*6,-1,1)
			game.step(1.0/60,steering,true,false,false)
			assert(absf(game.lateral)<6.2)
			if game.state=="finish": break
		assert(game.state=="finish" and game.ui.results.visible)
		print("Trial=",trial," time=",game.elapsed," place=",game.rank)
		game.menu()
		assert(game.ui.menu.visible)
	print("Race checks passed")
	quit()
