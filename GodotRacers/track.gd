extends Node3D
## Arc-length samples shared with the Blender road and scenery generators.
var pads := PackedFloat32Array()
var widths := PackedFloat32Array()
var crossings: Array = []
var sample_count := 0
var length := 0.0
const CELL := 8.0
const REACH := 12.0
var _cells: Dictionary[Vector2i, Array] = {}
var bridge := PackedVector3Array()
var _deck := PackedVector2Array()
var _bridge_cells: Dictionary[Vector2i, Array] = {}
var _points := PackedVector3Array()
var _flat := PackedVector2Array()
var anchors := PackedVector3Array()

func _ready() -> void:
	if sample_count == 0: build()

func build(report := Callable()) -> void:
	for file in ["trunks","posts"]:
		for p in JSON.parse_string(FileAccess.get_file_as_string("res://road/"+file+".json")):
			anchors.append(Vector3(p[0],p[1],p[2]))
	var data: Array = JSON.parse_string(FileAccess.get_file_as_string("res://road/path.json"))
	sample_count = data.size()
	crossings = JSON.parse_string(FileAccess.get_file_as_string("res://road/crossings.json"))
	widths = PackedFloat32Array(JSON.parse_string(FileAccess.get_file_as_string("res://road/widths.json")))
	assert(widths.size() == sample_count)
	for index in JSON.parse_string(FileAccess.get_file_as_string("res://road/pads.json")):
		pads.append(float(index)/sample_count)
	for v in data:
		_points.append(Vector3(v[0], v[1], v[2]))
	await index_route(report, true)
	if report.is_valid(): await report.call("Mapping the boardwalk", 39)
	add_child(load("res://road/circuit.glb").instantiate())
	var route: Array = JSON.parse_string(FileAccess.get_file_as_string("res://road/bridge.json"))
	for v in route:
		bridge.append(Vector3(v[0],v[1],v[2]))
		var point := Vector2(v[0],v[2])
		_deck.append(point)
		var center := Vector2i((point/CELL).floor())
		for x in range(-2,3):
			for y in range(-2,3):
				var key := center + Vector2i(x,y)
				if not _bridge_cells.has(key): _bridge_cells[key] = []
				_bridge_cells[key].append(bridge.size()-1)
	for i in range(1541,1666):
		_edge.append(_park_point(i,right_width(float(i)/sample_count)))
	for i in range(1430,1492,14):
		var palm := _park_point(i,12.3)
		_islands.append(Vector3(palm.x,0.5,palm.z))
	for spec in ISLANDS:
		var loc := _park_point(spec[0],spec[1])
		_islands.append(Vector3(loc.x,spec[2],loc.z))

func index_route(report: Callable, pier := false):
	_points.append(_points[0])
	# Index each segment in every cell within kart, projectile and wheel
	# reach. Queries far beyond the pavement can still use the full loop.
	for p in _points: _flat.append(Vector2(p.x,p.z))
	for i in sample_count:
		# The open beach and pier span far more cells than ordinary road.
		if report.is_valid() and pier and i >= 1380 and i <= 1665 and (i-1380)%40 == 0:
			await report.call("Mapping the beach", 34.0+(i-1380)/60.0)
		length += _points[i].distance_to(_points[i+1])
		var reach := 120.0 if pier and i >= 1380 and i <= 1665 else REACH
		var low := ((_flat[i].min(_flat[i+1])-Vector2.ONE*reach)/CELL).floor()
		var high := ((_flat[i].max(_flat[i+1])+Vector2.ONE*reach)/CELL).floor()
		for x in range(int(low.x),int(high.x)+1):
			for y in range(int(low.y),int(high.y)+1):
				var key := Vector2i(x,y)
				if not _cells.has(key): _cells[key] = []
				_cells[key].append(i)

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
		var meters := _project(p,_cells[key],INF)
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

# The deck is a separate branch. Keep lap counting on the original course.
const DECK_HALF := 8.0
const SEA := -2.82

func _deck_index(p:Vector3) -> float:
	var point := Vector2(p.x,p.z)
	var key := Vector2i((point/CELL).floor())
	if not _bridge_cells.has(key): return -1
	var best := 100.0
	var index := -1
	for i: int in _bridge_cells[key]:
		var d := point.distance_squared_to(_deck[i])
		if d < best:
			index = i
			best = d
	if index < 0: return -1
	var tangent := _deck[mini(index+1,_deck.size()-1)]-_deck[maxi(0,index-1)]
	var advance := (point-_deck[index]).dot(tangent)
	if index == 0 and advance < 0: return -1
	if index == _deck.size()-1 and advance > 0: return -1
	var start := clampi(index if advance>0 else index-1,0,_deck.size()-2)
	var segment := _deck[start+1]-_deck[start]
	return start+clampf((point-_deck[start]).dot(segment)/segment.length_squared(),0,1)

func _bridge_sample(index:float) -> Vector3:
	var i := mini(floori(index),bridge.size()-2)
	return bridge[i].lerp(bridge[i+1],index-i)

func _over_deck(p:Vector3,index:float) -> bool:
	if index < 0: return false
	var delta := (p-_bridge_sample(index)).slide(Vector3.UP)
	if index<14 and delta.dot(_deck_right(index)) < -DECK_HALF*index/14: return false
	var d := delta.length_squared()
	return d <= DECK_HALF*DECK_HALF

func _deck_right(index:float) -> Vector3:
	var tangent := _bridge_sample(index+0.5)-_bridge_sample(maxf(0,index-0.5))
	return tangent.cross(Vector3.UP).normalized()

func on_bridge(p:Vector3) -> bool:
	return _over_deck(p,_deck_index(p))

func bridge_direction(p:Vector3) -> Vector3:
	var index := maxf(_deck_index(p),0)
	return (_bridge_sample(index+6)-p).slide(Vector3.UP).normalized()

func bridge_fraction(p:Vector3) -> float:
	var index := _deck_index(p)
	if not _over_deck(p,index): return -1
	return lerpf(1386,1564,index/(bridge.size()-1))/sample_count

func _lateral(p:Vector3,t:float) -> float:
	var right := (sample(t+0.001)-sample(t-0.001)).cross(Vector3.UP).normalized()
	return (p-sample(t)).dot(right)

func surface_y(p:Vector3,t:float) -> float:
	var i := fposmod(t,1.0)*sample_count
	var road := sample(t).y
	if i<1382 or i>1664: return road
	var index := _deck_index(p)
	if _over_deck(p,index): return _bridge_sample(index).y
	if i>=1542: return road
	var lip := maxf(12.3,right_width(t))
	return lerpf(road,SEA,clampf((_lateral(p,t)-lip)/(32-lip),0,1))

func is_water(p:Vector3,t:float) -> bool:
	var i := fposmod(t,1.0)*sample_count
	if i<1382 or i>=1542 or _lateral(p,t)<32: return false
	return not on_bridge(p)

# Pier dimensions in path sample, right offset, metres. Match coast.py.
const ISLANDS := [[1469,21,2.4],
	[1441,18,1.7],[1483,18,1.7],[1574,38,12],[1600,25,7],
	[1563,21,2.4],[1618,27,3.2],[1556,12.3,1.65],[1570,12.3,1.65],
	[1584,12.3,1.65],[1598,12.3,1.65],[1612,12.3,1.65],[1626,12.3,1.65]]
var _islands := PackedVector3Array()
var _edge := PackedVector3Array()

func _park_point(i:int, d:float) -> Vector3:
	return _points[i]+(_points[i+1]-_points[i-1]).cross(Vector3.UP).normalized()*d

func park_prizes() -> PackedVector3Array:
	return PackedVector3Array([_park_point(1558,34),_park_point(1590,41)])

func right_width(t:float) -> float:
	# Continue onto the paved apron in front of the concessions, leaving
	# the stalls and audience outside the course. Taper at both ends.
	var i := fposmod(t,1.0)*sample_count
	var apron := 3.0*smoothstep(1564,1568,i)*(1.0-smoothstep(1618,1622,i))
	return quay_width(t)+apron

func quay_width(t:float) -> float:
	var i := fposmod(t,1.0)*sample_count
	if i <= 1492 or i >= 1664: return half_width(t)
	if i <= 1542: return 7.0+15.0*smoothstep(1492,1542,i)
	if i <= 1564: return 22.0+44.0*smoothstep(1542,1564,i)
	return 7.0+(59.0-27.0*smoothstep(1564,1622,i))*smoothstep(0,1,(1664-i)/42)

func wall_normal(point:Vector3,t:float,radius:float) -> Vector3:
	return (point-constrain(point,t,radius)).normalized()

# Leave room for steering onto either carriageway before the tapered splitter.
func campus_lane(t:float, lane:float) -> float:
	var i := fposmod(t,1.0)*sample_count
	return lerpf(lane,5.6 if lane>=0 else -5.6,smoothstep(672,700,i)*(1.0-smoothstep(900,923,i)))

func constrain(point:Vector3,t:float,radius:float) -> Vector3:
	var idx := fposmod(t,1.0)*sample_count
	var right := (sample(t+0.001)-sample(t-0.001)).cross(Vector3.UP).normalized()
	var lateral := (point-sample(t)).dot(right)
	if idx>698 and idx<899:
		var inner := (1.65+radius)*smoothstep(0,12,minf(idx-698,899-idx))
		# Match the five-sample curb tapers generated in median.py.
		for gap in crossings:
			var distance := maxf(gap[0]-idx,idx-gap[1])
			inner = minf(inner,(1.65+radius)*smoothstep(0,5,distance))
		if absf(lateral)<inner:
			return point+right*((inner if lateral>=0 else -inner)-lateral)
	if lateral < 0 or idx < 1382 or idx > 1665:
		var limit := half_width(t)-radius
		return point-right*(lateral-clampf(lateral,-limit,limit))
	# Join the road boundary to the outer deck edge so a kart cannot
	# cut across the sandy shoulder at the fork.
	if idx < 1391:
		var outer := lerpf(7,17.1,(idx-1382)/9)-radius
		if lateral > outer: return point-right*(lateral-outer)
	# The mole is open at each end. Keep the kart within the painted edges.
	var index := _deck_index(point)
	if index >= 4:
		var delta := (point-_bridge_sample(index)).slide(Vector3.UP)
		# Keep the inside of the fork open until the deck clears the road.
		if index<14 and delta.dot(_deck_right(index))<0: return point
		var distance := delta.length()
		if distance <= DECK_HALF:
			if distance > DECK_HALF-radius:
				point -= delta.normalized()*(distance-DECK_HALF+radius+0.01)
			return point
		if distance < DECK_HALF+radius:
			point += delta.normalized()*(DECK_HALF+radius-distance+0.01)
	# Project onto the sloping course boundary instead of snapping to a lateral
	# offset. Its long taper forces a glancing blow back along the exit.
	if idx >= 1542 and lateral > right_width(t)-radius*5:
		var best := INF
		var closest := point
		var outward := right
		var k := floori(idx)-1541
		for j in range(maxi(0,k-6),mini(_edge.size()-1,k+7)):
			var a := _edge[j]
			var b := _edge[j+1]
			a.y = point.y
			b.y = point.y
			var p := Geometry3D.get_closest_point_to_segment(point,a,b)
			var dist := p.distance_squared_to(point)
			if dist < best:
				best = dist
				closest = p
				outward = (b-a).cross(Vector3.UP).normalized()
		if (point-closest).dot(outward)>-radius:
			point = closest-outward*(radius+0.01)
	if lateral > 9:
		for obstacle in _islands:
			var center := Vector3(obstacle.x,point.y,obstacle.z)
			if center.distance_squared_to(point) < (radius+obstacle.y)**2:
				var away := (point-center).normalized()
				if away == Vector3.ZERO: away = -right
				point = center+away*(radius+obstacle.y+0.01)
	return point

# The course uses analytic barriers (including medians and the pier), not physics bodies.
# Sweep in short steps so a lock or projectile cannot cut through a bend.
func obstruction(a:Vector3,b:Vector3) -> Vector3:
	var count := maxi(1,ceili(a.distance_to(b)/0.85))
	for k in range(1,count+1):
		var p := a.lerp(b,float(k)/count)
		var t := closest_meters(p)/length
		if p.y <= surface_y(p,t)+0.1: return p
		var safe := constrain(p,t,0.12)
		if safe.distance_squared_to(p)>0.00001: return safe
	return Vector3.INF

func grapple_point(origin:Vector3,dir:Vector3,reach:float) -> Vector3:
	var end := origin+dir*reach
	var wall := obstruction(origin,end)
	var limit := reach if wall == Vector3.INF else origin.distance_to(wall)
	# Forest trunks sit beyond the soft driving limit. Keep the tighter
	# clearance at solid barriers such as the tunnel walls and median.
	var sample_id := closest_meters(wall)/length*sample_count if wall != Vector3.INF else 0.0
	var margin := 11.0 if (sample_id>231 and sample_id<440) or (sample_id>508 and sample_id<652) else 4.5
	var best := INF
	var result := Vector3.INF
	for p in anchors:
		var offset := p-origin
		var along := offset.dot(dir)
		if along < 2 or along > limit+margin or offset.length_squared() > reach*reach: continue
		var miss := (offset-dir*along).length()
		if miss > 4.5: continue
		# Allow a trunk just outside a kerb, never one behind a distant wall.
		var score := along + miss*0.65
		if score >= best: continue
		var edge := obstruction(origin,p)
		if edge != Vector3.INF and edge.distance_to(p)>margin: continue
		best = score
		result = p
	if result != Vector3.INF: return result
	# A crest in the asphalt is not a grapple anchor.
	if wall != Vector3.INF:
		var t := closest_meters(wall)/length
		if wall.y > surface_y(wall,t)+0.2: return wall
	return Vector3.INF

func ground_y(point: Vector3) -> float:
	return surface_y(point,closest_meters(point)/length)

func ball_contact(_from: Vector3,point: Vector3) -> Dictionary:
	var t := closest_meters(point)/length
	var normal := wall_normal(point,t,1.0)
	if normal.is_zero_approx(): return {}
	return {"normal": normal, "point": constrain(point,t,1.0)}

func progress_near(point: Vector3,_meters: float) -> float:
	return closest_meters(point)

func pad_hit(index: int,lateral: float) -> bool:
	return absf(lateral) <= half_width(pads[index])
