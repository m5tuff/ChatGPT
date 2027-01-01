extends "res://track.gd"
## Beach Track has no out-of-bounds water trigger. The course file provides
## evenly spaced road samples and the actual playable margins at each one.
var heights := PackedFloat32Array()
var profile_step := 1.0
var pad_offsets := PackedFloat32Array()
var vents := PackedVector3Array()
var sea_level := 0.0
const PROFILE_SIZE := 25
var pickups := PackedVector3Array()
var right_edges := PackedFloat32Array()

func build(report := Callable()) -> void:
	var route = JSON.parse_string(FileAccess.get_file_as_string("res://road/beach.json"))
	profile_step = route.scale * 0.5
	sea_level = -5.12572 * route.scale
	for p in route.path:
		_points.append(Vector3(p[0],p[1],p[2]))
		widths.append(p[3])
		right_edges.append(p[4])
		for j in PROFILE_SIZE: heights.append(p[5+j])
	sample_count = _points.size()
	await index_route(report)
	if report.is_valid(): await report.call("Placing beach scenery",40)
	var model: Node3D = load("res://tracks/beach.glb").instantiate()
	model.scale = Vector3.ONE*route.scale
	add_child(model)
	# Retract the tentacles around the body to leave room for the chase camera.
	var reef := Vector3(-209,0,185)/float(route.scale)
	for part in model.find_children("octopus*", "MeshInstance3D", true, false):
		var shrink := Vector3(0.66,1.0,0.66)
		part.transform = Transform3D(part.basis.scaled(shrink),reef+(part.position-reef)*shrink)
	preload("res://tracks/octopus.gd").new().setup(self,model)
	# Broad canvas stripes stay readable at the distance of the opening pan.
	var ship := model.find_child("ship",true,false) as MeshInstance3D
	for i in ship.mesh.get_surface_count():
		var material := ship.mesh.surface_get_material(i)
		if material and material.resource_name == "sail":
			var sail := material.duplicate() as StandardMaterial3D
			sail.albedo_texture = preload("res://tracks/regatta.svg")
			ship.set_surface_override_material(i,sail)
	for part in model.find_children("coral*", "MeshInstance3D", true, false):
		part.visibility_range_end = 145
		part.visibility_range_end_margin = 8
		part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	plant_reef(model)
	for p in route.pads:
		pads.append(float(p[0])/sample_count)
		pad_offsets.append(p[1])
	for p in route.vents: vents.append(Vector3(p[0],p[1],p[2]))
	for p in route.pickups:
		pickups.append(Vector3(p[0],p[1],p[2]))
	for p in route.get("anchors",[]):
		anchors.append(Vector3(p[0],p[1],p[2]))
	if report.is_valid(): await report.call("Preparing shoreline",50)
	setup_water(model)

func is_water(_point: Vector3,_t: float) -> bool:
	return false

# The island has stacked roads and a jump. Karts stay on the local
# ribbon when their XZ projection intersects another part of the course.
func progress_near(point: Vector3,meters: float) -> float:
	var index := roundi(meters / length * sample_count)
	var best := INF
	var progress := 0.0
	var p := Vector2(point.x,point.z)
	for k in range(index-6,index+7):
		var i := posmod(k,sample_count)
		var d := _flat[i+1]-_flat[i]
		var a := p-_flat[i]
		var u := clampf(a.dot(d)/d.length_squared(),0,1)
		var error := (a-u*d).length_squared()
		if error < best:
			best = error
			progress = (i+u)*length/sample_count
	return progress

func closest_meters(point: Vector3) -> float:
	var key := Vector2i((Vector2(point.x,point.z)/CELL).floor())
	if not _cells.has(key): return super.closest_meters(point)
	var best := INF
	var progress := 0.0
	for i: int in _cells[key]:
		var d := _points[i+1]-_points[i]
		var a := point-_points[i]
		var u := clampf(a.dot(d)/d.length_squared(),0,1)
		var error := (a-u*d).length_squared()
		if error < best:
			best = error
			progress = (i+u)*length/sample_count
	return progress

func surface_y(point: Vector3,t: float) -> float:
	var u := fposmod(t,1.0)*sample_count
	var i := floori(u)
	var across := clampf(12+_lateral(point,t)/profile_step,0,24)
	var j := mini(23,floori(across))
	var a := i*PROFILE_SIZE+j
	var b := ((i+1)%sample_count)*PROFILE_SIZE+j
	return lerpf(lerpf(heights[a],heights[a+1],across-j),lerpf(heights[b],heights[b+1],across-j),u-i)

func surface_up(point: Vector3,t: float) -> Vector3:
	var side := (sample(t+0.001)-sample(t-0.001)).cross(Vector3.UP).normalized()
	var slope := (surface_y(point+side,t)-surface_y(point-side,t))*0.5
	return (Vector3.UP-side*slope).normalized()

func pad_hit(index: int, lateral: float) -> bool:
	return absf(lateral-pad_offsets[index]) <= 3.4


func right_width(t: float) -> float:
	var u := fposmod(t,1.0)*sample_count
	var i := floori(u)
	return lerpf(right_edges[i],right_edges[(i+1)%sample_count],u-i)

func constrain(point: Vector3,t: float,radius: float) -> Vector3:
	var right := (sample(t+0.001)-sample(t-0.001)).cross(Vector3.UP).normalized()
	var lateral := (point-sample(t)).dot(right)
	var limit := clampf(lateral,radius-half_width(t),right_width(t)-radius)
	return point+right*(limit-lateral)

func campus_lane(_t: float,lane: float) -> float:
	return lane

func setup_water(model: Node3D):
	var water := model.find_child("water_surface",true,false) as MeshInstance3D
	var ocean := ShaderMaterial.new()
	ocean.shader = preload("res://tracks/lagoon.gdshader")
	ocean.set_shader_parameter("ripples",preload("res://ripples.png"))
	water.material_override = ocean
	water.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for point in vents:
		var spring := CPUParticles3D.new()
		spring.amount = 36
		spring.lifetime = 2.2
		spring.preprocess = 2.2
		spring.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
		spring.emission_sphere_radius = 1.4
		spring.direction = Vector3.UP
		spring.gravity = Vector3(0,0.9,0)
		spring.initial_velocity_min = 1.4
		spring.initial_velocity_max = 2.6
		spring.scale_amount_min = 0.35
		spring.scale_amount_max = 1.6
		spring.position = point
		var bubble := SphereMesh.new()
		bubble.radius = 0.11
		bubble.height = 0.22
		bubble.radial_segments = 8
		bubble.rings = 4
		var shine := StandardMaterial3D.new()
		shine.albedo_color = Color("acffff")
		shine.metallic = 0.65
		shine.roughness = 0.12
		bubble.material = shine
		spring.mesh = bubble
		spring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(spring)

func water_view(cam: Camera3D,env: Environment,sun: DirectionalLight3D):
	var depth := smoothstep(-0.45,2.4,sea_level-cam.position.y)
	env.fog_depth_begin = lerpf(8,0.4,depth)
	env.fog_depth_end = lerpf(550,85,pow(depth,0.35))
	env.fog_density = lerpf(0.78,1.0,depth)
	env.fog_sky_affect = lerpf(0.035,1,depth)
	env.fog_light_color = Color("a6c8f2").lerp(Color("249bab"),depth)
	sun.light_color = Color("ffdaa6").lerp(Color("9de8ff"),depth)

# Group sea fans in one draw on the existing sponge beds flanking the bridge.
func plant_reef(model: Node3D):
	var fan := model.find_child("coral05*",true,false) as MeshInstance3D
	var bounds := fan.mesh.get_aabb()
	var base := bounds.get_center() - Vector3.UP*bounds.size.y*0.42
	var beds := []
	for sponge in model.find_children("coral_sponge*", "MeshInstance3D", true, false):
		var center: Vector3 = model.transform * sponge.transform * sponge.mesh.get_aabb().get_center()
		if center.z > 219 and center.z < 319 and center.x > -190 and center.x < -72:
			beds.append(center)
	var reef := MultiMeshInstance3D.new()
	reef.name = "BridgeReef"
	reef.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	reef.visibility_range_end = 210
	var fans := MultiMesh.new()
	fans.transform_format = MultiMesh.TRANSFORM_3D
	fans.use_colors = true
	fans.mesh = fan.mesh
	fans.instance_count = beds.size()*2
	var palette := [Color("ffd810"),Color("962eff"),Color("ff3576"),Color("0aff91"),Color("ff8314"),Color("535aff")]
	var rng := RandomNumberGenerator.new()
	rng.seed = 783
	for i in fans.instance_count:
		var height := rng.randf_range(4.5,8.5) if i%2 == 0 else rng.randf_range(2.5,5)
		var basis_fan := Basis(Vector3.UP,rng.randf_range(0,TAU)).scaled(Vector3.ONE*height/bounds.size.y)
		var anchor: Vector3 = beds[i/2] + Vector3(1.45 if i%2 else -1.45,0,rng.randf_range(-1,1))
		fans.set_instance_transform(i,Transform3D(basis_fan,anchor-basis_fan*base))
		var hue := (i/2 + (3 if i%2 else 0)) % palette.size()
		fans.set_instance_color(i,palette[hue])
	var tint := StandardMaterial3D.new()
	tint.vertex_color_use_as_albedo = true
	tint.vertex_color_is_srgb = true
	tint.roughness = 0.8
	tint.emission_enabled = true
	tint.emission_operator = BaseMaterial3D.EMISSION_OP_MULTIPLY
	tint.emission = Color.WHITE
	tint.emission_energy_multiplier = 0.55
	reef.material_override = tint
	reef.multimesh = fans
	add_child(reef)
