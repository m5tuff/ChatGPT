shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_disabled;

uniform bool bay = false;
uniform bool has_bark = true;
uniform float wind_strength : hint_range(0.0, 0.3) = 0.075;
uniform float wind_pattern_scale : hint_range(0.05, 2.0) = 0.25;
uniform sampler2D boughs : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
varying vec3 crown_normal;

void vertex() {
    // Each spray runs from bottom to top in one tile of the 4x4 atlas.
    // Pin the stem and the separate bark row. Spruces use a whole texture.
    float tip = has_bark ? (1.0 - fract(4.0 * UV.y)) * (1.0 - step(0.75, UV.y)) : 1.0 - UV.y;
    float bend = smoothstep(0.01, 0.99, tip);
    // Constant across each alpha card, including both sides and all its rows.
    // The model offset decorrelates copies of the same tree in Gravity Lab.
    vec2 phase = COLOR.rg * TAU + MODEL_MATRIX[3].xz / wind_pattern_scale;
    float sway = sin(phase.x - TIME * 1.35);
    float flutter = sin(phase.y - TIME * 2.45);
    float motion = (sway + 0.32 * flutter) * bend * wind_strength;
    VERTEX += transpose(mat3(MODEL_MATRIX)) * vec3(motion, 0.26 * motion, 0.27 * motion);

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
    ALBEDO = leaf.rgb * mix(vec3(1.0), mix(bay ? vec3(.64,.72,.83) : vec3(.56,.68,.71),bay ? vec3(.97,.95,.77) : vec3(1.01,.93,.74),sky),foliage);
    ROUGHNESS = 0.94;
    ALPHA = leaf.a;
    ALPHA_SCISSOR_THRESHOLD = 0.39;
}

void light() {
    float cosine = dot(NORMAL, LIGHT);
    float wrap = (!has_bark || UV.y < 0.75) ? (bay ? .34 : .28) : 0.0;
    float diffuse = max(0.0, (cosine + wrap) / (1.0 + wrap));
    // Warm translucency on backlit leaves, while bark stays opaque.
    float transmitted = wrap * pow(max(dot(-LIGHT, VIEW), 0.0), 4.0);
    DIFFUSE_LIGHT += LIGHT_COLOR * ATTENUATION * transmitted * vec3(1.0, 0.85, 0.44) / PI;
    DIFFUSE_LIGHT += LIGHT_COLOR * ATTENUATION * diffuse / PI;
}
