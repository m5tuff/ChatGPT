extends SceneTree
# Run from the game project to record actual first frames and grid poses.
func _initialize(): call_deferred("capture")

func pose(node: Node3D):
	var t := node.global_transform
	return [t.origin.x,t.origin.y,t.origin.z,t.basis.x.x,t.basis.x.y,t.basis.x.z,t.basis.y.x,t.basis.y.y,t.basis.y.z,t.basis.z.x,t.basis.z.y,t.basis.z.z]

func capture():
	var game = load("res://main.tscn").instantiate()
	game.use_beach(load("res://tracks/beach.gd").new())
	game.ui.sound = false
	root.add_child(game)
	game.begin_tour(false)
	var data := {"shots":[],"grid":[]}
	for i in 5:
		game.tour.time = i * game.tour.SECONDS
		game.tour.shot(game.cam,game.track,game.ui)
		data.shots.append({"name":game.tour.titles()[i],"transform":pose(game.cam),"vertical_fov_deg":game.cam.fov,"near":game.cam.near,"far":game.cam.far,"time":game.tour.time})
	for car in game.cars: data.grid.append(pose(car))
	var output = FileAccess.open(OS.get_cmdline_user_args()[0], FileAccess.WRITE)
	output.store_string(JSON.stringify(data,"  ",true,true))
	output.close()
	game.queue_free()
	await process_frame
	quit()
