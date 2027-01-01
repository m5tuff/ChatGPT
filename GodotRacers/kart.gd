extends Node3D
## Models come from RacersArt/karts.py, godot_driver.py and bake_ion.py. Forward is -Z.
@export_range(0, 3) var driver := 0

const MODELS := [
	preload("res://karts/gear.glb"),
	preload("res://karts/bird.glb"),
	preload("res://karts/fox.glb"),
	preload("res://karts/turtle.glb")
]
const WHITE := Color("f5fcff")
const AQUA := Color("51fff5")
const GOLD := Color("ffbc24")

var model: Node3D
var _head: MeshInstance3D
var _drive: AnimationPlayer
var _rig: Skeleton3D
var _neck: int
var _look_back := 0.0
var _wheels: Array[MeshInstance3D] = []
# GodotKart b3785038, Racer.tscn boostL/boostR. Scale distances and
# velocities 3x for these karts, reverse Z, and share the glow across racers.
const BOOST := preload("res://karts/boost.tscn")
var _jets: Array[CPUParticles3D] = []
var _sparks: MeshInstance3D
const BONK_TIME := 0.44
var _bonk_age := BONK_TIME
var _bonk_side := 1.0
var _glitter := MultiMeshInstance3D.new()
var _suspension := Node3D.new()
var _clock := 0.0
var _roll := [0.0, 0.0, 0.0, 0.0]
var _lean := 0.0

# Batch the drift sparks.
var _points := PackedVector3Array()
var _normals := PackedVector3Array()
var _colors := PackedColorArray()
var _indices := PackedInt32Array()


func _ready() -> void:
	model = MODELS[driver].instantiate()
	add_child(_suspension)
	_suspension.add_child(model)
	if OS.has_feature("web") or driver == 0:
		var finishes := {}
		for part in model.find_children("*", "MeshInstance3D", true, false):
			finish_paint(part, finishes)
	if driver == 0:
		_rig = model.get_node("Pilot/Skeleton3D")
		_neck = _rig.find_bone("Head")
		_drive = model.get_node("AnimationPlayer")
		_drive.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
		_drive.play(&"Drive")
		_pose_driver()
	else:
		_head = model.find_child("Pilot", true, false)
	for i in 4:
		_wheels.append(model.find_child("Tire%d" % i, true, false))
	for s in [-1.0, 1.0]:
		var jet: CPUParticles3D = BOOST.instantiate()
		jet.direction = Vector3(s * 0.13, 0.3, 1)
		jet.position = Vector3(s * 0.29, 0.395, 1.21)
		if driver == 0:
			# Put the emitter just inside the angled nozzle in gear_art.build_kart.
			jet.direction = Vector3(s * 0.16, 0.35, 0.952).normalized()
			jet.position = Vector3(s * 0.511, 0.917, 0.646) + jet.direction * 0.22
		model.add_child(jet)
		_jets.append(jet)
	for s in [-1.0, 1.0]:
		for i in 6:
			var start := Vector3(s * (0.63 + i * 0.035), 0.03, i * 0.107)
			var travel := Vector3(s * 0.09, 0.10 + 0.08 * (i % 3), 0.25 + 0.14 * (i % 2))
			_rod(start, start + travel, 0.032, GOLD if i % 2 else WHITE, 0.001)
	_sparks = _finish(true)
	_sparks.position.z = 0.674 if driver == 0 else 0.78
	_sparks.hide()
	_build_glitter()


func _build_glitter() -> void:
	# A faceted four-point sparkle. All particles share one draw per impact.
	var vertices := PackedVector3Array([Vector3(0,0,0.22)])
	var colors := PackedColorArray([WHITE])
	var faces := PackedInt32Array()
	for i in 8:
		var radius := 1.0 if i%2 == 0 else 0.26
		vertices.append(Vector3.UP.rotated(Vector3.BACK, i*TAU/8)*radius)
		colors.append(WHITE if i%2 == 0 else GOLD)
		faces.append_array(PackedInt32Array([0, (i+1)%8+1, i+1]))
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = vertices
	arrays[Mesh.ARRAY_COLOR] = colors
	arrays[Mesh.ARRAY_INDEX] = faces
	var star := ArrayMesh.new()
	star.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.vertex_color_use_as_albedo = true
	star.surface_set_material(0, mat)
	var burst := MultiMesh.new()
	burst.transform_format = MultiMesh.TRANSFORM_3D
	burst.use_colors = true
	burst.mesh = star
	burst.instance_count = 18
	for i in burst.instance_count:
		burst.set_instance_color(i, [WHITE, GOLD, WHITE, AQUA][i%4])
	_glitter.multimesh = burst
	_glitter.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_glitter.hide()
	add_child(_glitter)


func bonk(side: float) -> void:
	# Ignore sustained contact until the current spring response has settled.
	if _bonk_age < BONK_TIME and _bonk_side != 0: return
	_burst(signf(side))


func land_glitter() -> void:
	_burst(0.0)


func _burst(side: float) -> void:
	_bonk_age = 0.0
	_bonk_side = side
	_glitter.show()
	_update_bonk(0.0)
	_glitter.reset_physics_interpolation()


func reset_bonk() -> void:
	_bonk_age = BONK_TIME
	_suspension.transform = Transform3D.IDENTITY
	_glitter.hide()


func _update_bonk(delta: float) -> void:
	_bonk_age += delta
	if _bonk_age >= BONK_TIME:
		reset_bonk()
		return
	var t := _bonk_age/BONK_TIME
	var kick := 0.0 if _bonk_side == 0 else sin(t*TAU*1.65)*pow(1.0-t, 2.0)
	# Only move the visual parent. Driver, wheels and frame rock as a unit.
	_suspension.position = Vector3(-_bonk_side*0.16*kick,absf(kick)*0.20,0)
	_suspension.rotation.z = _bonk_side*0.19*kick
	_suspension.scale = Vector3(1+0.07*kick,1-0.13*kick,1)
	# Touchdowns throw glitter from all four tires without a sideways kick.
	var landing := _bonk_side == 0
	for i in _glitter.multimesh.instance_count:
		var side := (-1.0 if i%2 else 1.0) if landing else _bonk_side
		var origin := Vector3(side*0.87,model.position.y+0.52,0.18)
		if landing:
			origin.y = 0.16
			origin.z = -0.75 if i%4 < 2 else 0.75
		var angle := i*2.39996
		var radial := Vector3(side*cos(angle),0,sin(angle))
		var velocity := radial*(2.5+i%5)+Vector3(side*1.4,2+i%7,3.8)
		var pos := origin+radial*0.18+velocity*_bonk_age+Vector3.DOWN*9.8*_bonk_age*_bonk_age
		var radius := (0.08+0.03*(i%4))*(0.78+0.22*sin(angle+t*23.0))*(1-smoothstep(0.4,1.0,t))
		var axes := Basis(Vector3.BACK, angle+t*5.0).scaled(Vector3.ONE*radius)
		_glitter.multimesh.set_instance_transform(i, Transform3D(axes,pos))


func set_boosting(active: bool) -> void:
	for jet in _jets:
		if jet.emitting != active:
			jet.emitting = active


func animate(speed: float, steer: float, drifting: bool, boosting: bool, delta: float) -> void:
	if _bonk_age < BONK_TIME: _update_bonk(delta)
	_clock += delta
	_lean = lerpf(_lean, clampf(steer, -1.0, 1.0), 1.0 - exp(-10.0 * delta))
	for i in _wheels.size():
		# Each hub height is its rolling radius on level ground.
		var radius: float = _wheels[i].position.y if driver == 0 else 0.312
		_roll[i] = fposmod(_roll[i] - speed * delta / radius, TAU)
		var yaw := -0.40 * _lean if i < 2 else 0.0
		_wheels[i].basis = Basis(Vector3.UP, yaw) * Basis(Vector3.RIGHT, _roll[i])
	if _drive:
		_look_back = lerpf(_look_back, 1.0 if speed < -0.05 else 0.0, 1.0 - exp(-6.0 * delta))
		_pose_driver()
	else:
		_head.rotation = Vector3(0.055 if boosting else 0.0, -0.24 * _lean, -0.13 * _lean)
		_head.position.y = 1.51 + sin(_clock * 4.0) * 0.012
	set_boosting(boosting)
	_sparks.visible = drifting and absf(speed) > 2.0
	_sparks.scale = Vector3(1, 0.85 + sin(_clock * 35.0) * 0.40, 0.9 + cos(_clock * 31.0) * 0.28)


func _pose_driver() -> void:
	# The clip runs from left lock through neutral to right lock. Sample it
	# manually so holding a turn keeps the hands and spokes together.
	_drive.seek((_lean + 1.0) * 0.5 * _drive.current_animation_length, true)
	var facing := _rig.get_bone_pose_rotation(_neck)
	var glance := Quaternion(Vector3.UP, deg_to_rad(-105.0))
	_rig.set_bone_pose_rotation(_neck, facing.slerp(glance, _look_back))


func _rod(a: Vector3, b: Vector3, radius: float, color: Color, tip: float = -1.0) -> void:
	var cylinder := CylinderMesh.new()
	cylinder.radial_segments = 16
	cylinder.rings = 0
	cylinder.bottom_radius = radius
	cylinder.top_radius = tip if tip >= 0.0 else radius
	cylinder.height = a.distance_to(b)
	var rotation_basis := Basis(Quaternion(Vector3.UP, (b - a).normalized()))
	var arrays := cylinder.get_mesh_arrays()
	var base := _points.size()
	for vertex in arrays[Mesh.ARRAY_VERTEX]:
		_points.append(rotation_basis * vertex + (a + b) * 0.5)
		_colors.append(color)
	for normal in arrays[Mesh.ARRAY_NORMAL]:
		_normals.append(rotation_basis * normal)
	for index in arrays[Mesh.ARRAY_INDEX]:
		_indices.append(base + index)


func _finish(unshaded := false) -> MeshInstance3D:
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = _points
	arrays[Mesh.ARRAY_NORMAL] = _normals
	arrays[Mesh.ARRAY_COLOR] = _colors
	arrays[Mesh.ARRAY_INDEX] = _indices
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	var material := StandardMaterial3D.new()
	material.vertex_color_use_as_albedo = true
	material.vertex_color_is_srgb = true
	material.roughness = 0.46
	if unshaded:
		material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		# Match the double-sided vertex colors on the impact stars.
		if OS.has_feature("web"): material.cull_mode = BaseMaterial3D.CULL_DISABLED
	mesh.surface_set_material(0, material)
	var instance := MeshInstance3D.new()
	instance.mesh = mesh
	if unshaded:
		instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(instance)
	_points.clear()
	_normals.clear()
	_colors.clear()
	_indices.clear()
	return instance

func motion(rev: float, time: float, hop: float, spin: float, peak := 0.36):
	var shake := rev * sin(time * 92.0)
	var height := 4.0 * hop * (1.0 - hop) * peak
	model.position = Vector3(rev * sin(time * 16.0) * 0.068, height + absf(shake) * 0.024, 0)
	model.rotation = Vector3(shake * 0.019 + sin(-TAU * hop) * 0.10,
		-TAU * smoothstep(0, 1, spin), shake * 0.015)

func finish_paint(body: MeshInstance3D, finishes: Dictionary):
	for i in body.mesh.get_surface_count():
		var finish := body.get_active_material(i) as StandardMaterial3D
		if not finish: continue
		var lacquer := finish.resource_name in ["Bonnet", "Tangerine"]
		if OS.has_feature("web"):
			if not finishes.has(finish):
				finishes[finish] = web_finish(finish, lacquer)
			body.set_surface_override_material(i, finishes[finish])
			continue
		if finish.ao_enabled:
			finish.ao_light_affect = 0.43
		if not lacquer: continue
		var paint := finish.duplicate() as StandardMaterial3D
		paint.clearcoat_enabled = true
		paint.clearcoat = 0.35
		paint.clearcoat_roughness = 0.24
		paint.metallic_specular = 0.52
		body.set_surface_override_material(i, paint)

func web_finish(src: StandardMaterial3D, lacquer: bool) -> ShaderMaterial:
	var paint := ShaderMaterial.new()
	paint.shader = preload("res://karts/finish.gdshader")
	paint.set_shader_parameter("tint", src.albedo_color)
	paint.set_shader_parameter("base_map", src.albedo_texture)
	paint.set_shader_parameter("metal", src.metallic)
	paint.set_shader_parameter("roughness_level", src.roughness)
	paint.set_shader_parameter("packed_surface", src.metallic_texture != null)
	paint.set_shader_parameter("surface_map", src.metallic_texture)
	paint.set_shader_parameter("specular_level", 0.52 if lacquer else src.metallic_specular)
	paint.set_shader_parameter("coat", 0.35 if lacquer else 0.0)
	paint.set_shader_parameter("relief", src.normal_texture)
	paint.set_shader_parameter("relief_strength", src.normal_scale if src.normal_enabled else 0.0)
	paint.set_shader_parameter("occlusion", src.ao_texture)
	paint.set_shader_parameter("secondary_uv", src.ao_on_uv2)
	paint.set_shader_parameter("baked", src.ao_enabled)
	paint.set_shader_parameter("glow", src.emission)
	paint.set_shader_parameter("intensity", src.emission_energy_multiplier if src.emission_enabled else 0.0)
	paint.set_shader_parameter("lights", src.emission_texture)
	return paint
