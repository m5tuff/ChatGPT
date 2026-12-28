extends Node3D
## Arc-length samples shared with the Blender road and scenery generators.
const PAD_INDICES := [156,516,912,1176,1488]
var pads := PackedFloat32Array()
var widths := PackedFloat32Array()
var sample_count := 0
var length := 0.0
var _path := Curve3D.new()
var _points := PackedVector3Array()
var _horizontal := PackedFloat32Array()

func _ready() -> void:
	var data: Array = JSON.parse_string(FileAccess.get_file_as_string("res://road/path.json"))
	sample_count = data.size()
	widths = PackedFloat32Array(JSON.parse_string(FileAccess.get_file_as_string("res://road/widths.json")))
	assert(widths.size() == sample_count)
	for index in PAD_INDICES:
		pads.append(float(index)/sample_count)
	_path.bake_interval = 0.5
	for v in data:
		_points.append(Vector3(v[0], v[1], v[2]))
	_points.append(_points[0])
	var flat_length := 0.0
	for i in _points.size():
		var p := _points[i]
		var flat := Vector3(p.x, 0, p.z)
		if i > 0:
			length += p.distance_to(_points[i-1])
			flat_length += flat.distance_to(_path.get_point_position(i-1))
		_horizontal.append(flat_length)
		_path.add_point(flat)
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
	var offset := _path.get_closest_offset(Vector3(point.x, 0, point.z))
	var i := clampi(_horizontal.bsearch(offset), 1, _horizontal.size()-1)
	var blend := inverse_lerp(_horizontal[i-1], _horizontal[i], offset)
	return (i - 1 + blend) * length / (_points.size() - 1)
