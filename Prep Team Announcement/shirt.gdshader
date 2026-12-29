shader_type spatial;
render_mode cull_disabled;
uniform sampler2D uniform_map : source_color, filter_linear_mipmap;
uniform sampler2D detail : hint_normal, filter_linear_mipmap;
uniform vec3 dye : source_color;
void fragment() {
    vec3 fabric = texture(uniform_map, UV).rgb;
    // Red channel marks the torso and sleeves in bind space. Keep warm skin,
    // the navy tie and the lanyard intact within that region.
    float pale = smoothstep(.19,.42,fabric.b) * smoothstep(.53,.72,fabric.b/max(fabric.r,.001));
    ALBEDO = fabric * mix(vec3(1.),dye,pale * COLOR.r);
    NORMAL_MAP = texture(detail,UV).rgb;
    ROUGHNESS = .49;
}
