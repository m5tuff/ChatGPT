extends RefCounted

var cache := {}

# Only replace simple two-sided paint. Cutouts, foliage, roads and materials
# with independent maps keep their own shaders and sampling settings.
static func web_paint(src: Material) -> Material:
	var m := src as StandardMaterial3D
	if not m or m.cull_mode != BaseMaterial3D.CULL_DISABLED or m.transparency != BaseMaterial3D.TRANSPARENCY_DISABLED:
		return src
	if m.shading_mode != BaseMaterial3D.SHADING_MODE_PER_PIXEL or m.next_pass or m.render_priority != 0:
		return src
	if m.normal_enabled or m.ao_enabled or m.clearcoat_enabled or m.vertex_color_use_as_albedo or m.metallic_texture or m.roughness_texture:
		return src
	if m.emission_texture and m.emission_texture != m.albedo_texture:
		return src
	if m.uv1_scale != Vector3.ONE or m.uv1_offset != Vector3.ZERO or not m.texture_repeat or m.texture_filter != BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS:
		return src
	var paint := ShaderMaterial.new()
	paint.shader = preload("res://scenery_finish.gdshader")
	paint.set_shader_parameter("atlas", m.albedo_texture)
	paint.set_shader_parameter("tint", m.albedo_color)
	paint.set_shader_parameter("metal", m.metallic)
	paint.set_shader_parameter("roughness_level", m.roughness)
	paint.set_shader_parameter("specular_level", m.metallic_specular)
	paint.set_shader_parameter("glow", m.emission)
	paint.set_shader_parameter("intensity", m.emission_energy_multiplier if m.emission_enabled else 0.0)
	paint.set_shader_parameter("glow_from_atlas", m.emission_texture != null)
	paint.set_shader_parameter("multiply_glow", m.emission_operator == BaseMaterial3D.EMISSION_OP_MULTIPLY)
	return paint

func apply(mesh: MeshInstance3D):
	if mesh.material_override:
		var material := shared(mesh.material_override)
		if material != mesh.material_override: mesh.material_override = material
	elif mesh.mesh:
		for i in mesh.mesh.get_surface_count():
			var src := mesh.get_active_material(i)
			var dst := shared(src)
			if dst != src: mesh.set_surface_override_material(i, dst)

func shared(src: Material) -> Material:
	if not src is StandardMaterial3D: return src
	if not cache.has(src): cache[src] = web_paint(src)
	return cache[src]
