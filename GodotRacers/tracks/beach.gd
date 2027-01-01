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
	# Keep the edge of the reef clear of the bridge standards.
	for id in ["coral_sponge_044","coral3_low_015","coral_sponge_red_033","coral_sponge_yellow_027","coral_sponge_116","coral_sponge_red_048","coral_sponge_101","coral_sponge_102"]:
		model.find_child(id,true,false).position.x += 5.4/model.scale.x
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
	preload("res://tracks/cove.gd").new().setup(self,model)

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

# The castle sits on the submerged straight. The two lanes share one
# progress coordinate, so both routes count equally and rejoin naturally.
const GATE_INDEX := 148
const PIER_HALF := 2.1
const GATE_LANE := 7.5

func divider_weight(index: float) -> float:
	return smoothstep(GATE_INDEX-22,GATE_INDEX-8,index)*(1.0-smoothstep(GATE_INDEX+4,GATE_INDEX+15,index))

func constrain(point: Vector3,t: float,radius: float) -> Vector3:
	var right := (sample(t+0.001)-sample(t-0.001)).cross(Vector3.UP).normalized()
	var lateral := (point-sample(t)).dot(right)
	var limit := clampf(lateral,radius-half_width(t),right_width(t)-radius)
	var weight := divider_weight(fposmod(t,1.0)*sample_count)
	var inner := PIER_HALF*weight+radius*smoothstep(0.,.09,weight)
	if absf(limit)<inner:
		limit = inner if lateral>=0.0 else -inner
	return point+right*(limit-lateral)

# Shared rival steering hook. Choose a lane well before the stone nose.
func campus_lane(t: float,lane: float) -> float:
	var index := fposmod(t,1.0)*sample_count
	var split := smoothstep(GATE_INDEX-43,GATE_INDEX-23,index)*(1.0-smoothstep(GATE_INDEX+13,GATE_INDEX+32,index))
	return lerpf(lane,GATE_LANE if lane>=0 else -GATE_LANE,split)

func setup_water(model: Node3D):
	# Replace the nested imported water sheets with one continuous sea.
	model.find_child("water_surface",true,false).hide()
	var water := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(1500,1500)
	plane.subdivide_depth = 224
	plane.subdivide_width = 224
	water.mesh = plane
	water.position = Vector3(-110,sea_level,140)
	add_child(water)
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
	# Blue skylight fills the shaded reef. Keep the road clear near the
	# chase camera and let the more distant shoreline fade into sea mist.
	env.fog_depth_begin = 6.
	env.fog_depth_end = lerpf(410.,165.,pow(depth,.35))
	env.fog_depth_curve = lerpf(.79,1.07,depth)
	env.fog_density = lerpf(.41,.86,depth)
	env.fog_sky_affect = lerpf(.12,1.,depth)
	env.fog_light_color = Color("a6c4ee").lerp(Color("389bad"),depth)
	sun.light_color = Color("ffe2bf").lerp(Color("a9eaff"),depth)
	env.adjustment_saturation = 1.08
	env.adjustment_contrast = .985
	env.ambient_light_color = Color("aecaff")
	env.ambient_light_energy = .41
	env.glow_bloom = .05
	sun.light_energy = .895 if not env.sdfgi_enabled else 1.48

# Group sea fans in one draw on the existing sponge beds flanking the bridge.
func plant_reef(model: Node3D):
	var fan := preload("res://tracks/staghorn.gd").new().mesh()
	var beds := []
	for sponge in model.find_children("coral_sponge*", "MeshInstance3D", true, false):
		var center: Vector3 = model.transform * sponge.transform * sponge.mesh.get_aabb().get_center()
		if center.z > 219 and center.z < 335 and center.x > -190 and center.x < -72:
			beds.append(center)
	# Carry the same reef around the castle approach, beyond both shoulders.
	for i in [111,116,122,127,132,140]:
		var t:=float(i)/sample_count
		var across:=(sample(t+.001)-sample(t-.001)).cross(Vector3.UP).normalized()
		for j in [-1,1]:
			var point:Vector3=sample(t)+across*j*18.
			point.y=surface_y(point,t)
			beds.append(point)
	var reef := MultiMeshInstance3D.new()
	reef.name = "BridgeReef"
	reef.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	reef.visibility_range_end = 210
	var fans := MultiMesh.new()
	fans.transform_format = MultiMesh.TRANSFORM_3D
	fans.use_colors = true
	fans.mesh = fan
	fans.instance_count = beds.size()*2
	var palette := [Color("ff7c03"),Color("9d27ec"),Color("f70b3c"),Color("41dc38"),Color("ff4610"),Color("fa1454")]
	var rng := RandomNumberGenerator.new()
	rng.seed = 783
	for i in fans.instance_count:
		var height := rng.randf_range(4.1,7.3) if i%2 == 0 else rng.randf_range(2.2,4.4)
		if beds[i/2].z>310 and beds[i/2].x< -150: height*=.86
		var basis_fan := Basis(Vector3.UP,rng.randf_range(0,TAU)).scaled(Vector3.ONE*height)
		var anchor: Vector3 = beds[i/2] + Vector3(1.45 if i%2 else -1.45,0,rng.randf_range(-1,1))
		fans.set_instance_transform(i,Transform3D(basis_fan,anchor-Vector3.UP*.38))
		var hue := (i/2 + (3 if i%2 else 0)) % palette.size()
		fans.set_instance_color(i,palette[hue])
	var tint := StandardMaterial3D.new()
	tint.vertex_color_use_as_albedo = true
	tint.vertex_color_is_srgb = true
	tint.roughness = 0.46
	tint.emission_enabled = true
	tint.emission_operator = BaseMaterial3D.EMISSION_OP_MULTIPLY
	tint.emission = Color.WHITE
	tint.emission_energy_multiplier = 0.05
	reef.material_override = tint
	reef.multimesh = fans
	add_child(reef)
