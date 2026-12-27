extends Node3D
## A closed, arc-length parameterized course. Keep all racing coordinates in
## track-local space. The same baked spline drives the asphalt and the karts.

var pads = [0.13, 0.43, 0.76]
var length: float
var _path := Curve3D.new()
var _random := RandomNumberGenerator.new()
var _ribbon := SurfaceTool.new()
var _batches := {}
var _centerline := PackedVector3Array()

const WHITE := Color("#fff9e6")
const NAVY := Color("#213560")
const RED := Color("#ff465d")
const GOLD := Color("#ffbe18")
const CYAN := Color("#26e6ff")


func closest_meters(point: Vector3) -> float:
	return _path.get_closest_offset(point)


func sample(t: float) -> Vector3:
	return _path.sample_baked(fposmod(t, 1.0) * length, true)


func _ready() -> void:
	_random.seed = 7134
	_make_path()
	_make_road()
	_make_scenery()
	_commit_batches()


func _make_path() -> void:
	var knots := PackedVector3Array([
		Vector3(0, 0, 85), Vector3(50, 0, 85), Vector3(85, 0, 58),
		Vector3(81, 0, 21), Vector3(49, 0, -21), Vector3(58, 0, -63),
		Vector3(34, 0, -88), Vector3(-6, 0, -76), Vector3(-47, 0, -84),
		Vector3(-83, 0, -58), Vector3(-77, 0, -18), Vector3(-36, 0, 13),
		Vector3(-63, 0, 62), Vector3(-46, 0, 83)
	])
	_path.bake_interval = 0.5
	for i in range(knots.size() + 1):
		var handle := (knots[(i + 1) % knots.size()] - knots[i - 1]) / 6.0
		_path.add_point(knots[i % knots.size()], -handle, handle)
	length = _path.get_baked_length()
	for i in range(256):
		_centerline.append(sample(i / 256.0))


func _frame(t: float) -> Transform3D:
	var forward := (sample(t + 0.0005) - sample(t - 0.0005)).normalized()
	return Transform3D(Basis(forward, Vector3.UP, forward.cross(Vector3.UP)), sample(t))


func _quad(a: Vector3, b: Vector3, c: Vector3, d: Vector3, color: Color) -> void:
	_ribbon.set_color(color)
	_ribbon.set_normal(Vector3.UP)
	for v in [a, b, c, a, c, d]:
		_ribbon.add_vertex(v)


func _strip(a: Transform3D, b: Transform3D, left: float, right: float, y: float, color: Color) -> void:
	_quad(a * Vector3(0, y, left), b * Vector3(0, y, left),
			b * Vector3(0, y, right), a * Vector3(0, y, right), color)


func _make_road() -> void:
	_ribbon.begin(Mesh.PRIMITIVE_TRIANGLES)
	const COUNT := 320
	for i in range(COUNT):
		var t := float(i) / COUNT
		var a := _frame(t)
		var b := _frame(float(i + 1) / COUNT)
		_strip(a, b, -7, 7, 0, Color("#495570"))
		if i % 4 == 2:
			_strip(a, b, -0.085, 0.085, 0.015, WHITE)
		for side in [-1, 1]:
			_strip(a, b, side * 6.32, side * 6.46, 0.012, WHITE)
			_strip(a, b, side * 6.68, side * 7.72, 0.014, RED if i % 4 < 2 else WHITE)
			_strip(a, b, side * 7.72, side * 9.2, 0.008, Color("#43b4ba"))
			var p := a * Vector3(0, 0.36, side * 9.1)
			var q := b * Vector3(0, 0.36, side * 9.1)
			var color := NAVY if i % 8 < 4 else Color("#289ee2")
			_part("box", (p + q) / 2, Vector3(p.distance_to(q) + 0.06, 0.78, 0.42), color, _frame(t + 0.5 / COUNT).basis)
			if i % 8 == 0:
				_part("box", p + Vector3.UP * 0.42, Vector3(0.35, 0.14, 0.5), GOLD, a.basis)
	for t in pads:
		_boost_pad(t)
	_start_gate()
	var road := MeshInstance3D.new()
	road.mesh = _ribbon.commit()
	road.material_override = _paint()
	road.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(road)


func _boost_pad(t: float) -> void:
	var a := _frame(t - 2.5 / length)
	var b := _frame(t + 2.5 / length)
	_strip(a, b, -7, 7, 0.035, CYAN)
	_strip(a, b, -6.8, 6.8, 0.045, Color("#0062e9"))
	var frame := _frame(t)
	for lane in [-4.4, 0, 4.4]:
		for x in [-2.2, -0.8, 0.6]:
			for side in [-1, 1]:
				var p := frame * Vector3(x, 0.066, lane + side * 1.85)
				var q := frame * Vector3(x + 0.85, 0.066, lane)
				var offset := frame.basis.x * 0.62
				_quad(p, q, q + offset, p + offset, WHITE if x < 0 else GOLD)


func _start_gate() -> void:
	var frame := _frame(0)
	for i in range(20):
		for j in range(2):
			_strip(_frame(j * 0.7 / length), _frame((j + 1) * 0.7 / length),
					-7 + i * 0.7, -6.3 + i * 0.7, 0.022, WHITE if (i + j) % 2 else NAVY)
	for side in [-1, 1]:
		_part("box", frame * Vector3(0, 3.4, side * 8.3), Vector3(0.84, 6.9, 0.9), NAVY, frame.basis)
		_part("box", frame * Vector3(0, 1, side * 8.3), Vector3(1.2, 2, 1.24), GOLD, frame.basis)
		_part("box", frame * Vector3(0, 4.2, side * 8.3), Vector3(0.95, 3, 0.95), RED, frame.basis)
	_part("box", frame * Vector3(0, 7, 0), Vector3(1.05, 1.85, 18.4), NAVY, frame.basis)
	_part("box", frame * Vector3(0, 8, 0), Vector3(1.18, 0.21, 18.75), GOLD, frame.basis)
	for i in range(30):
		for j in range(3):
			if (i + j) % 2:
				_part("box", frame * Vector3(0, 6.4 + j * 0.6, -8.7 + i * 0.6),
						Vector3(1.1, 0.6, 0.6), WHITE, frame.basis)


func _clearance(point: Vector3) -> float:
	var result := INF
	for p in _centerline:
		result = minf(result, p.distance_squared_to(point))
	return sqrt(result)


func _make_scenery() -> void:
	_part("box", Vector3(0, -1.05, 0), Vector3(640, 2, 640), Color("#8bd654"))
	for i in range(36):
		var angle := TAU * i / 36
		var p := Vector3(cos(angle), 0, sin(angle)) * _random.randf_range(164, 220)
		var height := _random.randf_range(25, 68)
		_part("cone", p, Vector3(80, height * 2, 80), Color("#70b7be") if i % 2 else Color("#72d1b3"))
		_part("cone", p + Vector3.UP * height * 0.72, Vector3(23, height * 0.58, 23), WHITE)
	for x in range(-126, 128, 18):
		for z in range(-126, 128, 18):
			var p := Vector3(x + _random.randf_range(-2, 2), 0, z + _random.randf_range(-2, 2))
			var distance := _clearance(p)
			if distance > 20 and (p.x > 40 or p.z < -55 or p.z > 97):
				_house(p, _random.randf_range(6, 23))
			elif distance > 14:
				_tree(p, _random.randf_range(0.9, 1.55))
	for i in range(90):
		var frame := _frame(i / 90.0)
		var p := frame * Vector3(0, 0, 12.5 if i % 2 else -12.5)
		if _clearance(p) < 11.5:
			continue
		if i % 3:
			_tree(p, _random.randf_range(0.72, 1.15))
		else:
			_part("box", p + Vector3.UP * 2.6, Vector3(0.13, 5.2, 0.13), WHITE)
			_part("box", p + Vector3.UP * 3.8, Vector3(0.1, 2.8, 1.25), RED if i % 2 else GOLD, frame.basis)
			_part("box", p + Vector3.UP * 3.1, Vector3(0.13, 0.3, 1.26), WHITE, frame.basis)


func _tree(p: Vector3, size: float) -> void:
	_part("cylinder", p + Vector3.UP * 1.5 * size, Vector3(0.72, 3.2, 0.72) * size, Color("#905345"))
	var greens := [Color("#0c9874"), Color("#23b962"), Color("#6acf37")]
	for i in range(3):
		var width := 5.5 - i
		_part("cone", p + Vector3.UP * (3 + 1.5 * i) * size, Vector3(width, 3.8, width) * size, greens[i])


func _house(p: Vector3, h: float) -> void:
	var walls := [Color("#ffa873"), Color("#fff3c8"), Color("#59d6df"), Color("#ff7885"), Color("#ad98ee")]
	_part("box", p + Vector3.UP * (h / 2), Vector3(11, h, 11), walls[_random.randi_range(0, 4)])
	_part("box", p + Vector3.UP * h, Vector3(11.9, 0.75, 11.9), WHITE)
	_part("box", p + Vector3.UP * (h + 0.8), Vector3(6, 1.5, 6), NAVY)
	for floor_index in range(1, int(h / 3.0)):
		var center := p + Vector3.UP * (floor_index * 3.0)
		for j in [-3.3, 0, 3.3]:
			_part("box", center + Vector3.RIGHT * j, Vector3(2, 1.65, 11.12), Color("#356397"))
			_part("box", center + Vector3.BACK * j, Vector3(11.12, 1.65, 2), Color("#356397"))


# One draw call per primitive type, even in the downtown section.
func _part(kind: String, p: Vector3, size: Vector3, color: Color, axes := Basis.IDENTITY) -> void:
	if not _batches.has(kind):
		_batches[kind] = []
	_batches[kind].append([Transform3D(axes * Basis.from_scale(size), p), color])


func _paint() -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.vertex_color_use_as_albedo = true
	material.vertex_color_is_srgb = true
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	material.roughness = 1.0
	return material


func _commit_batches() -> void:
	for kind in _batches:
		var batch := MultiMesh.new()
		batch.transform_format = MultiMesh.TRANSFORM_3D
		batch.use_colors = true
		if kind == "box":
			batch.mesh = BoxMesh.new()
		else:
			var cylinder := CylinderMesh.new()
			cylinder.radial_segments = 8
			cylinder.rings = 0
			cylinder.height = 1
			if kind == "cone":
				cylinder.top_radius = 0
			batch.mesh = cylinder
		batch.instance_count = _batches[kind].size()
		for i in range(batch.instance_count):
			var item: Array = _batches[kind][i]
			batch.set_instance_transform(i, item[0])
			batch.set_instance_color(i, item[1])
		var node := MultiMeshInstance3D.new()
		node.multimesh = batch
		node.material_override = _paint()
		add_child(node)
	_batches.clear()
