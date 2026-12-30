shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled;

// Taper to zero at each fitting. This also works without HDR bloom on WebGL.
void fragment() {
    vec2 p = UV * 2.0 - 1.0;
    float weight = max(0.0, 1.0 - dot(p, p));
    ALBEDO = vec3(1.0, 0.32, 0.06);
    ALPHA = 0.48 * weight * weight;
}
