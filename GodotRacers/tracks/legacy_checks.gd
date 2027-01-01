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
		for id in [2,3]:
			app.experimental_handling=not trial
			app.buttons[int(trial)].pressed.emit()
			assert(app.page=="tracks" and app.buttons.size()==4)
			app.buttons[id].pressed.emit()
			while app.page=="loading": await process_frame
			var game = app.game
			game.persist_records=false
			assert(game.trial==trial and game.state=="intro")
			assert(game.best_key==app.COURSE_KEYS[id]+"_best")
			assert(game.items.hidden_boxes.size()==20)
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
			for i in 19000:
				var r=game.player
				var t:float=r.progress_m/track.length
				var up:Vector3=track.surface_up(r.car.position,t)
				var dir:Vector3=(track.sample(t+10./track.length)-r.car.position).slide(up).normalized()
				var turn=clampf(-r.heading.signed_angle_to(dir,up)*5,-1,1)
				var before:float=r.progress_m
				game.step(1./60,turn,game.elapsed>-.3 and r.speed<24,false,false)
				assert(absf(r.progress_m-before)<10.)
				if i%6==0:
					game.chase(.1)
					assert(game.cam.transform.is_finite() and r.heading.is_normalized())
				if game.state=="finish": break
			print(game.best_key," ",trial," ",game.state," ",game.racers.map(func(racer):return racer.progress_m/track.length))
			assert(game.state=="finish" and game.lap==3)
			if not trial:
				for r in game.racers.slice(1): assert(r.progress_m>2.5*track.length)
			game.menu()
			await process_frame
	app.queue_free()
	await process_frame
	print("City and Chess checks passed")
	quit()
