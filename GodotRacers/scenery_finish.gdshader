shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;

// WebGL scenery uses one atlas lookup for both paint and illuminated signs.
uniform sampler2D atlas : source_color, hint_default_white;
uniform vec4 tint : source_color;
uniform vec4 glow : source_color;
uniform float metal;
uniform float roughness_level;
uniform float specular_level;
uniform float intensity;
uniform bool glow_from_atlas;
uniform bool multiply_glow;

void fragment() {
	vec3 texel = texture(atlas, UV).rgb;
	ALBEDO = tint.rgb * texel;
	METALLIC = metal;
	ROUGHNESS = roughness_level;
	SPECULAR = specular_level;
	vec3 light = glow.rgb;
	if (glow_from_atlas) {
		light = multiply_glow ? light * texel : light + texel;
	}
	EMISSION = light * intensity;
}
