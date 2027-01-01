extends "res://track.gd"
## Imported GodotKart ribbons. Sections are sampled in their local road frame.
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
	for row in route.path:
		_points.append(Vector3(row[0],row[1],row[2]))
		widths.append(row[3])
		right_edges.append(row[4])
		normals.append(Vector3(row[5],row[6],row[7]))
		for j in N: profiles.append(row[8+j])
	sample_count = _points.size()
	await index_route(report)
	if report.is_valid(): await report.call("Placing "+key.capitalize()+" Track scenery",42)
	var model = load("res://tracks/"+key+".glb").instantiate()
	model.scale = Vector3.ONE*route.scale
	add_child(model)
	if key=="chess": prepare_board(model)
	else:
		light_tunnel(route.scale)
		var fixtures = model.find_child("Cylinder",true,false)
		if fixtures:
			var panel := StandardMaterial3D.new()
			panel.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			panel.albedo_color = Color(.82,.93,1.)
			fixtures.material_override = panel
	for t in ([.088,.26,.56,.81] if key=="city" else [.11,.24,.63,.89]):
		var span := minf(half_width(t),right_width(t))*.38
		for i in range(-2,3): pickups.append(contact(t,i*span))
	start_line()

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
	var pos := clampf(14+lane/spacing,0,28)
	var j := mini(27,floori(pos))
	var a := i*N+j
	var b := ((i+1)%sample_count)*N+j
	var h := lerpf(lerpf(profiles[a],profiles[a+1],pos-j),lerpf(profiles[b],profiles[b+1],pos-j),u-i)
	return sample(t)+right_at(t)*lane+surface_up(Vector3.ZERO,t)*(h+.025)

func surface_y(p:Vector3,t:float) -> float:
	return contact(t,(p-sample(t)).dot(right_at(t))).y

func constrain(p:Vector3,t:float,radius:float) -> Vector3:
	var side := right_at(t)
	var lane := (p-sample(t)).dot(side)
	return p+side*(clampf(lane,radius-half_width(t),right_width(t)-radius)-lane)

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

func prepare_board(model:Node3D):
	# The original free-drive board had loose pawns in the middle of
	# the racing line. Keep the pieces and flank the timed course.
	for pawn in model.find_children("Circle*","MeshInstance3D",true,false):
		var box:AABB=model.transform*pawn.transform*pawn.get_aabb()
		var p := box.get_center()
		var t := closest_meters(p)/length
		var side := right_at(t)
		var lane := side.dot(p-sample(t))
		var clearance := (half_width(t) if lane<0 else right_width(t))+box.size.x*.5+.7
		var offset := side*signf(lane)*maxf(0,clearance-absf(lane))
		pawn.position += offset/model.scale.x
		anchors.append(p+offset)
	# The checkerboard replaces the dirt across the straight.
	var posts := MultiMesh.new()
	posts.transform_format = MultiMesh.TRANSFORM_3D
	var pin := CylinderMesh.new()
	pin.radial_segments=8
	pin.top_radius=.22
	pin.bottom_radius=.35
	var paint := StandardMaterial3D.new()
	paint.albedo_color=Color("df4027")
	pin.material=paint
	posts.mesh=pin
	posts.instance_count=28
	for i in 28:
		var t := (151.+floori(i*.5)*8)/sample_count
		var lane := -half_width(t) if i%2==0 else right_width(t)
		posts.set_instance_transform(i,Transform3D(Basis.IDENTITY,contact(t,lane)+Vector3.UP*.85))
	var markers := MultiMeshInstance3D.new()
	markers.multimesh=posts
	add_child(markers)

func light_tunnel(units:float):
	# Light positions from the Godot 3 scene, scaled with the GLB.
	for p in [Vector3(86.61,4.71,-44.25),Vector3(72.08,4.47,-43.68),
			Vector3(36.58,1.63,-50.2),Vector3(28.4,1.34,-58.73),
			Vector3(21.51,3.91,-42.34),Vector3(38.21,4.34,-35.93),
			Vector3(63.21,5.4,-51.49),Vector3(72.39,6.45,-56.73)]:
		var lamp := OmniLight3D.new()
		lamp.position = p*units
		lamp.light_color = Color("cceaff")
		lamp.light_energy = 5.5
		lamp.omni_attenuation = .56
		lamp.omni_range = 10*units
		lamp.distance_fade_enabled = true
		lamp.distance_fade_begin = 90.
		add_child(lamp)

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
		var lane := (p-sample(t)).dot(right_at(t))
		if (p-contact(t,lane)).dot(surface_up(p,t))<=.1: return p
		var safe := constrain(p,t,.12)
		if safe.distance_squared_to(p)>.00001: return safe
	return Vector3.INF
