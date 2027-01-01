extends "res://track.gd"
## Beach Track has no out-of-bounds water trigger. The course file provides
## evenly spaced road samples and the actual playable margins at each one.
var pickups := PackedVector3Array()
var right_edges := PackedFloat32Array()

func build(report := Callable()) -> void:
	var route = JSON.parse_string(FileAccess.get_file_as_string("res://road/beach.json"))
	for p in route.path:
		_points.append(Vector3(p[0],p[1],p[2]))
		widths.append(p[3])
		right_edges.append(p[4])
	sample_count = _points.size()
	await index_route(report)
	if report.is_valid(): await report.call("Placing beach scenery",40)
	add_child(load("res://tracks/beach.glb").instantiate())
	for p in route.pickups:
		pickups.append(Vector3(p[0],p[1],p[2]))
	for p in route.get("anchors",[]):
		anchors.append(Vector3(p[0],p[1],p[2]))
	if report.is_valid(): await report.call("Preparing shoreline",50)

func is_water(_point: Vector3,_t: float) -> bool:
	return false

func surface_y(_point: Vector3,t: float) -> float:
	return sample(t).y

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
