extends Node3D

const Course = preload("res://gravity/course.gd")
const WHITE := Color("f4faff")
const GOLD := Color("ffbe26")
const BLUE := Color("2451c9")
const INK := Color("18254b")
const ICE := Color("3bffed")
var paint := {}

func _ready():
	var world := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	env.sky = Sky.new()
	env.sky.radiance_size = Sky.RADIANCE_SIZE_64
	var daylight := ShaderMaterial.new()
	daylight.shader = preload("res://gravity/space.gdshader")
	env.sky.sky_material = daylight
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("ccdfff")
	env.ambient_light_energy = 0.65
	world.environment = env
	add_child(world)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-38,-32,0)
	daylight.set_shader_parameter("sun_dir",sun.basis.z)
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 65
	if OS.has_feature("web"):
		sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
		sun.directional_shadow_max_distance = 38
	sun.light_energy = 1.05
	add_child(sun)
	var globe := SphereMesh.new()
	globe.radius = Course.R
	globe.height = Course.R*2
	globe.radial_segments = 192
	globe.rings = 96
	_planet(globe,Vector3.ZERO,false)
	var ring := TorusMesh.new()
	ring.inner_radius = Course.MAJOR-Course.TUBE
	ring.outer_radius = Course.MAJOR+Course.TUBE
	ring.rings = 160
	ring.ring_segments = 96
	_planet(ring,Course.CENTER,true)
	_road()
	_tower()
	_jump()

func _planet(mesh: Mesh, origin: Vector3, ring: bool):
	var shader := ShaderMaterial.new()
	shader.shader = preload("res://gravity/planet.gdshader")
	shader.set_shader_parameter("ring",ring)
	shader.set_shader_parameter("grass",preload("res://grass_cells.png"))
	shader.set_shader_parameter("asphalt",preload("res://road/circuit_TarmacBase Color.png"))
	mesh.surface_set_material(0,shader)
	_place(mesh,origin)

func _place(mesh: Mesh, origin: Vector3):
	var part := MeshInstance3D.new()
	part.mesh = mesh
	part.position = origin
	add_child(part)
	return part

func _box(p: Vector3, size: Vector3, color: Color) -> MeshInstance3D:
	var mesh := BoxMesh.new()
	mesh.size = size
	if not paint.has(color):
		var mat := StandardMaterial3D.new()
		mat.albedo_color = color
		mat.emission_enabled = true
		mat.emission = color
		mat.emission_energy_multiplier = 0.75 if color == ICE else 0.15
		paint[color] = mat
	mesh.material = paint[color]
	return _place(mesh,p)

func _road():
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for row in 100:
		for col in 24:
			var color := INK if col < 12 else Color("273762")
			if col == 0 or col == 23: color = WHITE if row%6 < 3 else Color("fa3855")
			for corner in [Vector2.ZERO,Vector2.RIGHT,Vector2.ONE,Vector2.ZERO,Vector2.ONE,Vector2.DOWN]:
				var x: float = -Course.HALF+(col+corner.x)*0.5
				var s: float = Course.END*(row+corner.y)/100.0
				st.set_color(color)
				st.set_normal(Course.normal(x,s))
				st.add_vertex(Course.ramp(x,s))
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	st.set_material(mat)
	_place(st.commit(),Vector3.ZERO)
	for i in 12:
		var s := 2.0+4*i
		for side in [-1,1]:
			var x: float = side*5.96
			var n := Course.normal(x,s)
			var rail := _box(Course.ramp(x,s)+n*0.03,Vector3(0.18,0.04,4.14),ICE)
			rail.look_at(Course.ramp(x,s+0.1)+n*0.03,n)
			var arrow := _box(Course.ramp(side*0.73,s)+Course.normal(0,s)*0.035,Vector3(1.84,0.04,0.33),GOLD)
			arrow.look_at(arrow.position+Course.ramp(0,s+0.1)-Course.ramp(0,s),Course.normal(0,s))
			arrow.rotate_object_local(Vector3.UP,-side*0.5)

func _tower():
	_box(Vector3(0,58,-18),Vector3(11,38,9),BLUE)
	for i in 7:
		_box(Vector3(0,46+5*i,-18),Vector3(11.6,0.45,9.5),WHITE)
	for side in [-1,1]:
		_box(Vector3(side*5.5,59,-14),Vector3(0.6,36,0.6),GOLD)
		for j in 3:
			var z: float = 4+7*j
			var base := Vector3(side*6.8,sqrt(Course.R*Course.R-z*z-6.8*6.8),z)
			_box(base+Vector3.UP*2,Vector3(0.14,4.5,0.14),INK)
			_box(base+Vector3.UP*4.25,Vector3(0.38,0.38,0.38),ICE)
			_box(base+Vector3(side*0.94,3.3,0),Vector3(1.85,1.2,0.08),BLUE)
			for k in 4:
				for l in 2:
					if (k+l)%2==0:
						_box(base+Vector3(side*(0.26+k*0.45),3.0+l*0.59,0.05),Vector3(0.45,0.59,0.04),WHITE)

func _jump():
	for i in range(-10,16):
		var s := i*0.5
		var a := Course.jump_point(0,s)
		var b := Course.jump_point(0,s+0.5)
		var c := (ICE if i%3==0 else BLUE) if i<0 else (GOLD if i%4==0 else INK)
		var plank := _box((a+b)*0.5,Vector3(2*Course.WIDTH,0.12,a.distance_to(b)+0.05),c)
		plank.look_at(b,a.normalized())
		for side in [-1,1]:
			var line := _box(plank.position+Vector3.RIGHT*side*4.4,Vector3(0.2,0.19,0.65),GOLD)
			line.basis = plank.basis
