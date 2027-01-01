extends "res://track.gd"
## Sampled race ribbons. Sections are sampled in their local road frame.
const N := 29
var key: String
var pickups := PackedVector3Array()
var right_edges := PackedFloat32Array()
var normals := PackedVector3Array()
var profiles := PackedFloat32Array()
var spacing: float

func _init(id: String):
	key = id

func build(report := Callable()) -> void:
	var route = JSON.parse_string(FileAccess.get_file_as_string("res://road/"+key+".json"))
	spacing = route.scale*.5
	var skyline: Dictionary = {}
	if key=="city":
		skyline = JSON.parse_string(FileAccess.get_file_as_string("res://road/skyline.json"))
		for index in skyline.plaza:
			var row: Array = route.path[int(index)]
			for j in N: row[8+j] *= skyline.plaza[index]
	var garden: Dictionary = {}
	if key == "chess":
		garden = JSON.parse_string(FileAccess.get_file_as_string("res://road/garden.json"))
		# Match the contact plane, normals and limits to the playable tiles.
		for section in garden.sections:
			var row: Array = route.path[int(section[0])]
			for axis in 3:
				row[axis] = section[1+axis]
				row[5+axis] = section[5+axis]
			row[3] = section[4]
			row[4] = section[4]
			for j in N: row[8+j] = 0.0
	for row in route.path:
		_points.append(Vector3(row[0],row[1],row[2]))
		widths.append(row[3])
		right_edges.append(row[4])
		normals.append(Vector3(row[5],row[6],row[7]))
		if row.size()>8:
			for j in N: profiles.append(row[8+j])
	sample_count = _points.size()
	await index_route(report)
	if report.is_valid():
		var labels := {"purr":"Threading the Sunset Loom","chess":"Planting the royal gardens","city":"Placing city buildings","canyon":"Building the canyon railway"}
		await report.call(labels[key],42)
	var model = load("res://tracks/"+key+".glb").instantiate()
	add_child(model)
	assemble_course(model,route,skyline if key=="city" else garden)
	start_line()

func assemble_course(model: Node3D,_route: Dictionary,layout: Dictionary):
	if key=="chess": preload("res://tracks/garden.gd").assemble(self,model,layout)
	else:
		preload("res://tracks/skyline.gd").assemble(model,layout)
	for t in ([.088,.26,.56,.81] if key=="city" else [.11,.24,.63,.89]):
		var span := minf(half_width(t),right_width(t))*.38
		for i in range(-2,3): pickups.append(contact(t,i*span))

func start_line():
	var mesh := ImmediateMesh.new()
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLES,mat)
	var tile := minf(half_width(0),right_width(0))/12.
	for i in range(-12,12):
		for j in 2:
			for corner in [Vector2.ZERO,Vector2.RIGHT,Vector2.ONE,Vector2.ZERO,Vector2.ONE,Vector2.DOWN]:
				mesh.surface_set_color(Color.WHITE if (i+j)%2==0 else Color("171b32"))
				mesh.surface_set_normal(Vector3.UP)
				mesh.surface_add_vertex(contact((j+corner.y-1)*tile/length,(i+corner.x)*tile)+Vector3.UP*.055)
	mesh.surface_end()
	var line := MeshInstance3D.new()
	line.mesh = mesh
	add_child(line)

func right_width(t:float) -> float:
	var u := fposmod(t,1.)*sample_count
	var i := floori(u)
	return lerpf(right_edges[i],right_edges[(i+1)%sample_count],u-i)

func surface_up(_p:Vector3,t:float) -> Vector3:
	var u := fposmod(t,1.)*sample_count
	var i := floori(u)
	return normals[i].lerp(normals[(i+1)%sample_count],u-i).normalized()

func right_at(t:float) -> Vector3:
	return (sample(t+.001)-sample(t-.001)).cross(surface_up(Vector3.ZERO,t)).normalized()

func contact(t:float,lane:float) -> Vector3:
	var u := fposmod(t,1.)*sample_count
	var i := floori(u)
	if profiles.is_empty(): return sample(t)+right_at(t)*lane+surface_up(Vector3.ZERO,t)*.025
	var pos := clampf(14+lane/spacing,0,28)
	var j := mini(27,floori(pos))
	var a := i*N+j
	var b := ((i+1)%sample_count)*N+j
	var h := lerpf(lerpf(profiles[a],profiles[a+1],pos-j),lerpf(profiles[b],profiles[b+1],pos-j),u-i)
	return sample(t)+right_at(t)*lane+surface_up(Vector3.ZERO,t)*(h+.025)

func surface_y(p:Vector3,t:float) -> float:
	return contact(t,(p-sample(t)).dot(right_at(t))).y

func safe_lane(t:float,lane:float,radius:float) -> float:
	return clampf(lane,radius-half_width(t),right_width(t)-radius)

func constrain(p:Vector3,t:float,radius:float) -> Vector3:
	var side := right_at(t)
	var lane := (p-sample(t)).dot(side)
	return p+side*(safe_lane(t,lane,radius)-lane)

func campus_lane(_t:float,lane:float) -> float: return lane
func is_water(_p:Vector3,_t:float) -> bool: return false

func progress_near(point:Vector3,meters:float) -> float:
	var index := roundi(meters / length * sample_count)
	return project_road(point,range(index-6,index+7))

func closest_meters(point:Vector3) -> float:
	var cell := Vector2i((Vector2(point.x,point.z)/CELL).floor())
	if _cells.has(cell): return project_road(point,_cells[cell])
	return project_road(point,range(sample_count))

func project_road(p:Vector3,indices:Array) -> float:
	var best := INF
	var progress := 0.
	for k in indices:
		var i := posmod(k,sample_count)
		var d := _points[i+1]-_points[i]
		var a := p-_points[i]
		var u := clampf(a.dot(d)/d.length_squared(),0,1)
		var error := (a-u*d).length_squared()
		if error<best:
			best=error
			progress=(i+u)*length/sample_count
	return progress

func road_up(p:Vector3) -> Vector3:
	return surface_up(p,closest_meters(p)/length)

func road_floor(p:Vector3) -> Vector3:
	var t := closest_meters(p)/length
	return contact(t,(p-sample(t)).dot(right_at(t)))

func obstruction(a:Vector3,b:Vector3) -> Vector3:
	var count := maxi(1,ceili(a.distance_to(b)/.85))
	for k in range(1,count+1):
		var p := a.lerp(b,float(k)/count)
		var t := closest_meters(p)/length
		var floor_point := contact(t,(p-sample(t)).dot(right_at(t)))
		if (p-floor_point).dot(surface_up(p,t))<=.1: return p
		var safe := constrain(p,t,.12)
		if safe.distance_squared_to(p)>.00001: return safe
	return Vector3.INF
