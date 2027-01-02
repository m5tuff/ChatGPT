extends Node3D

signal return_requested

const Kart = preload("res://kart.gd")
const Racer = preload("res://racer.gd")
const GRID_SETBACK := 5.0
const GRID_STEP := 2.2
const GRID_SPACING := 3.08 # 80% of the previous 3.85 m spacing.
var grid_lights: Array[MeshInstance3D] = []
var racers: Array[Racer] = []
var player: Racer
const Rival = preload("res://rival.gd")
var pilots := []
var items := preload("res://items.gd").new()
var tour = preload("res://tour.gd").new()
var track = preload("res://track.gd").new()
var legacy := ""
var wall_ride := false
var sunberry := true
var beach := false

func use_legacy(key: String):
	track.free()
	match key:
		"canyon": track = preload("res://tracks/canyon.gd").new(key)
		"purr": track = preload("res://tracks/purr.gd").new(key)
		_: track = preload("res://tracks/legacy.gd").new(key)
	legacy = key
	wall_ride = true
	sunberry = false
	best_key = key+"_best"
	tour.legacy = key

var atmosphere: Environment
var best_key := "sunset_best"

func use_beach(course):
	track.free()
	track = course
	beach = true
	sunberry = false
	best_key = "beach_best"
	tour.beach = true

var ui = preload("res://ui.gd").new()
var cam := Camera3D.new()
var chase_rig := preload("res://gravity/chase.gd").new()
var sun := DirectionalLight3D.new()
var race_lod := 1.0
var cars: Array[Node3D] = []
const Breeze = preload("res://breeze.gd")
var leaves: Breeze
var marks = preload("res://skid_marks.gd").new()
var trial := false
var elapsed := 0.0
var state := "menu"
var timer := 0.0
var rank := 1
var lap := 1
var tunnel_audio := preload("res://tunnel_audio.gd").new()
var engine = preload("res://kart_audio.gd").new()
var scenery := preload("res://scenery.gd").new()
var score := preload("res://race_score.gd").new()
var tones := {}
var note := AudioStreamPlayer.new()
var record := ConfigFile.new()
var persist_records := true
var clock := 0.0
var blackout := ColorRect.new()

# Reuse the imported albedo (including the terrain's baked tree shadows).
func _grass(source: StandardMaterial3D, mown: bool) -> ShaderMaterial:
	var turf := ShaderMaterial.new()
	turf.shader = preload("res://grass.gdshader")
	turf.set_shader_parameter("strands", preload("res://strand_bump.png"))
	turf.set_shader_parameter("cells", preload("res://grass_cells.png"))
	turf.set_shader_parameter("ground_texture", source.albedo_texture)
	turf.set_shader_parameter("tint", source.albedo_color)
	turf.set_shader_parameter("roughness", source.roughness)
	turf.set_shader_parameter("height_m", 0.17 if mown else 0.34)
	turf.set_shader_parameter("shoulder", source.resource_name == "Shoulder")
	return turf

func _ready():
	# Direct scene launches build synchronously. The menu awaits each batch.
	if state != "loading":
		setup()

func setup(report := Callable()):
	set_process(false)
	add_child(marks)
	if sunberry:
		leaves = Breeze.new()
		leaves.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
		add_child(leaves)
		tour.leaves = Breeze.Flyover.new(leaves)
		add_child(tour.leaves)
	var world := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	env.sky = Sky.new()
	var sky := ShaderMaterial.new()
	sky.shader = preload("res://seascape.gdshader")
	sky.set_shader_parameter("horizon",preload("res://summer.jpg"))
	sky.set_shader_parameter("tropical",beach)
	sky.set_shader_parameter("bay",sunberry)
	env.sky.sky_material = sky
	env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_energy = 0.95
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.tonemap_exposure = 1.0
	env.tonemap_white = 6.0
	env.adjustment_enabled = true
	env.adjustment_contrast = 1.045
	env.adjustment_saturation = 1.028
	env.glow_enabled = true
	env.glow_bloom = 0.025
	env.glow_intensity = 0.68
	env.glow_hdr_threshold = 1.18
	env.fog_enabled = true
	# Preserve the near architecture and let the distant ridges recede.
	env.fog_mode = Environment.FOG_MODE_DEPTH
	env.fog_depth_begin = 8.0
	env.fog_depth_end = 550.0
	env.fog_depth_curve = 1.07
	env.fog_light_color = Color("a6c8f2")
	env.fog_sun_scatter = 0.14
	env.fog_sky_affect = 0.035
	var renderer := RenderingServer.get_current_rendering_method()
	env.ssao_enabled = renderer in ["forward_plus","gl_compatibility"]
	env.ssao_radius = 1.18
	env.ssao_intensity = 1.65
	env.ssao_detail = 0.65
	env.ssao_light_affect = 0.21
	if renderer == "forward_plus":
		env.sdfgi_enabled = true
		env.sdfgi_use_occlusion = true
		env.sdfgi_bounce_feedback = 0.62
		env.sdfgi_min_cell_size = 0.55
		env.sdfgi_cascades = 4
		env.ssil_enabled = true
		env.ssil_radius = 2.3
		env.ssil_intensity = 0.64
		env.ssr_enabled = true
		env.ssr_max_steps = 40
		env.volumetric_fog_enabled = true
		env.volumetric_fog_density = 0.00055
		env.volumetric_fog_length = 84.0
		env.fog_density = 0.78
	else:
		# Compatibility processes lighting in a narrower range than Forward+.
		env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
		env.ambient_light_sky_contribution = 0.42
		env.ambient_light_color = Color("e4dbed")
		env.ambient_light_energy = 0.34
		env.tonemap_exposure = 0.82
		env.glow_intensity = 0.26
		env.fog_density = 0.84
	if legacy == "chess":
		env.fog_depth_begin = 32
		env.fog_depth_end = 1030
		env.fog_density = .78
		env.fog_light_color = Color("a5c9f1")
		env.fog_depth_curve = .96
	if legacy == "city":
		env.fog_depth_begin = 20.
		env.fog_depth_end = 665.
		env.fog_light_color = Color("a6efff")
		env.fog_depth_curve = 1.08
		env.fog_density = .88
		env.ambient_light_color = Color("cfecff")
		env.ambient_light_energy = .56 if renderer=="gl_compatibility" else 1.0
		env.adjustment_saturation = 1.09
		env.tonemap_exposure = .90
	if legacy == "canyon":
		sky.set_shader_parameter("canyon",true)
		env.fog_depth_begin = 28.
		env.fog_depth_end = 835.
		env.fog_depth_curve = .88
		env.fog_density = .83
		env.adjustment_saturation = .96
		env.adjustment_contrast = 1.01
		env.fog_light_color = Color("abc2ed")
		env.ambient_light_sky_contribution = .08
		env.ambient_light_color = Color("d7e0ff")
		env.ambient_light_energy = .71 if renderer=="gl_compatibility" else .93
		env.tonemap_exposure = .90
	if legacy == "purr":
		sky.set_shader_parameter("sunset",true)
		env.fog_depth_begin = 20.
		env.fog_depth_end = 720.
		env.fog_density = .82
		env.fog_light_color = Color("ff9aaf")
		env.ambient_light_color = Color("edd7ff")
		env.ambient_light_sky_contribution = .08
		env.tonemap_exposure=.94
		env.adjustment_contrast=1.045
		env.adjustment_saturation=1.105
		env.ambient_light_energy = .66
	world.environment = env
	atmosphere = env
	add_child(world)
	race_lod = get_viewport().mesh_lod_threshold
	# Keep the world sun aligned with RacersArt/road_light.py across all cameras.
	sun.rotation_degrees = Vector3(-33, -5 if beach else 10, 0)
	if legacy == "chess": sun.rotation_degrees = Vector3(-43, -116, 0)
	sun.shadow_enabled = true
	# Keep detail around the kart and include the uphill shell of the
	# tunnel in the nearest cascade even when its roof is behind the eye.
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS
	sun.directional_shadow_split_1 = 0.065
	sun.directional_shadow_split_2 = 0.20
	sun.directional_shadow_split_3 = 0.48
	sun.directional_shadow_pancake_size = 80.0
	sun.directional_shadow_fade_start = 0.75
	sun.directional_shadow_max_distance = 180.0
	sun.directional_shadow_blend_splits = true
	sun.shadow_blur = 1.35
	sun.light_angular_distance = 0.7 if renderer == "forward_plus" else 0.0
	sun.light_color = Color("ffdaa6")
	sun.light_energy = 1.55 if env.sdfgi_enabled else 0.71
	if legacy == "city":
		sun.rotation_degrees=Vector3(-53,-52,0)
		sun.light_color=Color("fff9e0")
		sun.light_energy=1.42 if env.sdfgi_enabled else .82
	if legacy == "canyon":
		sun.rotation_degrees = Vector3(-31,82,0)
		sun.light_color = Color("ffe2b8")
		sun.light_energy = 1.65 if env.sdfgi_enabled else .68
	if legacy=="purr":
		sun.rotation_degrees = Vector3(-33,135,0)
		sun.light_color = Color("ffdbab")
		sun.light_energy = 1.7 if env.sdfgi_enabled else .79
	if sunberry:
		env.ambient_light_color = Color("cedcff")
		env.ambient_light_energy = .41 if renderer == "gl_compatibility" else .89
		env.fog_depth_begin = 20.
		env.fog_depth_end = 690.
		env.fog_depth_curve = 1.21
		env.fog_light_color = Color("afcdf4")
		env.fog_density = .79
		env.adjustment_saturation = 1.005
		env.adjustment_contrast = .995
		sun.light_energy *= 1.08
		sun.shadow_blur = 1.85
	add_child(sun)
	var fill := DirectionalLight3D.new()
	fill.rotation_degrees = Vector3(-20, -126, 0)
	fill.light_color = Color("b0d7ff")
	fill.light_energy = 0.38 if env.sdfgi_enabled else 0.09
	fill.light_specular = 0.55
	if legacy=="canyon":
		fill.rotation_degrees = Vector3(-26,-55,0)
		fill.light_color = Color("ffc5a0")
		fill.light_energy = .41 if env.sdfgi_enabled else .145
	if sunberry:
		fill.light_color = Color("a3c7ff")
		fill.light_energy *= 1.5
	add_child(fill)
	if report.is_valid():
		await report.call("Mapping the road", 32)
		await track.build(report)
	add_child(track)
	if sunberry: await build_sunberry(report)
	add_child(engine)
	add_child(score)
	for i in 4:
		if report.is_valid(): await report.call("Preparing kart %d of 4" % (i+1), 54+i)
		var car = Kart.new()
		car.driver = i
		add_child(car)
		cars.append(car)
	if report.is_valid(): await report.call("Placing item boxes", 58)
	paint_grid()
	add_child(note)
	for hz in [1050, 1300]:
		tones[hz] = make_tone(hz)
	add_child(ui)
	add_child(items)
	items.setup(self,track.pickups if not sunberry else null)
	blackout.color = Color(0,0,0,0)
	blackout.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui.hud.add_child(blackout)
	blackout.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(tour)
	add_child(tunnel_audio)
	tunnel_audio.setup(self)
	ui.start.connect(begin_tour)
	ui.menu_requested.connect(menu)
	record.load("user://sunberry_gp.cfg")
	# Attaching the camera triggers the first costly WebGL draw.
	if report.is_valid():
		await shade_track(report)
	else:
		add_child(cam)
	set_process(true)


# Only expose one batch to the first camera draw at a time. Even objects
# outside the camera frustum can otherwise compile programs for shadow passes.
func shade_track(report: Callable):
	var groups := {"Shading landscape": [], "Shading trees": [], "Shading buildings": [], "Shading the road": []}
	for mesh: MeshInstance3D in track.find_children("*","MeshInstance3D",true,false):
		if not mesh.visible: continue
		var group := "Shading buildings"
		var mat := mesh.material_override as ShaderMaterial
		var shader := mat.shader if mat else null
		if shader == preload("res://canopy.gdshader") or mesh.name.begins_with("Verge_"):
			group = "Shading trees"
		elif shader in [preload("res://tracks/garden.gdshader"), preload("res://ocean.gdshader"), preload("res://grass.gdshader"),
				preload("res://outcrop.gdshader"), preload("res://alpine.gdshader"),
				preload("res://waterfall.gdshader"), preload("res://mill_mist.gdshader")] or mesh.name in ["Sunberry","Lagoon","Meadow","Buttes","Sand","River"]:
			group = "Shading landscape"
		elif shader in [preload("res://tracks/promenade.gdshader"), preload("res://road/asphalt.gdshader"), preload("res://road/grid_glow.gdshader")] or mesh.name in ["Start brackets","Drive","Pavement"]:
			group = "Shading the road"
		groups[group].append(mesh)
		mesh.hide()
	if legacy in ["city","chess","canyon"]:
		for batch: MultiMeshInstance3D in track.find_children("*","MultiMeshInstance3D",true,false):
			if not batch.visible: continue
			groups["Shading trees" if batch.is_in_group("garden_plants") else "Shading buildings"].append(batch)
			batch.hide()
	for car in cars: car.hide()
	if leaves: leaves.hide()
	# Present each caption before submitting its geometry. A first WebGL draw
	# can block the main thread until the browser has linked the programs.
	var shots := [0,1,2,4]
	var index := 0
	for label in groups:
		await report.call(label,63 + index*3)
		if index == 0: add_child(cam)
		tour.time = shots[index] * tour.SECONDS
		tour.shot(cam,track)
		for mesh in groups[label]: mesh.show()
		await get_tree().process_frame
		for mesh in groups[label]: mesh.hide()
		index += 1
	await report.call("Shading karts",75)
	for group in groups.values():
		for mesh in group: mesh.show()
	for car in cars: car.show()
	if leaves: leaves.show()
	tour.time = 0.0

func build_sunberry(report: Callable):
	var renderer := RenderingServer.get_current_rendering_method()
	# Pool light under alternating pairs of recessed ceiling fixtures.
	for i in range(447,505,14) if not OS.has_feature("web") else []:
		var lamp := OmniLight3D.new()
		lamp.position = track.sample(float(i) / track.sample_count) + Vector3.UP * 6.5
		lamp.light_color = Color("ffbf70")
		lamp.omni_range = 11
		lamp.omni_attenuation = 0.6
		lamp.light_energy = 1.2
		track.add_child(lamp)
	var sections := {
		"Planting trees": [load("res://island.glb"), load("res://landmarks.glb")],
		"Building the mountain pass": [load("res://mountain.glb"), load("res://alpine.glb")],
		"Planting roadside gardens": [load("res://verge.glb"), load("res://park.glb")],
		"Building city streets": [load("res://cars.glb"), load("res://boulevard.glb")],
		"Setting up the harbor": [load("res://coast.glb")],
	}
	var amount := 40
	for section in sections:
		if report.is_valid(): await report.call(section, amount)
		for model in sections[section]:
			track.add_child(model.instantiate())
		amount += 2
	preload("res://bay.gd").dress(track)
	if report.is_valid(): await report.call("Applying surface materials", 50)
	var foliage := ShaderMaterial.new()
	foliage.shader = load("res://canopy.gdshader")
	foliage.set_shader_parameter("bay", true)
	foliage.set_shader_parameter("boughs", load("res://island_boughs.png"))
	var skyline := ShaderMaterial.new()
	skyline.shader = load("res://alpine.gdshader")
	skyline.set_shader_parameter("summits", load("res://alpine_Summits.png"))
	var cliff := ShaderMaterial.new()
	cliff.shader = load("res://outcrop.gdshader")
	cliff.set_shader_parameter("granite", load("res://mountain_Granite.png"))
	cliff.set_shader_parameter("grass", load("res://mountain_Meadow.png"))
	var campus := ShaderMaterial.new()
	campus.shader = load("res://campus.gdshader")
	campus.set_shader_parameter("shops",load("res://boulevard_bay_shops.png"))
	campus.set_shader_parameter("panorama",load("res://summer.jpg"))
	var asphalt := ShaderMaterial.new()
	asphalt.shader = load("res://road/asphalt.gdshader")
	asphalt.set_shader_parameter("aggregate", load("res://road/circuit_TarmacBase Color.png"))
	asphalt.set_shader_parameter("grain", load("res://road/circuit_TarmacNormal.png"))
	asphalt.set_shader_parameter("indirect", load("res://road/indirect.png"))
	asphalt.set_shader_parameter("baked_bounce", renderer != "forward_plus")
	asphalt.set_shader_parameter("baked_lamps",OS.has_feature("web"))
	var lawns := {}
	var paint = load("res://scenery_finish.gd").new() if OS.has_feature("web") else null
	for mesh in track.find_children("*","MeshInstance3D",true,false):
		mesh.gi_mode = GeometryInstance3D.GI_MODE_STATIC
		if mesh.name in ["signal", "diode"]:
			grid_lights.append(mesh)
		elif mesh.name in ["Grid bloom","Gallery bloom","Beacon bloom"]:
			var halo := ShaderMaterial.new()
			halo.shader = load("res://road/grid_glow.gdshader")
			mesh.material_override = halo
			mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			mesh.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
		elif mesh.name == "Tarmac":
			mesh.material_override = asphalt
		elif mesh.name == "Sunberry":
			# The island also contains towers and glass. Only shade its terrain.
			for i in mesh.mesh.get_surface_count():
				var material = mesh.mesh.surface_get_material(i)
				if material.resource_name == "Wild meadow":
					mesh.set_surface_override_material(i, _grass(material, false))
		elif mesh.name in ["Meadow","Shoulder","verge","Beacon meadow"]:
			mesh.material_override = _grass(mesh.mesh.surface_get_material(0), false)
		elif mesh.name.begins_with("Greenway ") or mesh.name.begins_with("Avenue gardens ") or mesh.name == "Gardens":
			var source = mesh.mesh.surface_get_material(0)
			if not lawns.has(source):
				lawns[source] = _grass(source, true)
			mesh.material_override = lawns[source]
		elif mesh.mesh.get_surface_count() == 1 and mesh.mesh.surface_get_material(0) != null and mesh.mesh.surface_get_material(0).resource_name == "Shopfronts":
			mesh.material_override = campus
		elif mesh.name in ["Midway arrows","Pier","Pier regatta","Midway crown","Gelato gardens","Midway booths","Sunset carousel","Pier roller coaster","Festival LEDs","Festival host","Promenade festival audience"]:
			# Shared atlas supplies a little fill on the pier and beneath the canopy, including on WebGL.
			var lit := mesh.mesh.surface_get_material(0).duplicate() as StandardMaterial3D
			lit.emission_enabled = true
			lit.emission_texture = lit.albedo_texture
			lit.emission_energy_multiplier = 1.15 if mesh.name == "Festival LEDs" else 0.26
			mesh.material_override = lit
		elif mesh.name.begins_with("Alpine ridge "):
			mesh.material_override = skyline
			mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			mesh.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
		elif mesh.name in ["Beacon reef","Beacon tide pools","Capri headlands","East breakers","Falls ledge","Beacon Island","Fox garden","Mill banks","Mill shallows"]:
			# Retain the painted architecture and foliage on mixed coastal meshes.
			for surface in mesh.mesh.get_surface_count():
				if mesh.mesh.surface_get_material(surface).resource_name in ["granite","stone","slate","chalk"]:
					mesh.set_surface_override_material(surface,cliff)
		elif mesh.name.begins_with("Mill arrows ") or mesh.name in ["Midway lamps","Pier bulbs","Beacon lens","Guardian light","Mill lanterns","Arcade lights","Terrace lights"]:
			var lens := StandardMaterial3D.new()
			lens.albedo_color = Color("ffac2d")
			lens.emission_enabled = true
			# Share the double-sided glow shader already used by the scenery.
			if OS.has_feature("web"): lens.cull_mode = BaseMaterial3D.CULL_DISABLED
			lens.emission = Color("ffae32")
			lens.emission_energy_multiplier = 2.8
			if mesh.name == "Guardian light":
				lens.albedo_color = Color("57eeff")
				lens.emission = Color("31ceff")
				lens.emission_energy_multiplier = 1.65
			mesh.material_override = lens
		elif mesh.name in ["Beacon falls","Mill stream"]:
			var falls := ShaderMaterial.new()
			falls.shader = load("res://waterfall.gdshader")
			falls.set_shader_parameter("mill_race",mesh.name == "Mill stream")
			falls.set_shader_parameter("ripples",load("res://ripples.png"))
			mesh.material_override = falls
			if mesh.name == "Mill stream":
				_add_mill_effects()
		elif mesh.name == "Bay water":
			var water := ShaderMaterial.new()
			water.shader = load("res://ocean.gdshader")
			water.set_shader_parameter("ripples",load("res://ripples.png"))
			mesh.material_override = water
			mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			mesh.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
		elif mesh.name in ["Granite","PinecrestOutcrops"]:
			mesh.material_override = cliff
		elif mesh.name.begins_with("Canopy_") or mesh.name in ["Garden foliage","MillPines"]:
			mesh.material_override = foliage
		elif mesh.name == "Spruce":
			var spruce := foliage.duplicate() as ShaderMaterial
			spruce.set_shader_parameter("boughs", load("res://mountain_Spruce.png"))
			spruce.set_shader_parameter("has_bark", false)
			mesh.material_override = spruce
		if paint: paint.apply(mesh)
	if report.is_valid(): await report.call("Setting view distances", 52)
	scenery.configure(track)

func _add_mill_effects():
	var mist := ShaderMaterial.new()
	mist.shader = preload("res://mill_mist.gdshader")
	mist.set_shader_parameter("ripples", preload("res://ripples.png"))
	for tier in 3:
		var cloud := MeshInstance3D.new()
		var plane := QuadMesh.new()
		plane.size = [Vector2(18,12), Vector2(13,6), Vector2(17,10)][tier]
		cloud.name = "Mill spray " + str(tier)
		cloud.mesh = plane
		cloud.material_override = mist
		cloud.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		cloud.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
		cloud.position = [Vector3(101,23,-225.4), Vector3(104,32,-231.8), Vector3(91.9,38.05,-118.73)][tier]
		if tier == 2:
			cloud.name = "Mill chimney plume"
			cloud.material_override = mist.duplicate()
			cloud.material_override.set_shader_parameter("chimney",true)
		track.add_child(cloud)


func beep(hz:int):
	if not ui.sound: return
	note.volume_db = -5 if hz in [1050,1300] else 0
	note.stream = tones[hz]
	note.play()

func make_tone(hz: int) -> AudioStreamWAV:
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = 22050
	var bytes := PackedByteArray()
	bytes.resize(6600)
	for i in 3300:
		bytes.encode_s16(i*2, int(5500*sin(TAU*hz*i/22050.0)*(1.0-i/3300.0)))
	wav.data = bytes
	return wav

func forward(t:float) -> Vector3:
	return (track.sample(t+0.001)-track.sample(t-0.001)).normalized()

func place(car:Node3D, meters:float, lane:float, angle:float):
	var t:float = meters / track.length
	var dir := forward(t)
	car.position = track.sample(t) + dir.cross(Vector3.UP).normalized()*lane
	if not sunberry: car.position.y = track.surface_y(car.position,t)
	car.look_at(car.position+dir.rotated(Vector3.UP,-angle))

func warm_effects():
	# WebGL compiles variants on draw. Submit real geometry behind the opaque
	# loading screen, with the same vertex layouts and instancing as during play.
	var batch := Node3D.new()
	cam.add_child(batch)
	items.prewarm(batch)
	batch.position = Vector3(-0.49, 0, -1)
	batch.scale = Vector3.ONE * 0.035
	var jet: CPUParticles3D = Kart.BOOST.instantiate()
	jet.preprocess = jet.lifetime
	jet.emitting = true
	batch.add_child(jet)
	var sparks := MeshInstance3D.new()
	sparks.mesh = cars[0]._sparks.mesh
	sparks.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	batch.add_child(sparks)
	var strip := MultiMeshInstance3D.new()
	strip.multimesh = MultiMesh.new()
	strip.multimesh.transform_format = MultiMesh.TRANSFORM_3D
	strip.multimesh.mesh = marks.multimesh.mesh
	strip.multimesh.instance_count = 1
	strip.multimesh.set_instance_transform(0, Transform3D.IDENTITY)
	strip.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	batch.add_child(strip)
	cars[0].bonk(1.0)
	await RenderingServer.frame_post_draw
	cars[0].reset_bonk()
	batch.queue_free()

func set_flythrough(enabled: bool):
	sun.directional_shadow_max_distance = 360.0 if enabled else 180.0
	get_viewport().mesh_lod_threshold = race_lod * (0.55 if enabled else 1.0)
	scenery.set_flythrough(enabled)
	if tour.leaves: tour.leaves.visible = enabled

func end_tour():
	set_flythrough(false)
	tour.cue.stop()
	ui.tour_bar.hide()
	if leaves: leaves.show()

# Draw the starting grid and both ends of each pan behind the loading
# canvas. Loading a PackedScene alone does not compile WebGL shaders.
func prepare_tour(is_trial: bool, progress: ProgressBar, stage: Label):
	start(is_trial, true)
	state = "loading"
	cam.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	cam.fov = experimental_fov() if player.original else 62.0
	chase(1.0)
	# Draw the rigged racers before the pickup and particle programs. Hiding
	# their parents preserves trial-specific visibility on boxes and racers.
	track.hide()
	items.hide()
	if leaves: leaves.hide()
	await get_tree().process_frame
	stage.text = "Shading effects"
	progress.value = 78
	await get_tree().process_frame
	track.show()
	items.show()
	if leaves: leaves.show()
	if DisplayServer.get_name() != "headless":
		await warm_effects()
		progress.value = 81
		if OS.has_feature("web") and sunberry:
			stage.text = "Shading the tunnel"
			var samples := [407,442,480,506]
			for i in samples.size():
				var sample: int = samples[i]
				cam.position = track.sample(float(sample)/track.sample_count)+Vector3.UP*3.25
				cam.look_at(track.sample(float(sample+17)/track.sample_count)+Vector3.UP)
				await RenderingServer.frame_post_draw
				progress.value = 81 + 3.0*(i+1)/samples.size()
		stage.text = "Preparing the starting grid"
		driver_view(0.0)
		await RenderingServer.frame_post_draw
	progress.value = 85
	if leaves: leaves.hide()
	set_flythrough(true)
	ui.tour_bar.show()
	var count: int = tour.titles().size()
	# Visit shots in reverse order so the final frame is the opening view.
	for i in range(count-1,-1,-1):
		stage.text = "Preparing " + tour.titles()[i]
		for fraction in [0.999,0.0]:
			tour.time = (i+fraction)*tour.SECONDS
			tour.shot(cam,track)
			if DisplayServer.get_name() != "headless":
				await RenderingServer.frame_post_draw
			progress.value += 14.0/(count*2)

func begin_tour(is_trial: bool):
	if state != "loading": start(is_trial, true)
	set_flythrough(true)
	state = "intro"
	tour.time = 0
	ui.results.hide()
	ui.hud.hide()
	ui.tour_bar.show()
	if leaves: leaves.hide()
	if ui.sound: tour.cue.play()
	cam.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	tour.shot(cam,track)

func experimental_fov() -> float:
	var area := get_viewport().get_visible_rect().size
	return chase_rig.PORTRAIT_FOV if ui.phone and area.y > area.x else chase_rig.FOV

func driver_view(t: float):
	var blend := smoothstep(0.0,1.0,t)
	var dir := slope_heading(player)
	var pos := cars[0].position
	var angle := lerpf(-PI*0.77,0.0,blend)
	if player.original:
		# Orbit in the road frame at the gameplay radius and elevation.
		var up := dir.cross(Vector3.UP).cross(dir).normalized()
		cam.fov = experimental_fov()
		cam.position = pos - dir.rotated(up,angle)*chase_rig.DISTANCE + up*chase_rig.HEIGHT
		cam.look_at(pos + up*chase_rig.AIM,up)
		return
	cam.fov = lerpf(43,62,blend)
	cam.position = pos-dir.rotated(Vector3.UP,angle)*lerpf(4.35,6.5,blend)+Vector3.UP*(lerpf(1.7,3.25,blend)+sin(blend*PI)*0.85)
	cam.look_at(pos+Vector3.UP*0.95+dir*3.3*blend*blend)

func countdown_message() -> String:
	# Use the race clock for both picture and sound, even during slow frames.
	var count := ceili(-elapsed-0.000001)
	var message := str(count) if count > 0 else ("GO!" if elapsed<0.8 else "")
	if ui.sound and message != "" and message != ui.message_label.text:
		score.cue(preload("res://soundtrack/go.wav") if count == 0 else preload("res://soundtrack/tick.wav"))
	return message

func countdown():
	end_tour()
	state = "race"
	ui.show_race(trial)
	ui.message_label.text = countdown_message()
	cam.fov = 62
	if ui.phone: ui.layout_phone()
	if player.original: cam.fov = experimental_fov()
	cam.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_ON
	chase(1.0)
	cam.reset_physics_interpolation()

func menu():
	score.reset()
	end_tour()
	state = "menu"
	for car in cars: car.set_boosting(false)
	ui.results.hide()
	ui.hud.hide()
	return_requested.emit()

func grid_slot(i: int) -> Vector2:
	return Vector2(-GRID_SETBACK - i * GRID_STEP, (i - (cars.size() - 1) * 0.5) * GRID_SPACING)

func paint_grid():
	# One textured mesh for all four markings, including on WebGL.
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in cars.size():
		var slot := grid_slot(i)
		var t: float = slot.x / track.length
		var along := forward(t).normalized()
		var right := along.cross(Vector3.UP)
		var centre: Vector3 = track.sample(t) + right * slot.y + along * 2.16 + Vector3.UP * 0.014
		if not sunberry: centre.y = track.ground_y(centre)+0.04
		for corner in [Vector2.ZERO, Vector2.RIGHT, Vector2.ONE, Vector2.ZERO, Vector2.ONE, Vector2.DOWN]:
			surface.set_uv(corner)
			surface.set_normal(Vector3.UP)
			var vertex: Vector3 = centre + right * (0.5 - corner.x) * 3.2 + along * (corner.y - 0.5) * 1.48
			if not sunberry: vertex.y = track.ground_y(vertex)+0.055
			surface.add_vertex(vertex)
	var paint := StandardMaterial3D.new()
	paint.albedo_texture = preload("res://road/grid_marks.svg")
	# On WebGL use the same mipmapped sampler as the other cutouts.
	if not OS.has_feature("web"):
		paint.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	paint.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
	paint.cull_mode = BaseMaterial3D.CULL_DISABLED
	paint.roughness = 0.9
	var marks_mesh := MeshInstance3D.new()
	marks_mesh.name = "Start brackets"
	marks_mesh.mesh = surface.commit()
	marks_mesh.material_override = paint
	marks_mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	track.add_child(marks_mesh)

func start(is_trial:bool, touring := false):
	score.reset()
	for lamp in grid_lights: lamp.show()
	trial = is_trial
	if legacy == "canyon": track.set_trial(trial)
	lap = 1
	state = "race"
	elapsed = -3.0
	marks.reset()
	pilots = [Rival.new(),Rival.new(),Rival.new()]
	racers.clear()
	for i in cars.size():
		cars[i].reset_bonk()
		var slot := Vector2.ZERO if trial and i == 0 else grid_slot(i)
		racers.append(Racer.new(self, i, slot.x, slot.y))
	player = racers[0]
	items.reset(is_trial)
	blackout.color.a = 0
	for i in 3: cars[i+1].visible = not trial
	grid(0,0)
	for car in cars: car.reset_physics_interpolation()
	if not touring: countdown()

func _input(event):
	if state == "loading": return
	var skip_key: bool = event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_SPACE
	var skip_touch: bool = event is InputEventScreenTouch and event.pressed and ui.phone
	if state in ["intro","driver"] and (skip_key or skip_touch):
		score.reset()
		countdown()
		get_viewport().set_input_as_handled()
		return
	if event.is_action_pressed("ui_cancel") and state not in ["menu","race"]: menu()

func _process(delta):
	if state != "loading": scenery.turn_mills(delta)
	_update_view(delta)
	if beach and state != "loading":
		track.water_view(cam,atmosphere,sun)
	if sunberry and scenery.web and state != "loading": scenery.cull(cam.get_global_transform_interpolated().origin)

func _update_view(delta):
	if state == "loading": return
	var sample_index:float = fposmod(player.progress_m/track.length,1.0)*track.sample_count if player else 0.0
	var audible: bool = state == "race" and ui.sound
	if legacy == "canyon":
		tunnel_audio.update(sample_index if audible else 0.0,397.,448.)
	else:
		tunnel_audio.update(sample_index if sunberry and audible else 0.0)
	tour.mix_region(delta, sample_index, state == "intro", ui.sound and state in ["intro","race"])
	if state == "intro":
		tour.time += delta
		if tour.time >= tour.SECONDS * tour.titles().size():
			tour.cue.stop()
			ui.tour_bar.hide()
			set_flythrough(false)
			state = "driver"
			tour.time = 0.0
			driver_view(0)
			if ui.sound: score.cue(preload("res://soundtrack/grid.ogg"))
		else:
			tour.shot(cam,track)
		return
	if state == "driver":
		tour.time += delta
		driver_view(minf(1.0,tour.time/2.0))
		if tour.time >= 4.0: countdown()
		return
	engine.active(ui.sound and state == "race")
	clock += delta
	if leaves: leaves.follow_kart(cars[0])
	if state == "race" and player.lost == 0:
		var portrait: bool = ui.phone and ui.hud.size.y > ui.hud.size.x
		if player.original:
			var base := experimental_fov()
			cam.fov = move_toward(cam.fov,base*(1.1 if player.boost > 0 else 1.0),delta*16)
		else:
			cam.fov = lerpf(cam.fov,(85 if portrait else 62)+player.speed*0.38,1-exp(-delta*5))

func slope_heading(r: Racer) -> Vector3:
	if wall_ride: return r.heading.slide(track.surface_up(r.car.position,r.progress_m/track.length)).normalized()
	if r.original:
		return (r.heading + Vector3.UP*r.original.grade).normalized()
	var t: float = r.progress_m/track.length
	if track.on_bridge(r.car.position):
		var grade: float = track.surface_y(r.car.position+r.heading,t)-track.surface_y(r.car.position-r.heading,t)
		return (r.heading+Vector3.UP*grade*0.5).normalized()
	var tangent := forward(t)
	var grade := tangent.y / tangent.slide(Vector3.UP).length()
	return (r.heading + Vector3.UP*grade*r.heading.dot(tangent)).normalized()

func chase(delta:float):
	if player.lost > 0: return
	var dir := slope_heading(player)
	var pos := cars[0].position
	if wall_ride:
		chase_rig.follow(cam,delta,pos,dir,track.surface_up(pos,player.progress_m/track.length),state=="finish")
		return
	if player.original:
		chase_rig.follow(cam,delta,pos,dir,dir.cross(Vector3.UP).cross(dir).normalized(),state=="finish")
		return
	chase_rig.forward = Vector3.ZERO
	var distance := 6.5
	var target := pos-dir*distance+Vector3.UP*3.25
	cam.position = cam.position.lerp(target,1-exp(-delta*14))
	cam.look_at(pos+Vector3.UP*0.95+dir*3.3)

func _physics_process(delta):
	if state == "finish" and player.original: chase(delta)
	if state != "race": return
	var steer := float(Input.is_key_pressed(KEY_RIGHT) or Input.is_key_pressed(KEY_D))-float(Input.is_key_pressed(KEY_LEFT) or Input.is_key_pressed(KEY_A))
	var gas := Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP)
	var brake := Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN)
	var jump := Input.is_key_pressed(KEY_SPACE)
	var fire := Input.is_key_pressed(KEY_F)
	if ui.phone:
		var pad = ui.touch
		if pad.stick_id >= 0: steer = pad.steer()
		gas = gas or pad.axis.y < -0.2
		brake = brake or pad.axis.y > 0.2
		jump = jump or pad.jump_id >= 0 or pad.tap_jump
		fire = fire or pad.item_id >= 0 or pad.tap_item
		pad.tap_jump = false
		pad.tap_item = false
	step(delta,steer,gas,brake,jump,fire)
	# Both transforms advance on the same tick and interpolate together.
	chase(delta)

func step(dt:float, steer:float, gas:bool, brake:bool, slide:bool, use_item:=false):
	var before := elapsed
	elapsed += dt
	if legacy=="canyon": track.update_press(elapsed)
	if legacy=="purr": track.swing(elapsed)
	if absf(elapsed) < 0.00001: elapsed = 0.0
	if before < 0 and elapsed >= 0:
		for lamp in grid_lights: lamp.hide()
	if not trial and elapsed >= 0:
		items.control(dt,use_item)
	var was_lost := player.lost > 0
	player.drive(self,before,dt,steer,gas,brake,slide)
	if player.lost > 0:
		gas = false
		if not was_lost:
			cam.reset_physics_interpolation()
			items.cancel(0)
		blackout.color.a = 1-smoothstep(0.06,0.46,player.lost)
	elif was_lost:
		blackout.color.a = 1
		cam.fov = 62
		if ui.phone: ui.layout_phone()
		chase(1)
		cam.reset_physics_interpolation()
	elif blackout.color.a > 0:
		blackout.color.a = maxf(0,blackout.color.a-dt/0.35)
	engine.drive(dt, player.speed, gas, elapsed < 0 and gas, player.boost > 0, absf(player.slip) if player.drift else 0.0, elapsed, player.original != null)
	if not trial:
		for i in 3: pilots[i].drive(self,i,before,dt)
		separate_karts()
		if elapsed >= 0: items.tick(dt)
	if legacy=="canyon":
		for i in (1 if trial else 4): track.check_press(racers[i])
	if legacy=="purr" and elapsed>=0:
		for i in (1 if trial else 4): track.check_yarn(racers[i])
	grid(dt,steer)
	# Keep signed distance for race progress, but never undo an earned lap.
	lap = clampi(1+floori(player.progress_m/track.length),lap,3)
	if ui.sound and elapsed >= 0 and lap > score.lap: score.advance(lap)
	var msg := countdown_message()
	var course := forward(player.progress_m / track.length)
	if track.on_bridge(player.car.position):
		course = track.bridge_direction(player.car.position)
	var alignment := player.heading.dot(course)
	ui.wrong_way.visible = elapsed >= 0 and not player.lost and not player.damage and alignment < (-0.08 if ui.wrong_way.visible else -0.3)
	ui.update_hud(lap,rank,player.speed*3.6,maxf(0,elapsed),player.charge,minf(1,player.boost/1.7),msg)
	if player.progress_m>=3*track.length:
		state = "finish"
		for car in cars: car.set_boosting(false)
		var result := "PLACE %d / 4" % rank
		if trial:
			var best:float = record.get_value("trial",best_key,INF)
			result = "NEW BEST!" if elapsed<best else "BEST %.2f s" % best
			if elapsed<best and persist_records:
				record.set_value("trial",best_key,elapsed)
				record.save("user://sunberry_gp.cfg")
		ui.finish("%s   •   %.2f s" % [result,elapsed])
		beep(1300)


func separate_karts():
	for i in 4:
		for j in range(i+1,4):
			var a := racers[i]
			var b := racers[j]
			if absf(wrapf(a.progress_m-b.progress_m,-track.length*0.5,track.length*0.5)) >= 2.45: continue
			if a.damage or b.damage or a.lost or b.lost: continue
			if a.car.position.distance_squared_to(b.car.position)>9: continue
			var gap := a.lateral-b.lateral
			if absf(gap) >= 1.6: continue
			var push := (1.6-absf(gap))*0.5*(1 if gap >= 0 else -1)
			a.lateral += push
			b.lateral -= push
			# Separate positions only. Never feed an impact into steering or throttle.
			a.car.bonk(-signf(push))
			b.car.bonk(signf(push))
			for r in [a,b]:
				var t: float = r.progress_m/track.length
				if wall_ride:
					r.lateral = track.safe_lane(t,r.lateral,.88)
					r.car.position = track.contact(t,r.lateral)
					continue
				var right := forward(t).cross(Vector3.UP).normalized()
				var center: Vector3 = track.sample(t)
				if track.on_bridge(r.car.position):
					right = track.bridge_direction(r.car.position).cross(Vector3.UP)
				r.car.position = track.constrain(r.car.position+right*(push if r==a else -push),t,0.88)
				r.car.position.y = track.surface_y(r.car.position,t)
				r.lateral = (r.car.position-center).dot(right)

func grid(dt: float, _steer: float):
	rank = 1
	for i in range(1 if trial else 4):
		var r := racers[i]
		if r.progress_m > player.progress_m: rank += 1
		var dir := slope_heading(r)
		var up: Vector3 = track.surface_up(r.car.position,r.progress_m/track.length) if not sunberry else Vector3.UP
		r.car.look_at(r.car.position+dir.rotated(up if wall_ride else Vector3.UP,-r.slip),up)
		var rev := clampf((r.launch_start+elapsed)*1.5+0.2,0,1) if elapsed<0 and r.launch_start>0 else 0.0
		r.car.motion(rev,elapsed,r.air/Racer.HOP,r.spin/r.spin_duration,Racer.Original.PEAK if r.original else 0.36)
		if r.lost > 0:
			r.car.model.position.y = -2.6*smoothstep(0.0,0.36,Racer.RESPAWN-r.lost)
		elif r.damage > 0:
			# Spin about the kart center while the chase camera follows the chassis.
			var time := 2.0-r.damage
			var arc := time/1.0 if time < 1 else ((time-1)/0.6 if time < 1.6 else (time-1.6)/0.4)
			var height := 2.65 if time < 1 else (1.0 if time < 1.6 else 0.42)
			var angle := -TAU*smoothstep(0,1,time)
			r.car.model.rotation.x = angle
			var pivot := Vector3.UP*0.85
			r.car.model.position = pivot-pivot.rotated(Vector3.RIGHT,angle)+Vector3.UP*height*4*arc*(1-arc)
		var wheel_speed := r.speed
		var sparks := r.drift
		if r.original:
			sparks = r.drift and r.original.drift_time > 0.6
			if rev > 0:
				wheel_speed = rev*Racer.CRUISE
				if not r.rubber_down:
					marks.burnout(r.car._wheels,track,r.heading)
					r.rubber_down = true
		r.car.animate(wheel_speed,r.steer,sparks,r.boost>0,dt)
	marks.trace(cars[0]._wheels, track, player.drift and player.air <= 0 and player.spin == 0, -cars[0].basis.z)
