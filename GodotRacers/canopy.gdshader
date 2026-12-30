shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_disabled;

uniform bool has_bark = true;
uniform sampler2D boughs : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
varying vec3 crown_normal;

void vertex() {
    // Radial normals are baked per tree before the forest is spatially batched.
    crown_normal = MODELVIEW_NORMAL_MATRIX * NORMAL;
}

void fragment() {
    vec4 leaf = texture(boughs, UV);
    // Atlas bottom row is bark. Allow light through the leaves only.
    float foliage = has_bark ? 1.0 - step(0.75, UV.y) : 1.0;
    vec3 n = normalize(crown_normal);
    float sky = clamp((INV_VIEW_MATRIX * vec4(n, 0.0)).y * 0.5 + 0.5, 0.0, 1.0);
    // Both sides of a spray belong to the same rounded volume.
    NORMAL = n;
    ALBEDO = leaf.rgb * mix(vec3(1.0), mix(vec3(0.56,0.68,0.71),vec3(1.01,0.93,0.74),sky),foliage);
    ROUGHNESS = 0.94;
    ALPHA = leaf.a;
    ALPHA_SCISSOR_THRESHOLD = 0.39;
}

void light() {
    float cosine = dot(NORMAL, LIGHT);
    float wrap = (!has_bark || UV.y < 0.75) ? 0.28 : 0.0;
    float diffuse = max(0.0, (cosine + wrap) / (1.0 + wrap));
    // Warm translucency on backlit leaves, while bark stays opaque.
    float transmitted = wrap * pow(max(dot(-LIGHT, VIEW), 0.0), 4.0);
    DIFFUSE_LIGHT += LIGHT_COLOR * ATTENUATION * transmitted * vec3(1.0, 0.85, 0.44) / PI;
    DIFFUSE_LIGHT += LIGHT_COLOR * ATTENUATION * diffuse / PI;
}
