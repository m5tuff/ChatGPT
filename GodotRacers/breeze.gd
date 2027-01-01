extends CPUParticles3D
## Folded leaf blades tumble in world space as the kart passes.
# The bay borders +Z at the grid and pier, then wraps around +X at
# Beacon Island. Blend around both headlands independently of kart yaw.
class Wind:
	static func inland(point: Vector3) -> Vector3:
		var east := smoothstep(-90.0, 60.0, point.x - point.z - 1.0)
		east *= smoothstep(0.0, 100.0, point.x)
		var west := smoothstep(325.0, 435.0, -point.x)
		return Vector3.FORWARD.lerp(Vector3.LEFT, east).lerp(Vector3.RIGHT, west).normalized()

func follow_kart(car: Node3D):
	var focus := car.position - car.basis.z * 10.0
	direction = Wind.inland(focus)
	position = focus + Vector3.UP*3.1 - direction*3.0

func _ready():
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	var stem := Vector3(-0.15, -0.035, 0)
	var tip := Vector3(0.13, 0.035, 0)
	var vein := Vector3(0, 0.035, 0)
	for side in [-1, 1]:
		var edge := Vector3(-0.02, side * 0.055, side * 0.056)
		for point in [stem, vein, edge, edge, vein, tip]:
			surface.set_color(Color.WHITE if point == vein else Color("cdc29f"))
			surface.add_vertex(point)
	surface.generate_normals()
	mesh = surface.commit()
	var leaf := StandardMaterial3D.new()
	leaf.vertex_color_use_as_albedo = true
	leaf.cull_mode = BaseMaterial3D.CULL_DISABLED
	leaf.roughness = 0.82
	mesh.surface_set_material(0, leaf)
	color_initial_ramp = Gradient.new()
	color_initial_ramp.colors = PackedColorArray([Color("be4218"), Color("ffaf24"), Color("9bca39"), Color("429045")])
	amount = 80
	lifetime = 3.2
	preprocess = 2.8
	local_coords = false
	emission_shape = EMISSION_SHAPE_BOX
	emission_box_extents = Vector3(8, 2.2, 9)
	direction = Wind.inland(Vector3.ZERO)
	spread = 27
	gravity = Vector3(0, -0.75, 0)
	initial_velocity_min = 1.4
	initial_velocity_max = 3.5
	angle_max = 360
	angular_velocity_min = -235
	angular_velocity_max = 235
	scale_amount_min = 0.44
	scale_amount_max = 1.15
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

# One instanced draw of the same folded leaves for the tour. Sampling by shot
# time lets a cut start mid-gust without moving old particles across the map.
class Flyover extends MultiMeshInstance3D:
	# Visible stretches of road in path samples, in camera order.
	const STRETCHES := [Vector2(88,126), Vector2(358,398), Vector2(748,788),
		Vector2(1546,1590), Vector2(-22,5)]

	func _init(source: CPUParticles3D):
		physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
		cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		multimesh = MultiMesh.new()
		multimesh.transform_format = MultiMesh.TRANSFORM_3D
		multimesh.use_colors = true
		multimesh.mesh = source.mesh
		multimesh.instance_count = 64
		for i in multimesh.instance_count:
			multimesh.set_instance_color(i, source.color_initial_ramp.sample(fposmod(i*0.618, 1.0)))
		hide()

	func sweep(track, shot: int, seconds: float):
		if not visible: return
		var count := 26 if shot == 4 else 64
		multimesh.visible_instance_count = count
		for i in count:
			multimesh.set_instance_transform(i, leaf_transform(track, shot, seconds, i, count))

	func leaf_transform(track, shot: int, seconds: float, i: int, count: int) -> Transform3D:
		var span: Vector2 = STRETCHES[shot]
		var phase := i * 2.4
		var speed := 1.4 + 0.45*sin(i*7.1)
		var wind := seconds * speed
		var t: float = lerpf(span.x, span.y, (i+0.5)/count)/track.sample_count
		var center: Vector3 = track.sample(t)
		var ahead: Vector3 = track.sample(t+0.0005)
		var side := (ahead - center).cross(Vector3.UP).normalized()
		var drift := Wind.inland(center)
		var point: Vector3 = center + side * (0.53*sin(i*8.34) * track.half_width(t))
		# Center the wind path over the road halfway through each three-second shot.
		point += drift * ((seconds - 1.5) * speed)
		point += drift.cross(Vector3.UP) * (0.36*sin(wind*1.6 + phase))
		var along := (point - center).dot(Vector3.UP.cross(side))
		point.y = track.sample(t + along/track.length).y
		# Stay just above the local pavement, including on the uphill bend.
		point.y += 0.24 + (0.58 + 0.28*cos(phase)) * (1.0 + sin(phase + wind*1.6))
		var size := (1.15 + 0.45*sin(phase)) * (0.72 if shot == 4 else 1.0)
		var spin := Basis.from_euler(Vector3(phase+wind*2.7, wind+phase, 0.55*sin(wind*3.1+i)))
		return Transform3D(spin.scaled(Vector3.ONE*size), point)
