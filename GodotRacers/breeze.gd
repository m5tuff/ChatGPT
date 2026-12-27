extends CPUParticles3D
## Folded leaf blades tumble in world space as the kart passes.
func _ready():
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	var stem := Vector3(-0.15, -0.035, 0)
	var tip := Vector3(0.13, 0.035, 0)
	var vein := Vector3(0, 0.035, 0)
	for side in [-1, 1]:
		var edge := Vector3(-0.02, side * 0.055, side * 0.056)
		for point in [stem, vein, edge, edge, vein, tip]:
			surface.set_color(Color.WHITE if point == vein else Color("cdc29f"))
			surface.add_vertex(point)
	surface.generate_normals()
	mesh = surface.commit()
	var leaf := StandardMaterial3D.new()
	leaf.vertex_color_use_as_albedo = true
	leaf.cull_mode = BaseMaterial3D.CULL_DISABLED
	leaf.roughness = 0.82
	mesh.surface_set_material(0, leaf)
	color_initial_ramp = Gradient.new()
	color_initial_ramp.colors = PackedColorArray([Color("be4218"), Color("ffaf24"), Color("9bca39"), Color("429045")])
	amount = 80
	lifetime = 3.2
	preprocess = 2.8
	local_coords = false
	emission_shape = EMISSION_SHAPE_BOX
	emission_box_extents = Vector3(8, 2.2, 9)
	direction = Vector3(1, 0, 0.27)
	spread = 27
	gravity = Vector3(0, -0.75, 0)
	initial_velocity_min = 1.4
	initial_velocity_max = 3.5
	angle_max = 360
	angular_velocity_min = -235
	angular_velocity_max = 235
	scale_amount_min = 0.44
	scale_amount_max = 1.15
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
