shader_type spatial;
render_mode cull_disabled;

uniform sampler2D granite : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D grass : source_color, filter_linear_mipmap, repeat_enable;
varying vec3 world;

void vertex() {
    world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
    vec3 n = abs((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz);
    vec3 blend = n*n*n;
    blend /= max(dot(blend,vec3(1.0)),0.001);
    vec3 p = world*vec3(0.071, 0.094, 0.071);
    vec3 stone = texture(granite,p.zy).rgb*blend.x +
                 texture(granite,p.xz).rgb*blend.y +
                 texture(granite,p.xy).rgb*blend.z;
    vec3 detail = texture(granite,(p.xy+p.zy)*2.65).rgb;
    float grain = detail.g - (OUTPUT_IS_SRGB ? 0.46 : 0.18);
    float lichen = smoothstep(0.75,0.98,n.y + grain*1.35);
    vec3 moss = texture(grass,world.xz*.19).rgb;
    ALBEDO = mix(stone*(0.93 + grain*1.65),moss*0.88,lichen);
    ROUGHNESS = 0.91;
}
