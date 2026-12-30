shader_type spatial;

// Both maps store world-space slopes in RG and cavity shading in B.
uniform sampler2D ground_texture : source_color, hint_default_white, filter_linear_mipmap, repeat_enable;
uniform sampler2D strands : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D cells : filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec3 tint : source_color = vec3(1.0);
uniform float roughness = 0.9;
uniform float height_m = 0.34;
uniform bool shoulder = false;
varying vec3 world;

void vertex() {
    world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
    vec3 base = texture(ground_texture,UV).rgb * tint * COLOR.rgb;
    vec3 n = (INV_VIEW_MATRIX * vec4(NORMAL,0.0)).xyz;
    // Slope and pigment masks exclude steep faces, sand, gravel and trim.
    float grass = smoothstep(0.035,0.15,base.g - max(base.r,base.b));
    if (shoulder) grass = smoothstep(0.17,0.33,UV.x);
    grass *= smoothstep(0.65,0.9,n.y);
    // Scale each layer from its original world-space repeat. Mown lawns
    // retain half the repeat distance of the forest shoulders.
    float strand_scale = 0.17 / (2.0 * height_m);
    float cell_scale = 0.10 / (4.0 * height_m);
    vec2 dx = dFdx(world.xz);
    vec2 dy = dFdy(world.xz);
    if (grass > 0.002) {
        vec3 fine = textureGrad(strands, world.xz*strand_scale, dx*strand_scale, dy*strand_scale).rgb;
        vec3 broad = textureGrad(cells, world.xz*cell_scale, dx*cell_scale, dy*cell_scale).rgb;
        vec2 relief = (broad.rg-0.5) + (fine.rg-0.5)*0.66;
        // Half-size detail adds slope only, preserving the original cavity shading.
        float fine_detail = strand_scale * 2.0;
        float broad_detail = cell_scale * 2.0;
        vec2 small_strands = textureGrad(strands, world.xz*fine_detail, dx*fine_detail, dy*fine_detail).rg;
        vec2 small_cells = textureGrad(cells, world.xz*broad_detail, dx*broad_detail, dy*broad_detail).rg;
        relief += 0.5 * ((small_cells-0.5) + (small_strands-0.5)*0.66);
        vec3 slope = vec3(relief.x, 0.0, relief.y);
        slope -= n * dot(n, slope);
        NORMAL = normalize(NORMAL + (mat3(VIEW_MATRIX)*slope) * (3.30*grass));
        base *= 1.0 - 0.32 * grass * (1.0 - mix(broad.b, fine.b, 0.35));
    }
    ALBEDO = base;
    ROUGHNESS = mix(roughness, 1.0, 0.5 * grass);
    SPECULAR = mix(0.5, 0.34, grass);
}
