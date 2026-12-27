extends Node3D
## A small electric racer. Models face -Z and the origin is the tire contact plane.
@export var paint: Color = Color("ff4060")

const RUBBER := Color("172038")
const INK := Color("0d1832")
const METAL := Color("506187")
const WHITE := Color("f5fcff")
const BLUE := Color("1075dc")
const SKY := Color("44c2ff")
const AQUA := Color("51fff5")
const GOLD := Color("ffbc24")

var _head: MeshInstance3D
var _wheels: Array[MeshInstance3D] = []
var _jets: MeshInstance3D
var _sparks: MeshInstance3D
var _clock := 0.0
var _roll := 0.0
var _lean := 0.0

# Batch the rigid parts into one indexed mesh per moving assembly.
var _points := PackedVector3Array()
var _normals := PackedVector3Array()
var _colors := PackedColorArray()
var _indices := PackedInt32Array()


func _ready() -> void:
	_chassis()
	_pilot()
	_finish()
	_helmet()
	_head = _finish()
	_head.position = Vector3(0, 1.43, 0.10)
	_tire()
	var tire := _finish()
	for i in 4:
		var wheel := tire if i == 0 else MeshInstance3D.new()
		if i != 0:
			wheel.mesh = tire.mesh
			add_child(wheel)
		var side := -1.0 if i % 2 == 0 else 1.0
		wheel.position = Vector3(side * 0.68, 0.285, -0.75 if i < 2 else 0.75)
		_wheels.append(wheel)
	for s in [-1.0, 1.0]:
		_rod(Vector3(s * 0.26, 0, 0), Vector3(s * 0.26, 0, 0.80), 0.105, AQUA, 0.002)
		_rod(Vector3(s * 0.26, 0, 0.15), Vector3(s * 0.26, 0, 1.10), 0.061, WHITE, 0.002)
	_jets = _finish(true)
	_jets.position = Vector3(0, 0.37, 1.16)
	_jets.hide()
	for s in [-1.0, 1.0]:
		for i in 6:
			var start := Vector3(s * (0.63 + i * 0.035), 0.03, i * 0.107)
			var travel := Vector3(s * 0.09, 0.10 + 0.08 * (i % 3), 0.25 + 0.14 * (i % 2))
			_rod(start, start + travel, 0.032, GOLD if i % 2 else WHITE, 0.001)
	_sparks = _finish(true)
	_sparks.position.z = 0.78
	_sparks.hide()


func animate(speed: float, steer: float, drifting: bool, boosting: bool, delta: float) -> void:
	_clock += delta
	_roll = fposmod(_roll - speed * delta / 0.285, TAU)
	_lean = lerpf(_lean, clampf(steer, -1.0, 1.0), 1.0 - exp(-10.0 * delta))
	for i in _wheels.size():
		var yaw := -0.40 * _lean if i < 2 else 0.0
		_wheels[i].basis = Basis(Vector3.UP, yaw) * Basis(Vector3.RIGHT, _roll)
	_head.rotation = Vector3(0.055 if boosting else 0.0, -0.24 * _lean, -0.13 * _lean)
	_head.position.y = 1.43 + sin(_clock * 4.0) * 0.012
	_jets.visible = boosting
	_jets.scale.z = 0.90 + sin(_clock * 40.0) * 0.20
	_sparks.visible = drifting and absf(speed) > 2.0
	_sparks.scale = Vector3(1, 0.85 + sin(_clock * 35.0) * 0.40, 0.9 + cos(_clock * 31.0) * 0.28)


func _chassis() -> void:
	_box(Vector3(0, 0.26, 0), Vector3(1.05, 0.27, 2.29), RUBBER, 0.08)
	_box(Vector3(0, 0.41, 0.12), Vector3(1.01, 0.28, 1.86), paint, 0.09)
	_box(Vector3(0, 0.48, -0.88), Vector3(0.86, 0.27, 0.72), paint, 0.10, Vector3(-0.15, 0, 0))
	_box(Vector3(0, 0.24, -1.14), Vector3(1.43, 0.17, 0.29), paint, 0.065)
	_box(Vector3(0, 0.60, -0.91), Vector3(0.16, 0.045, 0.48), WHITE, 0.018, Vector3(-0.15, 0, 0))
	_box(Vector3(0, 0.25, 1.08), Vector3(1.48, 0.19, 0.24), paint, 0.075)
	_box(Vector3(0, 0.48, 0.91), Vector3(1.0, 0.36, 0.31), INK, 0.06)
	_box(Vector3(0, 0.72, 0.45), Vector3(0.76, 0.64, 0.17), RUBBER, 0.08, Vector3(0.17, 0, 0))
	_box(Vector3(0, 0.96, 0.87), Vector3(1.49, 0.105, 0.31), paint, 0.04, Vector3(-0.10, 0, 0))
	_box(Vector3(0, 0.968, 0.87), Vector3(0.22, 0.105, 0.319), WHITE, 0.022, Vector3(-0.10, 0, 0))
	for s in [-1.0, 1.0]:
		_box(Vector3(0.53 * s, 0.38, 0), Vector3(0.40, 0.35, 0.78), paint, 0.095)
		_box(Vector3(0.735 * s, 0.37, 0), Vector3(0.02, 0.09, 0.57), WHITE, 0.009)
		_box(Vector3(0.43 * s, 0.34, -1.21), Vector3(0.27, 0.10, 0.11), WHITE, 0.04)
		_box(Vector3(0.32 * s, 0.74, 0.81), Vector3(0.08, 0.42, 0.10), METAL, 0.02, Vector3(0.35, 0, 0))
		_box(Vector3(0.72 * s, 0.98, 0.86), Vector3(0.06, 0.20, 0.38), paint, 0.025)
		_box(Vector3(0.31 * s, 0.59, 1.065), Vector3(0.31, 0.09, 0.048), Color("ff3851"), 0.023)
		_rod(Vector3(s * 0.26, 0.37, 1.01), Vector3(s * 0.26, 0.37, 1.16), 0.147, METAL)
		_rod(Vector3(s * 0.26, 0.37, 1.15), Vector3(s * 0.26, 0.37, 1.17), 0.115, INK)
		_rod(Vector3(s * 0.26, 0.37, 1.16), Vector3(s * 0.26, 0.37, 1.18), 0.075, AQUA)


func _pilot() -> void:
	_box(Vector3(0, 0.83, 0.09), Vector3(0.54, 0.63, 0.49), BLUE, 0.15)
	_box(Vector3(0, 1.05, 0.09), Vector3(0.59, 0.13, 0.54), GOLD, 0.06)
	_rod(Vector3(0, 0.54, -0.49), Vector3(0, 0.84, -0.36), 0.045, METAL)
	_rod(Vector3(0, 0.80, -0.40), Vector3(0, 0.86, -0.34), 0.22, INK)
	for s in [-1.0, 1.0]:
		var hand := Vector3(0.235 * s, 0.87, -0.37)
		_rod(Vector3(0.235 * s, 0.92, 0.08), hand, 0.088, SKY)
		_box(hand, Vector3(0.19, 0.18, 0.20), WHITE, 0.082)


func _helmet() -> void:
	_box(Vector3.ZERO, Vector3(0.91, 0.71, 0.77), BLUE, 0.22)
	_box(Vector3(0, 0, -0.286), Vector3(0.84, 0.57, 0.33), SKY, 0.16)
	_box(Vector3(0, 0, -0.32), Vector3(0.79, 0.51, 0.31), INK, 0.15)
	for s in [-1.0, 1.0]:
		_box(Vector3(0.31 * s, 0.35, 0), Vector3(0.22, 0.24, 0.23), BLUE, 0.052, Vector3(0, 0, -0.38 * s))
		_box(Vector3(0.33 * s, 0.38, -0.118), Vector3(0.115, 0.11, 0.03), SKY, 0.014, Vector3(0, 0, -0.38 * s))
		_box(Vector3(0.16 * s, 0.045, -0.476), Vector3(0.077, 0.156, 0.028), AQUA, 0.014)
		_box(Vector3(0.238 * s, -0.06, -0.475), Vector3(0.083, 0.028, 0.019), Color("ff7e91"), 0.009)
		_rod(Vector3.ZERO + Vector3(0, -0.09, -0.48), Vector3(0.073 * s, -0.059, -0.48), 0.012, WHITE)
		_rod(Vector3(s * 0.41, 0, 0), Vector3(s * 0.50, 0, 0), 0.177, INK)
		_rod(Vector3(s * 0.49, 0, 0), Vector3(s * 0.54, 0, 0), 0.14, GOLD)
		_rod(Vector3(s * 0.53, 0, 0), Vector3(s * 0.55, 0, 0), 0.074, WHITE)
	_box(Vector3(0, 0, 0.38), Vector3(0.42, 0.16, 0.04), INK, 0.019)
	for i in 4:
		_box(Vector3(0.092 * (i - 1.5), 0, 0.405), Vector3(0.061, 0.076, 0.024), AQUA, 0.01)
	_rod(Vector3(0, 0.31, 0.10), Vector3(0, 0.54, 0.15), 0.024, INK)
	_box(Vector3(0, 0.56, 0.15), Vector3.ONE * 0.14, GOLD, 0.067)


func _tire() -> void:
	_rod(Vector3(-0.14, 0, 0), Vector3(0.14, 0, 0), 0.285, RUBBER)
	for s in [-1.0, 1.0]:
		_rod(Vector3(s * 0.13, 0, 0), Vector3(s * 0.15, 0, 0), 0.209, WHITE)
		_rod(Vector3(s * 0.14, 0, 0), Vector3(s * 0.155, 0, 0), 0.177, INK)
		for i in 3:
			_box(Vector3(s * 0.159, 0, 0), Vector3(0.024, 0.32, 0.044), METAL, 0.01, Vector3(PI * i / 3, 0, 0))
		_rod(Vector3(s * 0.15, 0, 0), Vector3(s * 0.18, 0, 0), 0.084, GOLD)
	for i in 12:
		var angle := TAU * i / 12
		_box(Vector3(0, cos(angle), sin(angle)) * 0.282, Vector3(0.237, 0.01, 0.037), INK, 0.004, Vector3(angle, 0, 0))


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


# Project face grids onto a rounded cuboid, sharing normals along the seams.
func _box(center: Vector3, size: Vector3, color: Color, bevel: float, angles := Vector3.ZERO) -> void:
	var frame := Basis.from_euler(angles)
	var half := size * 0.5
	var inner := half - Vector3.ONE * bevel
	for axis in 3:
		var u := (axis + 1) % 3
		var v := (axis + 2) % 3
		var xs := [-half[u], -inner[u], inner[u], half[u]]
		var ys := [-half[v], -inner[v], inner[v], half[v]]
		for side in [-1.0, 1.0]:
			for y in 4:
				for x in 4:
					var point := Vector3.ZERO
					point[axis] = half[axis] * side
					point[u] = xs[x] * side
					point[v] = ys[y]
					var closest := point.clamp(-inner, inner)
					var normal := (point - closest).normalized()
					var i := _points.size()
					_points.append(center + frame * (closest + normal * bevel))
					_normals.append(frame * normal)
					_colors.append(color)
					if x < 3 and y < 3:
						_indices.append_array(PackedInt32Array([i, i+4, i+1, i+1, i+4, i+5]))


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
