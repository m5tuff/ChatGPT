extends Node3D
## Arc-length samples shared with the Blender road and scenery generators.
const PAD_INDICES := [156,516,912,1176,1488]
var pads := PackedFloat32Array()
var widths := PackedFloat32Array()
var sample_count := 0
var length := 0.0
const CELL := 8.0
const REACH := 12.0
var _cells: Dictionary[Vector2i, Array] = {}
var _points := PackedVector3Array()
var _flat := PackedVector2Array()

func _ready() -> void:
	var data: Array = JSON.parse_string(FileAccess.get_file_as_string("res://road/path.json"))
	sample_count = data.size()
	widths = PackedFloat32Array(JSON.parse_string(FileAccess.get_file_as_string("res://road/widths.json")))
	assert(widths.size() == sample_count)
	for index in PAD_INDICES:
		pads.append(float(index)/sample_count)
	for v in data:
		_points.append(Vector3(v[0], v[1], v[2]))
	_points.append(_points[0])
	# Index each segment in every cell within kart, projectile and wheel
	# reach. Queries far beyond the pavement can still use the full loop.
	for p in _points: _flat.append(Vector2(p.x,p.z))
	for i in sample_count:
		length += _points[i].distance_to(_points[i+1])
		var low := ((_flat[i].min(_flat[i+1])-Vector2.ONE*REACH)/CELL).floor()
		var high := ((_flat[i].max(_flat[i+1])+Vector2.ONE*REACH)/CELL).floor()
		for x in range(int(low.x),int(high.x)+1):
			for y in range(int(low.y),int(high.y)+1):
				var key := Vector2i(x,y)
				if not _cells.has(key): _cells[key] = []
				_cells[key].append(i)
	add_child(preload("res://road/circuit.glb").instantiate())

func sample(t: float) -> Vector3:
	var u := fposmod(t, 1.0) * (_points.size() - 1)
	var i := floori(u)
	return _points[i].lerp(_points[i+1], u-i)

func half_width(t: float) -> float:
	var u := fposmod(t,1.0)*sample_count
	var i := floori(u)
	return lerpf(widths[i], widths[(i+1)%sample_count], u-i)

func closest_meters(point: Vector3) -> float:
	var p := Vector2(point.x,point.z)
	var key := Vector2i((p/CELL).floor())
	if _cells.has(key):
		var meters := _project(p,_cells[key],REACH*REACH)
		if meters >= 0: return meters
	return _project(p,range(sample_count),INF)

func _project(p: Vector2, candidates: Array, limit: float) -> float:
	var best := limit
	var index := -1
	for i: int in candidates:
		var close := Geometry2D.get_closest_point_to_segment(p,_flat[i],_flat[i+1])
		var dist := p.distance_squared_to(close)
		if dist < best:
			index = i
			best = dist
	if index < 0: return -1.0
	var segment := _flat[index+1] - _flat[index]
	var blend := clampf((p-_flat[index]).dot(segment)/segment.length_squared(),0,1)
	return (index + blend) * length / sample_count
