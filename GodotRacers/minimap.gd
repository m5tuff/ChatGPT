extends Control
## The loop is sampled directly from the track's arc-length data.
const HEADS := preload("res://mini_heads.svg")
const INK := Color("#121942db")
const RADIUS := 113.0
const SAMPLES := 256
var ribbon := ArrayMesh.new()
var branch := PackedVector2Array()
var map_center := Vector2.ZERO
var map_scale := 1.0
var route := PackedVector2Array()
var draw_order: Array[int] = []
var icons := PackedVector2Array()

func setup(track) -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	position = Vector2(1115,320)
	var bounds := Rect2()
	for i in SAMPLES:
		var p: Vector3 = track.sample(float(i)/SAMPLES)
		var point := Vector2(p.x,p.z)
		route.append(point)
		bounds = bounds.expand(point)
	for p in track.bridge:
		bounds = bounds.expand(Vector2(p.x,p.z))
	map_center = bounds.get_center()
	map_scale = 2*RADIUS/bounds.size[bounds.size.max_axis_index()]
	for p in track.bridge:
		branch.append((Vector2(p.x,p.z)-map_center)*map_scale)
	for i in SAMPLES:
		route[i] = (route[i]-map_center)*map_scale
	route.append(route[0])
	_build_ribbon(track)

func _build_ribbon(track) -> void:
	# Cache the loop once. Preserve the 14:20 road ratio at HUD scale and
	# feather both edges by one pixel, including across the lap seam.
	var points := PackedVector2Array()
	var colors := PackedColorArray()
	var indices := PackedInt32Array()
	var clear := Color(INK,0)
	var palette := PackedColorArray([clear,INK,INK,Color.WHITE,Color.WHITE,INK,INK,clear])
	for i in SAMPLES:
		var normal := (route[i+1]-route[posmod(i-1,SAMPLES)]).normalized().orthogonal()
		var w: float = track.half_width(float(i)/SAMPLES)*3.0/7.0
		var outer: float = track.right_width(float(i)/SAMPLES)*3.0/7.0
		for offset in [-outer-3,-outer-2,-outer-0.5,-outer+0.5,w-0.5,w+0.5,w+2,w+3]:
			points.append(route[i]+normal*offset)
		colors.append_array(palette)
		for j in 7:
			var a := i*8+j
			var b := ((i+1)%SAMPLES)*8+j
			indices.append_array(PackedInt32Array([a,b,a+1,b,b+1,a+1]))
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = points
	arrays[Mesh.ARRAY_COLOR] = colors
	arrays[Mesh.ARRAY_INDEX] = indices
	ribbon.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)

func point_at(t: float) -> Vector2:
	var sample := fposmod(t,1.0)*SAMPLES
	var i := floori(sample)
	return route[i].lerp(route[i+1], sample-i)

func update_positions(game) -> void:
	icons.clear()
	draw_order.clear()
	for i in range(1 if game.trial else 4):
		var t: float = game.racers[i].progress_m/game.track.length
		var point := point_at(t)
		var pos: Vector3 = game.cars[i].position
		if game.racers[i].lateral > game.track.half_width(t) or game.track.on_bridge(pos):
			point = (Vector2(pos.x,pos.z)-map_center)*map_scale
		icons.append(point)
		if i != 0: draw_order.append(i)
	draw_order.sort_custom(func(a,b): return game.racers[a].progress_m < game.racers[b].progress_m)
	draw_order.append(0)
	queue_redraw()

func _draw() -> void:
	if route.is_empty(): return
	if branch.size() > 1: draw_polyline(branch,INK,9,true)
	draw_mesh(ribbon,null)
	if branch.size() > 1: draw_polyline(branch,Color.WHITE,5,true)
	for i in draw_order:
		var at := icons[i]
		var r := 19.0 if i==0 else 15.0
		draw_circle(at+Vector2.DOWN*2,r+2,INK,true,-1,true)
		draw_circle(at,r,Color("#ffdc37") if i==0 else Color.WHITE,true,-1,true)
		draw_texture_rect_region(HEADS,Rect2(at-Vector2.ONE*r,Vector2.ONE*2*r),Rect2(i*96,0,96,96))
