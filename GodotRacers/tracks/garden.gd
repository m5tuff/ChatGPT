extends RefCounted
## Assemble pre-batched masonry and spatially grouped garden ornaments.
const FAR := ["Orobie","Orchards","Farm","Bell"]
const CUTOUT := ["Roses","Branches"]

static func assemble(track, model:Node3D, layout: Dictionary):
	for p in layout.anchors:
		track.anchors.append(Vector3(p[0],p[1],p[2]))
	for part: MeshInstance3D in model.get_children():
		var key := str(part.name)
		if key in ["Promenade","RetainingWall"]:
			var paving := ShaderMaterial.new()
			paving.shader = preload("res://tracks/promenade.gdshader")
			paving.set_shader_parameter("stone",preload("res://mountain_Granite.png"))
			paving.set_shader_parameter("wall",key == "RetainingWall")
			part.material_override = paving
		if key in ["Estate","Orchards","Orobie"]:
			var ground := ShaderMaterial.new()
			ground.shader = preload("res://tracks/garden.gdshader")
			ground.set_shader_parameter("lawn",preload("res://mountain_Meadow.png"))
			ground.set_shader_parameter("rock",preload("res://mountain_Granite.png"))
			ground.set_shader_parameter("pasture",key=="Orchards")
			ground.set_shader_parameter("summits",key=="Orobie")
			part.material_override = ground
		if key in FAR or key in ["Estate","Poplar"]:
			part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		if not layout.garden.has(key): continue
		if key in CUTOUT:
			var foliage := ShaderMaterial.new()
			foliage.shader = preload("res://canopy.gdshader")
			foliage.set_shader_parameter("boughs",preload("res://island_boughs.png"))
			foliage.set_shader_parameter("wind_strength",.045)
			part.mesh.surface_set_material(0,foliage)
		var cells := {}
		var small := key in ["Roses","Lantern","Topiary","Boxwood","Branches"]
		for a in layout.garden[key]:
			var p := Vector3(a[0],a[1],a[2])
			var axis := Basis(Vector3(a[3],a[4],a[5]),Vector3(a[6],a[7],a[8]),Vector3(a[9],a[10],a[11]))
			var cell := Vector2i((Vector2(p.x,p.z)/(90. if small else 160.)).floor())
			if not cells.has(cell): cells[cell]=[]
			cells[cell].append(Transform3D(axis,p))
		for cell in cells:
			var group := MultiMeshInstance3D.new()
			var batch := MultiMesh.new()
			batch.transform_format = MultiMesh.TRANSFORM_3D
			batch.mesh = part.mesh
			batch.instance_count = cells[cell].size()
			for i in batch.instance_count: batch.set_instance_transform(i,cells[cell][i])
			if key in CUTOUT or key in ["Topiary","Boxwood","Laurel","Poplar","Cypress"]:
				group.add_to_group("garden_plants")
			group.multimesh=batch
			group.cast_shadow=part.cast_shadow
			if small: group.visibility_range_end = 210.
			if key == "Cypress" and cells[cell][0].origin.distance_to(Vector3(110,0,20))>275:
				group.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			model.add_child(group)
		part.free()
