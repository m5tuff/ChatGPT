extends Control
## The loop is sampled directly from the track's arc-length data.
const HEADS := preload("res://mini_heads.svg")
const INK := Color("#121942db")
const RADIUS := 113.0
const SAMPLES := 256
var route := PackedVector2Array()
var anchors := PackedVector2Array()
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
	for i in SAMPLES:
		route[i] = (route[i]-bounds.get_center())*2*RADIUS/bounds.size[bounds.size.max_axis_index()]
	route.append(route[0])

func point_at(t: float) -> Vector2:
	var sample := fposmod(t,1.0)*SAMPLES
	var i := floori(sample)
	return route[i].lerp(route[i+1], sample-i)

func update_positions(game) -> void:
	anchors.clear()
	icons.clear()
	for i in range(1 if game.trial else 4):
		var t: float = game.racers[i].progress_m/game.track.length
		var point := point_at(t)
		anchors.append(point)
		# Keep the player anchored. Spread nearby opponents to either side
		# of the road, using a stable direction per driver at the start.
		var tangent := (point_at(t+.01)-point_at(t-.01)).normalized()
		var normal := tangent.orthogonal()
		var direction: Vector2 = [Vector2.ZERO,normal,-normal,-tangent][i]
		icons.append(_separate(point,direction))
	queue_redraw()

func _separate(point: Vector2, preferred: Vector2) -> Vector2:
	# Solve for the first free position along the preferred ray. Allow a
	# second direction if a rival would have to move too far off course.
	var best := Vector2(INF,INF)
	for angle in [0.0, PI/2, -PI/2, PI]:
		var ray := preferred.rotated(angle)
		var distance := 0.0
		for attempt in icons.size():
			var previous := distance
			for j in icons.size():
				var delta := icons[j]-point
				var clearance := 36.0 if j == 0 else 32.0
				if (ray*distance-delta).length_squared() < clearance*clearance:
					var along := delta.dot(ray)
					distance = along + sqrt(maxf(0,clearance*clearance-delta.length_squared()+along*along)) + 0.1
			if distance == previous: break
		if distance <= 41.0: return point+ray*distance
		if distance < best.length(): best = ray*distance
	return point+best

func _draw() -> void:
	if route.is_empty(): return
	draw_polyline(route,INK,11,true)
	draw_polyline(route,Color.WHITE,6,true)
	for i in icons.size():
		if anchors[i].distance_to(icons[i])>12:
			draw_line(anchors[i],icons[i],INK,3,true)
			draw_circle(anchors[i],2.2,INK)
	for i in range(icons.size()-1,-1,-1):
		var at := icons[i]
		var r := 19.0 if i==0 else 15.0
		draw_circle(at+Vector2.DOWN*2,r+2,INK,true,-1,true)
		draw_circle(at,r,Color("#ffdc37") if i==0 else Color.WHITE,true,-1,true)
		draw_texture_rect_region(HEADS,Rect2(at-Vector2.ONE*r,Vector2.ONE*2*r),Rect2(i*96,0,96,96))
