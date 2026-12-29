extends RefCounted

const LIFE := 10.0
const DEFLATE := 0.4
const BURST := 0.4
const STARS := 15
const STREAKS := 30
static var shapes: Array[ArrayMesh] = []
var bursts: Array[Node3D] = []
var pulse := 0.0
var axis := Vector3.UP
var roll := Basis.IDENTITY

# Flat gold stars and tapered streaks share two meshes across all impacts.
static func _shape(index:int) -> ArrayMesh:
	if not shapes.is_empty(): return shapes[index]
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.vertex_color_use_as_albedo = true
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	for kind in 2:
		var points := PackedVector3Array()
		var colors := PackedColorArray()
		var edges := 10 if kind == 0 else 4
		for i in edges:
			points.append(Vector3.ZERO)
			for j in [i,i+1]:
				var angle: float = j*TAU/edges + PI/2
				var radius := 1.0 if j%2 == 0 else (0.46 if kind == 0 else 0.09)
				points.append(Vector3(cos(angle),sin(angle),0)*radius)
			colors.append_array(PackedColorArray([Color("fffba2"),Color("ffb116"),Color("ffe20b")]))
		var arrays := []
		arrays.resize(Mesh.ARRAY_MAX)
		arrays[Mesh.ARRAY_VERTEX] = points
		arrays[Mesh.ARRAY_COLOR] = colors
		var mesh := ArrayMesh.new()
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
		mesh.surface_set_material(0,material)
		shapes.append(mesh)
	return shapes[index]

static func prewarm(parent:Node3D):
	for kind in 2:
		var part := MultiMeshInstance3D.new()
		var batch := MultiMesh.new()
		batch.transform_format = MultiMesh.TRANSFORM_3D
		batch.mesh = _shape(kind)
		batch.instance_count = STARS if kind == 0 else STREAKS
		batch.set_instance_transform(0,Transform3D.IDENTITY)
		part.multimesh = batch
		part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		parent.add_child(part)

# Impact particles stay at the point of contact while the ball rolls away.
class Burst extends Node3D:
	var age := 0.0
	var normal := Vector3.UP
	var seed_angle := 0.0

	func render(cam:Camera3D):
		var t := age/BURST
		if t >= 1:
			hide()
			return
		var frame := Basis(Quaternion(Vector3.UP,normal))
		var eye := cam.global_basis
		for k in 2:
			var batch: MultiMesh = get_child(k).multimesh
			for i in batch.instance_count:
				var angle := seed_angle+i*2.39996+k
				var arc := 0.24+0.78*fmod(i*0.618,1)
				var dir := frame*Vector3(cos(angle),arc,sin(angle)).normalized()
				var dist := (2.1+fmod(i*0.73,1.9))*(1-pow(1-t,2))
				var offset := dir*(dist+0.24)+Vector3.UP*(1.9*t-2.4*t*t)
				var size := (0.21 if k == 0 else 0.49)*(1-t*t)
				var spin := angle+t*5 if k == 0 else atan2(-dir.dot(eye.x),dir.dot(eye.y))
				var axes := (eye*Basis(Vector3.BACK,spin)).scaled(Vector3.ONE*size)
				batch.set_instance_transform(i,Transform3D(axes,offset))

func _impact(s,point:Vector3,normal:Vector3):
	axis = normal
	pulse = 0.24
	var burst: Burst
	for b in bursts:
		if not b.visible:
			burst = b
			break
	if not burst:
		if bursts.size() >= 4:
			burst = bursts.pop_front()
		else:
			burst = Burst.new()
			burst.top_level = true
			burst.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
			prewarm(burst)
			s.node.add_child(burst)
		bursts.append(burst)
	burst.global_position = point
	burst.normal = normal
	burst.seed_angle = s.age*13
	burst.age = 0
	burst.show()

func _animate(s,dt:float,cam:Camera3D):
	var spin_axis := Vector3.UP.cross(s.velocity).normalized()
	if spin_axis.length_squared() > 0.5:
		roll = roll.rotated(spin_axis,dt*6.5).orthonormalized()
	# Compress along the collision normal, rebound past round, then settle.
	var t := 1-pulse/0.24
	var length := 1.0-0.44*cos(t*TAU)*(1-t)
	var width := 1.0/sqrt(length)
	var frame := Basis(Quaternion(Vector3.UP,axis))
	s.node.basis = frame*Basis.from_scale(Vector3(width,length,width))*frame.transposed()*roll
	pulse = maxf(0,pulse-dt)
	for burst in bursts:
		if burst.visible:
			burst.render(cam)
			burst.age += dt

func advance(s,dt:float,items) -> bool:
	var game = items.game
	var p: Vector3 = s.node.position
	if s.deflate > 0:
		s.deflate = maxf(0,s.deflate-dt)
		var k: float = maxf(0.01,s.deflate/DEFLATE)
		s.node.basis = Basis.from_scale(Vector3(k,k*k,k))*roll
		var floor_y: float = game.track.sample(game.track.closest_meters(p)/game.track.length).y
		s.node.position.y = lerpf(floor_y+k*k,p.y,k)
		for burst in bursts:
			if burst.visible:
				burst.age += dt
				burst.render(game.cam)
		return s.deflate <= 0
	s.velocity.y -= 19*dt
	var next: Vector3 = p+s.velocity*dt
	for i in 4:
		if i == s.source or game.racers[i].damage or game.racers[i].lost: continue
		var center: Vector3 = game.cars[i].position+Vector3.UP
		var closest := Geometry3D.get_closest_point_to_segment(center,p,next)
		if closest.distance_to(center) >= 1.92: continue
		items.hit(i)
		var outward := (p-center).slide(Vector3.UP).normalized()
		if outward.is_zero_approx(): outward = -s.velocity.normalized()
		if s.velocity.dot(outward)<0: s.velocity = s.velocity.bounce(outward)
		s.velocity.y = 6.8
		next = p+s.velocity*dt
		_impact(s,center+outward,outward)
	var t: float = game.track.closest_meters(next)/game.track.length
	var normal: Vector3 = game.track.wall_normal(next,t,1.0)
	if not normal.is_zero_approx():
		next = game.track.constrain(next,t,1.0)
		if s.velocity.dot(normal)>0:
			s.velocity = s.velocity.bounce(normal)*0.96
			s.strikes += 1
			_impact(s,next+normal,-normal)
	var ground: float = game.track.surface_y(next,t)
	if next.y <= ground+1:
		next.y = ground+1
		s.velocity.y = clampf(absf(s.velocity.y)*0.88,5.5,8.0)
		_impact(s,next-Vector3.UP,Vector3.UP)
	s.node.position = next
	_animate(s,dt,game.cam)
	if s.age >= LIFE: s.deflate = DEFLATE
	return false
