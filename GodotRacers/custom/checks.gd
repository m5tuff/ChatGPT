extends SceneTree
# Run from the Godot project with --headless --script custom/checks.gd.
func _initialize():
	call_deferred("run")

func run():
	var front = load("res://front.tscn").instantiate()
	root.add_child(front)
	front.menu()
	front.choose_track(true)
	front.sound = false
	assert(front.import_button.text == "Import Custom Track")
	await front.import_track("bad.blend","invalid".to_utf8_buffer())
	assert(front.page == "import_error" and front.game == null)
	front.menu()
	front.choose_track(false)
	var path := ProjectSettings.globalize_path("res://").path_join("../RacersArt/CustomTrackExample.blend").simplify_path()
	var bytes := FileAccess.get_file_as_bytes(path)
	assert(not bytes.is_empty())
	var native := "--native" in OS.get_cmdline_user_args()
	await front.import_track(path,PackedByteArray() if native else bytes)
	assert(front.page == "playing")
	var game = front.game
	game.set_physics_process(false)
	assert(game.car.position.length()<0.01 and game.player.heading==Vector3.FORWARD)
	assert(game.track.triangles>100 and game.track.markers.size()==7)
	assert(game.items.hidden_boxes.size()==7 and game.items.rows.is_empty())
	assert(game.items.hidden_boxes.any(func(box): return box.position.distance_to(Vector3(0,1,-9))<0.02))
	var dt := 1.0/60
	for i in 174:
		await physics_frame
		game.step(dt,0,true,false,false,false)
		if i==100: assert(game.items.slots[0].pending>0)
	assert(game.items.slots[0].kind>0)
	assert(game.car.position.y>1.92 and game.body.is_on_floor())
	game.reset()
	game.player.heading = Vector3.RIGHT
	for i in 100:
		await physics_frame
		game.step(dt,0,true,false,false,false)
	assert(game.car.position.x>6.5 and game.car.position.x<8.15)
	assert(game.player.wall_cooldown>0)
	for id in [game.items.ROCKET,game.items.HAND,game.items.BALL,game.items.TURBO]:
		game.reset()
		game.items.grant(0,id)
		for j in 35:
			await physics_frame
			game.step(dt,0,false,false,false,j<12)
		if id == game.items.TURBO: assert(game.player.boost > 0)
	game.body.position.y = game.track.lowest-20
	game.step(dt,0,false,false,false,false)
	assert(game.car.position.length()<0.01)
	game.leave()
	await process_frame
	assert(front.page=="menu" and front.game==null)
	front.queue_free()
	await process_frame
	print("Custom track checks passed")
	quit()
