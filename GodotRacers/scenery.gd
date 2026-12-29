extends RefCounted

const TREE_SWITCH := 85.0
var distant: Array[MeshInstance3D] = []
var verge: Array[MeshInstance3D] = []
var street: Array[MeshInstance3D] = []
var blockers: Array[Transform3D] = []
var targets: Array[MeshInstance3D] = []
var bounds: Array[AABB] = []
var last_eye := Vector3.INF
var hidden_targets := PackedByteArray()
var cull_batch := 0
const BATCHES := 5

var web := OS.has_feature("web")

func configure(track: Node3D):
	var cells := {}
	for mesh: MeshInstance3D in track.find_children("*","MeshInstance3D",true,false):
		var id := String(mesh.name)
		if id.begins_with("Canopy_"):
			cells[id.trim_prefix("Canopy_")] = mesh
			mesh.visibility_range_end = TREE_SWITCH
			mesh.visibility_range_end_margin = 5
		elif id.begins_with("Verge_"):
			verge.append(mesh)
			mesh.visibility_range_end_margin = 8
			mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		elif id == "Basalt":
			# The vault is a single skin with inward-facing triangles.
			mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_DOUBLE_SIDED
			mesh.ignore_occlusion_culling = true
		elif id.begins_with("Sunset "):
			mesh.lod_bias = 0.7
		elif id.begins_with("Promenade ") or id.begins_with("Avenue "):
			street.append(mesh)
			mesh.visibility_range_end_margin = 10
			mesh.lod_bias = 0.6
		elif id in ["Granite","Meadow"] or id.begins_with("Alpine ridge "):
			mesh.lod_bias = 0.55
	for far_tree: MeshInstance3D in track.find_children("Distant_*","MeshInstance3D",true,false):
		var near_tree: MeshInstance3D = cells[far_tree.name.trim_prefix("Distant_")]
		far_tree.material_override = near_tree.material_override
		distant.append(far_tree)
		far_tree.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
		# A visibility parent handles the switch with hysteresis even when
		# the two bounds differ. The parent is the lower-detail mesh.
		far_tree.visibility_range_begin_margin = 5
		far_tree.visibility_range_end_margin = 12
		near_tree.visibility_range_end = 0
		near_tree.visibility_parent = near_tree.get_path_to(far_tree)
	set_flythrough(false)
	_occluders(track)
	if web:
		for mesh: MeshInstance3D in track.find_children("*","MeshInstance3D",true,false):
			var box := mesh.global_transform * mesh.get_aabb()
			if not mesh.ignore_occlusion_culling and box.get_longest_axis_size() < 150:
				bounds.append(box)
				targets.append(mesh)
		hidden_targets.resize(targets.size())

func set_flythrough(enabled: bool):
	for tree in distant:
		tree.visibility_range_begin = 155.0 if enabled else TREE_SWITCH
		tree.visibility_range_end = 420.0 if enabled else 315.0
	for mesh in verge:
		mesh.visibility_range_end = 168.0 if enabled else 96.0
	for mesh in street:
		mesh.visibility_range_end = 310.0 if enabled else 165.0

func _box(track: Node3D, center: Vector3, direction: Vector3, size: Vector3):
	var frame := Transform3D(Basis.looking_at(direction),center)
	# Map points into a unit cube for the single-threaded WebGL template.
	blockers.append(frame.scaled_local(size).affine_inverse())
	if web: return
	var node := OccluderInstance3D.new()
	var shape := BoxOccluder3D.new()
	shape.size = size
	node.occluder = shape
	node.transform = frame
	track.add_child(node)

func _occluders(track):
	# Generated alongside the solid facades of Sunset Drive.
	var district: Array = JSON.parse_string(FileAccess.get_file_as_string("res://road/coast_boxes.json"))
	for entry in district:
		var vectors: Array[Vector3] = []
		for v in entry:
			vectors.append(Vector3(v[0],v[1],v[2]))
		_box(track,vectors[0],vectors[1].normalized(),vectors[2])
	# Interior volumes from RacersArt/boulevard.py. Keep the park gap open.
	for side in [-1,1]:
		var n := -1
		for i in range(678,947,18):
			n += 1
			if side == 1 and i > 800 and i < 886: continue
			var points := PackedVector3Array()
			for k in [i-9,i,i+9]:
				var right: Vector3 = (track._points[k+1]-track._points[k-1]).cross(Vector3.UP).normalized()
				points.append(track._points[k]+right*side*21)
			var width := minf(19,points[0].distance_to(points[2])*0.9)
			if width <= 8: continue
			var style: int = ((n*5+(7 if side>0 else 0))%16)%6
			var height: float = 5.0+3.3*float([3,7,2,4,3,2][style])
			var outward: Vector3 = (points[1]-track._points[i]).normalized()
			_box(track,points[1]+outward*6+Vector3.UP*(height-4)*0.5,outward,Vector3(width-1,height+3,11))
	# Short segments stay inside the stone shell around the curved vault.
	for i in range(447,503,5):
		var p: Vector3 = track._points[i]
		var along: Vector3 = (track._points[i+1]-track._points[i-1]).slide(Vector3.UP).normalized()
		_box(track,p+Vector3.UP*14,along,Vector3(14,5,5))
		for side in [-1,1]:
			_box(track,p+along.cross(Vector3.UP)*side*12.6+Vector3.UP*3,along,Vector3(2,8,4))

const UNIT := AABB(Vector3.ONE * -0.5,Vector3.ONE)

static func blocked(box: AABB, inverse: Transform3D, eye: Vector3) -> bool:
	# A convex blocker's shadow is convex. Require all eight corners behind
	# the same solid, never just a center hit or a union of different walls.
	var origin := inverse * eye
	if UNIT.has_point(origin): return false
	if UNIT.intersects_segment(origin,inverse*box.get_center()) == null: return false
	for i in 8:
		if UNIT.intersects_segment(origin,inverse*box.get_endpoint(i)) == null:
			return false
	return true

func cull(eye: Vector3):
	if targets.is_empty() or eye.distance_squared_to(last_eye) < 0.09: return
	last_eye = eye
	# Limit CPU cost to the two largest nearby blockers in angular terms.
	var best := -1
	var second := -1
	var first_dist := 10.0
	var second_dist := 10.0
	for i in blockers.size():
		var dist := (blockers[i]*eye).length_squared()
		if dist < first_dist:
			second = best
			second_dist = first_dist
			best = i
			first_dist = dist
		elif dist < second_dist:
			second = i
			second_dist = dist
	# Recheck anything hidden on every move, especially at the tunnel exits.
	# Stagger new hides so a portal transition cannot trigger a scene-wide
	# set of shadow mode changes on a single frame.
	cull_batch = (cull_batch+1)%BATCHES
	for i in targets.size():
		if not hidden_targets[i] and (best < 0 or i%BATCHES != cull_batch): continue
		var hidden := best >= 0 and blocked(bounds[i],blockers[best],eye)
		if not hidden and second >= 0: hidden = blocked(bounds[i],blockers[second],eye)
		if hidden_targets[i] == int(hidden): continue
		hidden_targets[i] = int(hidden)
		# Occlusion from the camera does not mean occlusion from the sun.
		var mesh := targets[i]
		if mesh.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_OFF:
			mesh.visible = not hidden
		else:
			mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY if hidden else GeometryInstance3D.SHADOW_CASTING_SETTING_ON
