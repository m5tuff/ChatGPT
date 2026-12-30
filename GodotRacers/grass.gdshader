shader_type spatial;

// World-space strand slopes and cavity shading share a single texture.
uniform sampler2D ground_texture : source_color, hint_default_white, filter_linear_mipmap, repeat_enable;
uniform sampler2D strands : filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec3 tint : source_color = vec3(1.0);
uniform float roughness = 0.9;
uniform float height_m = 0.34;
uniform float fade_end = 24.0;
uniform bool shoulder = false;
varying vec3 world;

void vertex() {
    world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
    vec3 base = texture(ground_texture,UV).rgb * tint * COLOR.rgb;
    vec3 n = (INV_VIEW_MATRIX * vec4(NORMAL,0.0)).xyz;
    float dist = length(VERTEX);
    // Slope and pigment masks exclude steep faces, sand, gravel and trim.
    float grass = smoothstep(0.035,0.15,base.g - max(base.r,base.b));
    if (shoulder) grass = smoothstep(0.17,0.33,UV.x);
    grass *= smoothstep(0.65,0.9,n.y) * (1.0-smoothstep(fade_end*0.48,fade_end,dist));
    // Smaller strands on mown lawns. Derivatives stay outside the grass mask
    // so hardware mip selection also works along the edges of a patch.
    vec2 p = world.xz * (0.17 / height_m);
    vec2 dx = dFdx(p);
    vec2 dy = dFdy(p);
    if (grass > 0.002) {
        vec3 bump = textureGrad(strands, p, dx, dy).rgb;
        vec3 slope = vec3(bump.r-0.5, 0.0, bump.g-0.5);
        slope -= n * dot(n, slope);
        NORMAL = normalize(NORMAL + (mat3(VIEW_MATRIX)*slope) * (0.84*grass));
        base *= 1.0 - 0.15 * grass * (1.0-bump.b);
    }
    ALBEDO = base;
    ROUGHNESS = roughness;
}
