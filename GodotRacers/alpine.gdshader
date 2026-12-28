shader_type spatial;
render_mode unshaded, fog_disabled, cull_disabled;

// The relief atlas already contains shadows from neighbouring ridges.
uniform sampler2D summits : source_color, filter_linear_mipmap;
varying float altitude;

void vertex() {
    altitude = (MODEL_MATRIX * vec4(VERTEX, 1.0)).y;
}

void fragment() {
    vec3 surface = pow(texture(summits, UV).rgb, vec3(0.45)) * 1.32;
    float haze = mix(0.59, 0.29, smoothstep(25.0, 164.0, altitude));
    haze *= smoothstep(0.0, 460.0, length(VERTEX));
    vec3 air = vec3(0.44, 0.64, 0.93);
    if (OUTPUT_IS_SRGB) {
        air = vec3(0.69, 0.82, 0.98);
    }
    ALBEDO = mix(surface, air, haze);
}
