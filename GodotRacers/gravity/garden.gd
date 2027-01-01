extends Node3D
const Course = preload("res://gravity/course.gd")
var batches := {}
var rng := RandomNumberGenerator.new()
var frame := Transform3D.IDENTITY
var obstacles: Array[Vector4] = []

func orient(p: Vector3):
	var n := p.normalized()
	# Project the reference direction onto the tangent plane so Y stays radial.
	var reference := Vector3.LEFT if absf(n.x)<0.99 else Vector3.FORWARD
	frame = Transform3D(Basis.looking_at(reference.slide(n).normalized(),n),n*Course.R)

func part(kind: String,color: String,pos: Vector3,size: Vector3,rot := Vector3.ZERO):
	var key := kind+color
	if not batches.has(key): batches[key] = []
	batches[key].append(frame*Transform3D(Basis.from_euler(rot).scaled_local(size),pos))

func build():
	rng.seed = 783
	orient(Vector3(-12,43,9))
	obstacles.append(Vector4(frame.origin.x,frame.origin.y,frame.origin.z,4.2))
	house()
	for i in 1550:
		var y := rng.randf_range(-1,1)
		var a := rng.randf()*TAU
		var p := Vector3(sqrt(1-y*y)*cos(a),y,sqrt(1-y*y)*sin(a))*Course.R
		if absf(p.x)<7 or absf(p.y)<7 or p.distance_to(Vector3(-12,43,9))<6: continue
		orient(p)
		frame.basis = frame.basis.rotated(p.normalized(),a*3)
		var forest := p.dot(Vector3(0.55,0.82,0.15))>20
		if i<280 and forest:
			var clear := true
			for ob in obstacles:
				if p.distance_to(Vector3(ob.x,ob.y,ob.z))<4: clear = false
			if not clear: continue
			obstacles.append(Vector4(p.x,p.y,p.z,1.22))
			frame.basis = frame.basis.scaled(Vector3.ONE*rng.randf_range(0.78,1.38))
			part("t",["maple1","pine4","pine4","maple5"][i%4],Vector3.ZERO,Vector3.ONE*0.88)
		elif i%17 == 0:
			part("v","stump",Vector3.ZERO,Vector3.ONE)
		elif i%12==0:
			part("s","808ba3",Vector3.ZERO,Vector3(2.2,1.4,1.65))
		else:
			var plant: String = ["plant0","plant0","plant4","plant5","plant6","plant7","plant9"][i%7]
			part("v",plant,Vector3.ZERO,Vector3.ONE*rng.randf_range(0.7,1.45))
	# Keep some foliage in view from the grid.
	for side in [-1,1]:
		for i in 12:
			var x: float = side*(7.6+0.65*sin(i))
			var z: float = i*1.7
			orient(Vector3(x,sqrt(Course.R*Course.R-x*x-z*z),z))
			part("v",["plant4","plant6","plant9"][i%3],Vector3.ZERO,Vector3.ONE)
	for key in batches:
		var mesh: Mesh
		if key[0] in ["t","v"]:
			mesh = load("res://gravity/"+key.substr(1)+".obj")
		else:
			mesh = SphereMesh.new() if key[0]=="s" else BoxMesh.new()
			if mesh is SphereMesh:
				mesh.radial_segments = 10
				mesh.rings = 5
			var mat := StandardMaterial3D.new()
			mat.albedo_color = Color(key.substr(1))
			mat.roughness = 0.9
			mesh.surface_set_material(0,mat)
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = mesh
		mm.instance_count = batches[key].size()
		for j in mm.instance_count: mm.set_instance_transform(j,batches[key][j])
		var node := MultiMeshInstance3D.new()
		node.multimesh = mm
		if key[0]=="v": node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		if key[0] in ["t","v"]:
			var paint := ShaderMaterial.new()
			paint.shader = preload("res://canopy.gdshader")
			paint.set_shader_parameter("boughs",preload("res://island_boughs.png") if key[0]=="t" else preload("res://verge_Meadow.png"))
			paint.set_shader_parameter("has_bark",key[0]=="t")
			# The meadow atlas also contains rigid props such as stumps.
			if key[0] == "v": paint.set_shader_parameter("wind_strength", 0.0)
			node.material_override = paint
		add_child(node)
	batches.clear()

func house():
	part("b","764039",Vector3.ZERO,Vector3(6.6,1,5.6))
	part("b","fff0be",Vector3(0,2,0),Vector3(6,3.6,5))
	part("b","804535",Vector3(0,1.5,2.52),Vector3(1.2,2.25,0.16))
	part("b","a45339",Vector3(2,5,-1),Vector3(0.72,2.4,0.75))
	for side in [-1,1]:
		part("b","e44039",Vector3(side*1.75,4.27,0),Vector3(4.18,0.38,6.1),Vector3(0,0,-0.53*side))
		part("b","794335",Vector3(side*1.98,2,2.52),Vector3(1.48,1.68,0.16))
		for j in [-1,1]:
			part("b","ffcf52",Vector3(side*1.98+0.32*j,2,2.61),Vector3(0.54,1.36,0.08))
			part("b","784237",Vector3(side*3,2,j*2.5),Vector3(0.24,3.7,0.24))
		for j in 8:
			part("b","ffdda1",Vector3(0,3.8+j*0.19,side*2.42),Vector3(5.8-j*0.68,0.24,0.15))
