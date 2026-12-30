shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;

// The four imported karts share one opaque WebGL program. The rivals use
// packed metallic/roughness maps. The robot uses a separate baked AO atlas.
uniform sampler2D base_map : source_color, hint_default_white;
uniform sampler2D surface_map : hint_default_white;
uniform sampler2D relief : hint_normal;
uniform sampler2D occlusion : hint_default_white;
uniform sampler2D lights : source_color, hint_default_white;
uniform vec4 tint : source_color;
uniform vec4 glow : source_color;
uniform float intensity;
uniform float metal;
uniform float roughness_level;
uniform float specular_level;
uniform float coat;
uniform float relief_strength;
uniform bool packed_surface;
uniform bool secondary_uv;
uniform bool baked;

void fragment() {
    ALBEDO = tint.rgb * texture(base_map, UV).rgb;
    vec2 factors = packed_surface ? texture(surface_map, UV).bg : vec2(1.0);
    METALLIC = metal * factors.x;
    ROUGHNESS = roughness_level * factors.y;
    SPECULAR = specular_level;
    CLEARCOAT = coat;
    CLEARCOAT_ROUGHNESS = 0.24;
    NORMAL_MAP = relief_strength > 0.0 ? texture(relief, UV).rgb : vec3(0.5, 0.5, 1.0);
    NORMAL_MAP_DEPTH = relief_strength;
    AO = baked ? texture(occlusion, secondary_uv ? UV2 : UV).r : 1.0;
    AO_LIGHT_AFFECT = 0.43;
    EMISSION = intensity > 0.0 ? glow.rgb * texture(lights, UV).rgb * intensity : vec3(0.0);
}
