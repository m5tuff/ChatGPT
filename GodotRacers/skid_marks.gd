extends MultiMeshInstance3D
## Recycle short strips so long races stay at one draw call.
const LIMIT := 1600
var cursor := 0
var previous := PackedVector3Array()

func _ready():
	var rubber := StandardMaterial3D.new()
	rubber.albedo_color = Color("252234")
	rubber.roughness = 1.0
	var strip := BoxMesh.new()
	strip.material = rubber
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

func trace(wheels: Array[MeshInstance3D], track, active: bool):
	if not active:
		previous.clear()
		return
	for i in wheels.size():
		var point := to_local(wheels[i].global_position)
		point.y = track.surface_y(point,track.closest_meters(point) / track.length) + 0.021
		if i == previous.size():
			previous.append(point)
			continue
		var segment := point - previous[i]
		var distance := segment.length()
		if distance < 0.08: continue
		if distance < 2.0:
			var axes := Basis.looking_at(segment).scaled_local(Vector3(0.19, 0.006, distance + 0.035))
			_stamp(axes, point - segment * 0.5)
		previous[i] = point
