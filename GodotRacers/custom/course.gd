extends StaticBody3D
## Static collision is built in world space so mirrored, nested and
## non-uniformly scaled meshes have the same silhouette as the artwork.
const LIMIT := preload("res://custom/blend_reader.gd").MAX_TRIANGLES
var markers := PackedVector3Array()
var lowest := 0.0
var triangles := 0

func build(source: Node3D) -> String:
	var pattern := RegEx.create_from_string("^Item_[0-9]+$")
	var faces := PackedVector3Array()
	var nodes := source.find_children("*","Node3D",true,false)
	nodes.push_front(source)
	for node in nodes:
		if node is MeshInstance3D and node.mesh and node.is_visible_in_tree():
			var xform: Transform3D = node.global_transform
			if not xform.is_finite() or absf(xform.basis.determinant())<0.0000001: continue
			var points: PackedVector3Array = node.mesh.get_faces()
			triangles += points.size()/3
			if triangles>LIMIT: return "Reduce your track to 500,000 triangles or fewer."
			points = xform * points
			for point in points:
				if not point.is_finite(): return "Invalid vertex coordinates in the track."
				lowest = minf(lowest,point.y)
			faces.append_array(points)
		elif node.get_class()=="Node3D" and pattern.search(node.name):
			if node.global_position.is_finite(): markers.append(node.global_position)
	if faces.is_empty(): return "No visible mesh faces found. Convert your road to a mesh in Blender."
	var collider := CollisionShape3D.new()
	var shape := ConcavePolygonShape3D.new()
	shape.backface_collision = true
	shape.set_faces(faces)
	collider.shape = shape
	add_child(collider)
	return ""

func ray(a: Vector3,b: Vector3) -> Dictionary:
	if a.is_equal_approx(b): return {}
	var query := PhysicsRayQueryParameters3D.create(a,b,1)
	query.hit_back_faces = true
	return get_world_3d().direct_space_state.intersect_ray(query)

func obstruction(a: Vector3,b: Vector3) -> Vector3:
	return ray(a,b).get("position",Vector3.INF)

func grapple_point(origin: Vector3,dir: Vector3,reach: float) -> Vector3:
	var hit := ray(origin,origin+dir*reach)
	if not hit.is_empty() and hit.normal.y<0.65: return hit.position
	return Vector3.INF

func ground_y(p: Vector3) -> float:
	var hit := ray(p+Vector3.UP*0.4,p-Vector3.UP*150)
	return hit.position.y if not hit.is_empty() else p.y-150

func ball_contact(p: Vector3,next: Vector3) -> Dictionary:
	var dir := p.direction_to(next)
	var hit := ray(p,next+dir)
	if hit.is_empty() or hit.normal.y>0.6: return {}
	return {"normal": -hit.normal, "point": hit.position+hit.normal}
