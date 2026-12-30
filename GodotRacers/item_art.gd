extends RefCounted
## One shared indexed surface per rigid part, including the hand hinges.
const INK := Color("172146")
const STEEL := Color("465579")
const PEARL := Color("f6fbff")
const RED := Color("ff3449")
const GOLD := Color("ffb821")
const CYAN := Color("27faff")
const BLUE := Color("1388fc")
static var _models := {}

static func pickup() -> Node3D:
	return _instance("Pickup", _make_pickup)

static func ball() -> Node3D:
	return _instance("BeachBall", _make_ball)

static func rocket() -> Node3D:
	return _instance("Rocket", _make_rocket)

static func hand() -> Node3D:
	var palm := _instance("Slapper", _make_hand)
	# Two linked rows let all four claws close with only two extra draw calls.
	var fingers := _instance("Fingers", _make_fingers)
	fingers.position.z = -0.57
	palm.add_child(fingers)
	var tips := _instance("Tips", _make_tips)
	tips.position.z = -1.43
	fingers.add_child(tips)
	var thumb := _instance("Thumb", _make_thumb)
	thumb.position = Vector3(-2.22,0,1.52)
	palm.add_child(thumb)
	return palm

static func flex(palm: Node3D, closure: float):
	palm.get_node("Fingers").rotation.x = -0.81*closure
	palm.get_node("Fingers/Tips").rotation.x = -1.15*closure
	# Oppose the thumb across the palm as the knuckles bend.
	var fold := Quaternion(Vector3(-1.64,-0.1,-2.18).normalized(), Vector3(1.45,-1.9,1.3).normalized())
	palm.get_node("Thumb").quaternion = Quaternion.IDENTITY.slerp(fold,closure)

static func piston() -> MeshInstance3D:
	return _instance("Telescope",_make_piston)

static func _instance(id: String, build: Callable) -> MeshInstance3D:
	if not _models.has(id):
		var batch := Batch.new()
		build.call(batch)
		_models[id] = batch.finish(id == "Pickup")
	var node := MeshInstance3D.new()
	node.name = id
	node.mesh = _models[id]
	if id == "Pickup":
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return node

class Batch:
	var points := PackedVector3Array()
	var normals := PackedVector3Array()
	var colors := PackedColorArray()
	var indices := PackedInt32Array()
	var frame := Basis.IDENTITY

	func finish(unlit: bool) -> ArrayMesh:
		var arrays := []
		arrays.resize(Mesh.ARRAY_MAX)
		arrays[Mesh.ARRAY_VERTEX] = points
		arrays[Mesh.ARRAY_NORMAL] = normals
		arrays[Mesh.ARRAY_COLOR] = colors
		arrays[Mesh.ARRAY_INDEX] = indices
		var mesh := ArrayMesh.new()
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
		var paint := StandardMaterial3D.new()
		paint.vertex_color_use_as_albedo = true
		paint.vertex_color_is_srgb = true
		paint.roughness = 0.46
		paint.metallic_specular = 0.24
		if unlit: paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		# Match the double-sided vertex colors on the impact stars.
		if OS.has_feature("web") and unlit: paint.cull_mode = BaseMaterial3D.CULL_DISABLED
		mesh.surface_set_material(0, paint)
		return mesh

	func part(mesh: PrimitiveMesh, pos: Vector3, axes: Basis, tint: Color):
		var data := mesh.get_mesh_arrays()
		var base := points.size()
		for p in data[Mesh.ARRAY_VERTEX]:
			points.append(frame*(pos+axes*p))
			colors.append(tint)
		for n in data[Mesh.ARRAY_NORMAL]: normals.append(frame*axes*n)
		for index in data[Mesh.ARRAY_INDEX]: indices.append(base+index)

	func rod(a: Vector3, b: Vector3, radius: float, tint: Color, tip := -1.0, sides := 16):
		var tube := CylinderMesh.new()
		tube.height = a.distance_to(b)
		tube.bottom_radius = radius
		tube.top_radius = radius if tip < 0 else tip
		tube.radial_segments = sides
		tube.rings = 0
		part(tube,(a+b)*0.5,Basis(Quaternion(Vector3.UP,(b-a).normalized())),tint)

	func block(pos: Vector3, size: Vector3, tint: Color, bevel: float, yaw := 0.0):
		# Project a box grid onto a rounded core with a constant corner radius.
		var axes := frame*Basis(Vector3.UP,yaw)
		var half := size*0.5
		var core := half-Vector3.ONE*bevel
		for side in [Vector3.RIGHT,Vector3.UP,Vector3.BACK,Vector3.LEFT,Vector3.DOWN,Vector3.FORWARD]:
			var u: Vector3 = Vector3.RIGHT if side.x == 0 else Vector3.UP
			var v: Vector3 = u.cross(side)
			var extent := Vector2(absf(half.dot(u)),absf(half.dot(v)))
			var base := points.size()
			for j in 4:
				for i in 4:
					var x: float = [-extent.x,-extent.x+bevel,extent.x-bevel,extent.x][i]
					var y: float = [-extent.y,-extent.y+bevel,extent.y-bevel,extent.y][j]
					var p: Vector3 = side*half+u*x+v*y
					var inner := p.clamp(-core,core)
					var n := (p-inner).normalized()
					points.append(frame*pos+axes*(inner+n*bevel))
					normals.append(axes*n)
					colors.append(tint)
					if i < 3 and j < 3:
						var k := base+4*j+i
						indices.append_array(PackedInt32Array([k,k+1,k+4,k+4,k+1,k+5]))

static func _make_pickup(b: Batch):
	b.block(Vector3.ZERO,Vector3(1.12,1.26,1.12),CYAN,0.22)
	b.block(Vector3.ZERO,Vector3(1.15,1.10,1.15),BLUE,0.19)
	for i in 4:
		b.frame = Basis(Vector3.UP,i*PI/2)
		b.block(Vector3(0,0,0.548),Vector3(0.82,0.99,0.12),INK,0.055)
		# Paint the hook as a curved ribbon, flush with the inset badge.
		var hook := PackedVector2Array()
		for j in 17:
			var angle := lerpf(PI,-1.0,j/16.0)
			hook.append(Vector2(0.19*cos(angle),0.17+0.155*sin(angle)))
		hook.append(Vector2(0.033,-0.012))
		hook.append(Vector2(0,-0.047))
		hook.append(Vector2(0,-0.108))
		for j in hook.size():
			var tangent := hook[mini(j+1,hook.size()-1)]-hook[maxi(j-1,0)]
			var edge := tangent.normalized().orthogonal()*0.066
			var start := b.points.size()
			for p in [hook[j]+edge,hook[j]-edge]:
				b.points.append(b.frame*Vector3(p.x,p.y,0.611))
				b.normals.append(b.frame*Vector3.BACK)
				b.colors.append(PEARL)
			if j > 0:
				b.indices.append_array(PackedInt32Array([start-2,start-1,start,start,start-1,start+1]))
		b.rod(Vector3(0,-0.268,0.61),Vector3(0,-0.268,0.625),0.084,GOLD,-1,12)

static func _make_ball(b: Batch):
	# Separate the fabric gores at the seams to keep the stripes crisp.
	var panels := [RED,PEARL,GOLD,PEARL,BLUE,PEARL,Color("16d5b9"),PEARL]
	b.frame = Basis(Vector3.FORWARD,0.47)
	for i in 8:
		var base := b.points.size()
		for j in 17:
			var latitude := (j-8)*PI/18
			for k in 6:
				var lon := (i+k/5.0)*PI/4
				var n := Vector3(sin(lon)*cos(latitude),sin(latitude),cos(lon)*cos(latitude))
				b.points.append(b.frame*n*(0.987+0.013*sin(k*PI/5)))
				b.normals.append(b.frame*n)
				b.colors.append(panels[i])
				if j < 16 and k < 5:
					var index := base+j*6+k
					b.indices.append_array(PackedInt32Array([index,index+6,index+1,index+1,index+6,index+7]))
	for side in [Vector3.UP,Vector3.DOWN]:
		b.rod(side*0.95,side*0.995,0.19,PEARL,0.16,32)
		b.rod(side*0.99,side,0.12,RED,-1,24)

static func _make_rocket(b: Batch):
	b.rod(Vector3.BACK*0.68,Vector3.FORWARD*0.44,0.28,PEARL,0.31)
	b.rod(Vector3.FORWARD*0.44,Vector3.FORWARD*0.72,0.31,RED,0.25)
	b.rod(Vector3.FORWARD*0.72,Vector3.FORWARD*1.01,0.25,RED,0.06)
	b.rod(Vector3.FORWARD*0.19,Vector3.FORWARD*0.41,0.32,INK)
	b.rod(Vector3.FORWARD*0.25,Vector3.FORWARD*0.32,0.325,CYAN)
	b.rod(Vector3.BACK*0.6,Vector3.BACK*0.86,0.31,STEEL,0.24)
	b.rod(Vector3.BACK*0.86,Vector3.BACK*1.65,0.23,GOLD,0.01)
	b.rod(Vector3.BACK*0.86,Vector3.BACK*1.27,0.26,PEARL,0.095)
	for i in 4:
		b.frame = Basis(Vector3.BACK,i*PI/2)
		b.block(Vector3(0.38,0,0.56),Vector3(0.56,0.1,0.29),RED,0.045,-0.8)

static func _make_hand(b: Batch):
	# Dorsal armor, concentric drive hub, four jointed digits and a thumb.
	b.block(Vector3(0,0,1.08),Vector3(5.15,1.28,3.55),INK,0.60)
	b.block(Vector3(0,0.18,1.08),Vector3(5.32,1.31,3.32),PEARL,0.59)
	b.block(Vector3(0,0.56,1.2),Vector3(4.0,0.77,2.77),GOLD,0.37)
	var hub := Vector3(0,0,1.2)
	b.rod(hub+Vector3.UP*0.9,hub+Vector3.UP,1.06,INK,-1,24)
	b.rod(hub+Vector3.UP,hub+Vector3.UP*1.07,0.85,CYAN,-1,24)
	b.rod(hub+Vector3.UP*1.07,hub+Vector3.UP*1.12,0.62,BLUE,-1,24)
	b.rod(Vector3.BACK*2.52,Vector3.BACK*3.94,1.07,STEEL,0.88)
	b.rod(Vector3.BACK*2.93,Vector3.BACK*3.55,1.15,INK)
	b.rod(Vector3.BACK*3.17,Vector3.BACK*3.34,1.17,CYAN)
	for i in 4:
		var x := (i-1.5)*1.24
		b.rod(Vector3(x-0.46,0.15,-0.57),Vector3(x+0.46,0.15,-0.57),0.55,INK)
		b.rod(Vector3(x-0.22,0.15,-0.57),Vector3(x+0.22,0.15,-0.57),0.57,CYAN)
	b.rod(Vector3(-2.22,0,0.98),Vector3(-2.22,0,2.1),0.61,INK)

static func _make_fingers(b: Batch):
	for i in 4:
		var x := (i-1.5)*1.24
		b.block(Vector3(x,0,-0.705),Vector3(1.15,1.24,1.37),PEARL,0.32)
		b.rod(Vector3(x-0.53,0,-1.43),Vector3(x+0.53,0,-1.43),0.47,STEEL,-1,12)

static func _make_tips(b: Batch):
	for i in 4:
		var x := (i-1.5)*1.24
		var length: float = [1.51,1.98,1.74,1.17][i]
		b.block(Vector3(x,0,-(length+0.11)*0.5),Vector3(1.14,1.16,length-0.11),GOLD,0.39)

static func _make_thumb(b: Batch):
	b.block(Vector3(-0.65,0,-0.48),Vector3(1.31,1.19,2.42),PEARL,0.42,0.81)
	b.rod(Vector3(-1.13,0,-0.86),Vector3(-1.51,0,-1.65),0.50,STEEL)
	b.block(Vector3(-1.64,-0.1,-2.18),Vector3(1.27,1.17,1.82),GOLD,0.44,0.24)

static func _make_piston(b: Batch):
	# A stepped hydraulic strut, unit length along Y. Its ends are attached
	# to the chassis and wrist, so the polished inner shaft follows the palm.
	b.rod(Vector3.DOWN*0.5,Vector3.DOWN*0.06,0.29,INK)
	b.rod(Vector3.DOWN*0.45,Vector3.DOWN*0.15,0.31,BLUE)
	b.rod(Vector3.DOWN*0.15,Vector3.DOWN*0.12,0.32,CYAN)
	b.rod(Vector3.DOWN*0.06,Vector3.UP*0.50,0.19,PEARL)
	b.rod(Vector3.UP*0.18,Vector3.UP*0.25,0.25,STEEL)
	b.rod(Vector3.UP*0.22,Vector3.UP*0.24,0.26,GOLD)
