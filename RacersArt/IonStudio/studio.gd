extends Node3D

var cam := Camera3D.new()
var surfaces: Array[BaseMaterial3D] = []
var views := [Vector3(-3.2, 1.8, -4.4), Vector3(3.6, 2.1, 4), Vector3(-2.5, 1.7, -2.8)]
var current := 0

func light_at(pos: Vector3, color: Color, power: float, shadows := false):
	var light := DirectionalLight3D.new()
	add_child(light)
	light.position = pos
	light.look_at(Vector3.ZERO)
	light.light_color = color
	light.light_energy = power
	light.shadow_enabled = shadows
	light.directional_shadow_max_distance = 12.0
	light.shadow_blur = 2.0

func view(index: int):
	current = index
	cam.position = views[index]
	cam.look_at(Vector3.UP * (1.21 if index == 2 else .90))
	cam.fov = 24.0 if index == 2 else 30.0

func _ready():
	var driver = preload("res://IonAO.glb").instantiate()
	add_child(driver)
	var player = driver.find_child("*AnimationPlayer*", true, false)
	if player:
		print(player.get_animation_list())
		player.play(player.get_animation_list()[0])
		player.seek(.5, true)
		player.pause()
	for mesh in driver.find_children("*","MeshInstance3D",true,false):
		for i in mesh.mesh.get_surface_count():
			var m = mesh.get_active_material(i)
			if m in surfaces or not m.ao_texture: continue
			print(m.resource_name," AO ",m.ao_enabled," UV2 ",m.ao_on_uv2, " texture ",m.ao_texture)
			m.ao_light_affect = .43
			surfaces.append(m)
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("0c0f1b")
	env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	env.sky = Sky.new()
	env.sky.sky_material = ProceduralSkyMaterial.new()
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("e1eaff")
	env.ambient_light_energy = .30
	env.tonemap_mode = Environment.TONE_MAPPER_LINEAR
	env.tonemap_white = 5
	cam.environment = env
	add_child(cam)
	light_at(Vector3(-3,5,-4),Color("fff1df"),.34,true)
	light_at(Vector3(2,2,3),Color("d4e5ff"),.44)
	var floor_mesh := MeshInstance3D.new()
	floor_mesh.mesh = PlaneMesh.new()
	floor_mesh.mesh.size = Vector2(2000,2000)
	var finish := ShaderMaterial.new()
	finish.shader = preload("res://floor.gdshader")
	floor_mesh.material_override = finish
	add_child(floor_mesh)
	view(0)
	if "--capture" in OS.get_cmdline_user_args():
		var destination = OS.get_environment("ION_CAPTURE_DIR")
		if destination.is_empty(): destination = "user://"
		for i in [0,1,2,0]:
			view(i)
			var ao = i != 0 or surfaces[0].ao_enabled
			for n in 3: await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_png(destination.path_join("Engine%d%s.png" % [i, "AO" if ao else "Base"]))
			if i == 2:
				for m in surfaces: m.ao_enabled = false
		get_tree().quit()

func _unhandled_key_input(event):
	if event.is_pressed() and not event.is_echo():
		if event.keycode == KEY_SPACE:
			for m in surfaces: m.ao_enabled = not m.ao_enabled
		if event.keycode == KEY_RIGHT: view((current+1)%3)
		if event.keycode == KEY_LEFT: view((current+2)%3)
