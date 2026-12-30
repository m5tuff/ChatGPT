shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_back;
uniform float strength = 0.0;
varying vec2 local_xz;
void vertex() {
    local_xz = VERTEX.xz;
}
void fragment() {
    float r = length(local_xz);
    float edge = smoothstep(0.968,0.986,r);
    float fill = 1.0-smoothstep(strength,strength+0.02,r);
    ALBEDO = mix(vec3(0.04,0.72,0.63),vec3(0.55,1.0,0.87),edge);
    ALPHA = 0.13+0.68*edge+0.15*fill;
}
