extends RefCounted
## Detail the reef octopus in course coordinates. Combine all of the features
## in one surface so the little highlights don't each need their own draw.
var _surface := SurfaceTool.new()
var _count := 0

func setup(track: Node3D, model: Node3D):
	var coral := StandardMaterial3D.new()
	coral.albedo_color = Color("ff583e")
	coral.emission_enabled = true
	coral.emission = Color("ff4432")
	coral.emission_energy_multiplier = 0.32
	coral.roughness = 0.46
	for part in model.find_children("octopus*", "MeshInstance3D", true, false):
		part.material_override = coral

	_surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	var white := Color("fff9e6")
	var ink := Color("101431")
	for side in [-1,1]:
		var eye := Vector3(-210.7+side*3.55,-21.5-side*0.68,161.38)
		var pupil := eye+Vector3(-side*0.21,0.06,-1.05)
		_oval(eye,Vector3(2.18,2.38,1.57),white)
		_oval(pupil,Vector3(1.48,1.77,0.78),ink)
		_oval(pupil+Vector3(0.39,0.67,-0.69),Vector3.ONE*0.41,Color.WHITE)
		_oval(pupil+Vector3(-0.54,-0.48,-0.69),Vector3.ONE*0.18,Color("98eeff"))
		for i in 3:
			var spot := eye+Vector3((1.65+i*0.68)*side,-2.67+0.40*i,0.56+i*0.34)
			_oval(spot,Vector3.ONE*(0.37-i*0.07),Color("ffbb84"))

	var mouth := Vector3(-211.25,-24.14,161.06)
	var rim := TorusMesh.new()
	rim.inner_radius = 0.64
	rim.outer_radius = 1.49
	rim.rings = 32
	rim.ring_segments = 12
	_part(rim,Transform3D(Basis(Vector3.RIGHT,PI/2),mouth),Color("ff9972"))
	_oval(mouth,Vector3(0.84,0.84,0.17),Color("581d34"))
	var face := MeshInstance3D.new()
	face.name = "ReefOctopusFace"
	face.mesh = _surface.commit()
	var enamel := StandardMaterial3D.new()
	enamel.vertex_color_use_as_albedo = true
	enamel.vertex_color_is_srgb = true
	enamel.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	face.material_override = enamel
	face.visibility_range_end = 105
	face.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	track.add_child(face)

func _oval(center: Vector3, radii: Vector3, color: Color):
	var sphere := SphereMesh.new()
	sphere.radial_segments = 20
	sphere.rings = 12
	_part(sphere,Transform3D(Basis.from_scale(radii*2),center),color)

func _part(mesh: PrimitiveMesh, placement: Transform3D, color: Color):
	var data := mesh.get_mesh_arrays()
	var start := _count
	_count += data[Mesh.ARRAY_VERTEX].size()
	# Bake a soft upper highlight into the colors for the shaded side of the wreck.
	var normals: Basis = placement.basis.inverse().transposed()
	for i in data[Mesh.ARRAY_VERTEX].size():
		var normal: Vector3 = (normals * data[Mesh.ARRAY_NORMAL][i]).normalized()
		var value := 0.78+0.26*normal.dot(Vector3(0.35,0.82,-0.45))
		_surface.set_color(Color(color.r*value,color.g*value,color.b*value))
		_surface.add_vertex(placement*data[Mesh.ARRAY_VERTEX][i])
	for index in data[Mesh.ARRAY_INDEX]:
		_surface.add_index(start+index)
