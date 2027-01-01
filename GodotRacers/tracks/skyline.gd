extends RefCounted
## Skyline Circuit's palette, shared instance batches and moving landmarks.
# Values correspond to the finish uniform in skyline.gdshader.
const FINISHES := {
	"Crystal": 0, "Porcelain": 1, "Opal": 2, "Drive": 3,
	"Luminous": 4, "Lagoon": 5, "Aquarium": 6, "Fin": 7,
	"Rotor": 8, "Tang": 7, "Ferry": 9, "Beacon": 10,
	"Reef": 11, "Pennant": 1, "Bloom": 1, "Ray": 12,
	"Enamel": 13, "Ice": 14, "Diodes": 15, "Blossom": 16
}

static func assemble(model: Node3D, layout: Dictionary):
	for node: MeshInstance3D in model.get_children():
		var key := str(node.name)
		if key in ["Lagoon","Bubbles","Aquarium","Meadow","Fin","Tang","Reef","Bloom","Ray"]:
			node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var mat := ShaderMaterial.new()
		if key in FINISHES:
			mat.shader = preload("res://tracks/skyline.gdshader")
			mat.set_shader_parameter("finish",FINISHES[key])
			mat.set_shader_parameter("sky",preload("res://summer.jpg"))
			mat.set_shader_parameter("surface",preload("res://tracks/surf.png"))
		elif key == "GridHalo":
			node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			mat.shader = preload("res://road/grid_glow.gdshader")
		elif key == "Bubbles":
			mat.shader = preload("res://tracks/dew.gdshader")
		elif key in ["Foliage","Petals"]:
			mat.shader = preload("res://canopy.gdshader")
			mat.set_shader_parameter("boughs",preload("res://island_boughs.png"))
			mat.set_shader_parameter("wind_strength",.055)
		elif key == "Meadow":
			mat.shader = preload("res://tracks/garden.gdshader")
			mat.set_shader_parameter("lawn",preload("res://mountain_Meadow.png"))
			mat.set_shader_parameter("rock",preload("res://mountain_Granite.png"))
		else: mat = null
		if mat: node.mesh.surface_set_material(0,mat)
		if layout.has(key): batch_instances(model,node,layout[key])

static func batch_instances(model: Node3D,node: MeshInstance3D,rows: Array):
	var key := str(node.name)
	var foliage := key in ["Agave","Cactus","Crown","Trunk","Foliage","Petals","Bloom","Blossom"]
	var cells := {}
	for row in rows:
		var p := Vector3(row[0],row[1],row[2])
		var axis := Basis(Vector3(row[3],row[4],row[5]),Vector3(row[6],row[7],row[8]),Vector3(row[9],row[10],row[11]))
		var cell := Vector2i((Vector2(p.x,p.z)/85.).floor())
		if not cells.has(cell): cells[cell]=[]
		cells[cell].append(Transform3D(axis,p))
	for cell in cells:
		var group := MultiMeshInstance3D.new()
		var batch := MultiMesh.new()
		batch.transform_format = MultiMesh.TRANSFORM_3D
		batch.mesh = node.mesh
		batch.instance_count = cells[cell].size()
		for i in batch.instance_count: batch.set_instance_transform(i,cells[cell][i])
		group.multimesh=batch
		group.cast_shadow=node.cast_shadow
		if foliage: group.add_to_group("garden_plants")
		if key in ["Agave","Talus","Foliage","Petals","Bloom","Blossom","Reef"]: group.visibility_range_end = 178.
		if key == "Rotor": group.extra_cull_margin = 17
		if key in ["Fin","Tang","Ray"]: group.extra_cull_margin = 4
		if key == "Ferry": group.extra_cull_margin = 10
		model.add_child(group)
	node.free()
