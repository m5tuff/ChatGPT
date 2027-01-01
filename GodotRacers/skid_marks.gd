extends MultiMeshInstance3D
## Recycle short strips so long races stay at one draw call.
const LIMIT := 1600
var cursor := 0
var previous := PackedVector3Array()

func _ready():
	# Fresh slots are stationary road decals. Never interpolate from the
	# previous contents of a recycled slot or from an empty transform.
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	var rubber := StandardMaterial3D.new()
	rubber.albedo_color = Color("252234")
	rubber.roughness = 1.0
	# Share the double-sided opaque scenery program for these tiny strips.
	if OS.has_feature("web"): rubber.cull_mode = BaseMaterial3D.CULL_DISABLED
	var strip := BoxMesh.new()
	strip.material = preload("res://scenery_finish.gd").web_paint(rubber) if OS.has_feature("web") else rubber
	multimesh = MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.mesh = strip
	multimesh.instance_count = LIMIT
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	reset()

func reset():
	multimesh.visible_instance_count = 0
	cursor = 0
	previous.clear()

func burnout(wheels: Array[MeshInstance3D], track, heading: Vector3):
	# Stamp once per wheel at the grid. The kart stays fixed while revving.
	var axes := Basis.looking_at(heading).scaled_local(Vector3(0.24,0.006,0.46))
	for wheel in wheels:
		var point := to_local(wheel.global_position)
		point.y = track.surface_y(point,track.closest_meters(point)/track.length) + 0.021
		_stamp(axes,point)

func _stamp(axes: Basis, point: Vector3):
	multimesh.set_instance_transform(cursor,Transform3D(axes,point))
	cursor = (cursor+1)%LIMIT
	multimesh.visible_instance_count = mini(LIMIT,multimesh.visible_instance_count+1)

func trace(wheels: Array[MeshInstance3D], track, active: bool, heading: Vector3):
	if not active:
		previous.clear()
		return
	for i in wheels.size():
		var point := to_local(wheels[i].global_position)
		var up := Vector3.UP
		if track.has_method("road_up"):
			up = track.road_up(point)
			point = track.road_floor(point)+up*.021
		else:
			point.y = track.surface_y(point,track.closest_meters(point) / track.length) + 0.021
		if i == previous.size():
			_stamp(Basis.looking_at(heading,up).scaled_local(Vector3(0.19, 0.006, 0.26)),point)
			previous.append(point)
			continue
		var segment := point - previous[i]
		var distance := segment.length()
		if distance < 0.08: continue
		if distance < 2.0:
			# Continue through the contact patch, including on banked approaches.
			var travel := segment / distance
			var axes := Basis.looking_at(travel,up).scaled_local(Vector3(0.19, 0.006, distance + 0.16))
			_stamp(axes, point - segment * 0.5 + travel * 0.06)
		previous[i] = point
