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
    // Keep the nearest slopes distinct and fade successive mountain layers into the sky.
    float distance_m = length(VERTEX);
    float haze = mix(0.70, 0.45, smoothstep(25.0, 164.0, altitude));
    haze *= smoothstep(0.0, 405.0, distance_m);
    haze += 0.14 * smoothstep(350.0, 590.0, distance_m);
    vec3 air = vec3(0.44, 0.64, 0.93);
    if (OUTPUT_IS_SRGB) {
        air = vec3(0.69, 0.82, 0.98);
    }
    ALBEDO = mix(surface, air, haze);
}
