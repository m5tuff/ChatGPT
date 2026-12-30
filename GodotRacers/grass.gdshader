shader_type spatial;

// Shade the original opaque terrain. The two sets of grass rows only exist
// in the fragment calculation, so a blade never needs vertices or a draw.
uniform sampler2D ground_texture : source_color, hint_default_white, filter_linear_mipmap, repeat_enable;
uniform sampler2D tufts : source_color, filter_linear_mipmap, repeat_disable;
uniform vec3 tint : source_color = vec3(1.0);
uniform float roughness = 0.9;
uniform float height_m = 0.34;
uniform float fade_end = 24.0;
uniform bool shoulder = false;
varying vec3 world;

void vertex() {
    world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

// Project the view ray from the ground up through the next two rows.
// A different phase per row breaks up the grid. Perpendicular rows keep
// the effect visible when looking straight down either axis of the road.
float blades(float shade, vec2 p, vec2 ray, float bend, float lod) {
    float dir = sign(ray.y);
    // At grazing angles keep the two rows nearest the tips, and soften
    // the transition as the back row leaves that window.
    float start = max(abs(ray.y)*0.90-2.0,0.0);
    float row = floor(p.y + dir*start) + step(0.0, dir);
    float gap = abs(row - p.y);
    float inv = 1.0 / max(0.001, abs(ray.y));
    for (int i = 0; i < 2; i++) {
        float h = gap * inv;
        if (h >= 1.0) break;
        float phase = fract(row * 0.618034);
        float x = (p.x + ray.x*h) * 1.04 + phase;
        float seed = fract(floor(x)*0.382 + phase*7.13);
        float t = h * (1.0 + 0.37*seed);
        // Existing meadow atlas, first two cells. Keep mip footprints
        // inside their gutters, including at the base of each tuft.
        float u = 0.5 + (fract(x)-0.5)*0.59 + bend*h*h;
        vec2 uv = vec2(u + step(0.7, seed), 0.96 - 0.97*min(t,0.90))*0.25;
        vec4 blade = textureLod(tufts, uv, lod);
        float weight = smoothstep(0.04,0.72,blade.a) * (1.0-smoothstep(0.79,0.90,t));
        weight *= smoothstep(0.0,0.19,gap-start);
        // Use the atlas for shape and tone only. Keep the terrain hue and baked shadows.
        float value = 0.69 + seed*0.04 + h*0.19 + blade.g*0.10;
        shade = mix(shade, min(value, 1.0), weight);
        gap += 1.0;
        row += dir;
    }
    return shade;
}

void fragment() {
    vec3 base = texture(ground_texture,UV).rgb * tint * COLOR.rgb;
    vec3 n = (INV_VIEW_MATRIX * vec4(NORMAL,0.0)).xyz;
    float dist = length(VERTEX);
    // Slope and pigment masks exclude steep faces, sand, gravel and trim.
    float grass = smoothstep(0.035,0.15,base.g - max(base.r,base.b));
    if (shoulder) grass = smoothstep(0.17,0.33,UV.x);
    grass *= smoothstep(0.65,0.9,n.y) * (1.0-smoothstep(fade_end*0.48,fade_end,dist));
    if (grass > 0.002) {
        vec3 eye = (INV_VIEW_MATRIX * vec4(VIEW,0.0)).xyz;
        vec2 travel = eye.xz * (height_m*n.y / max(dot(n,eye),0.24));
        mat2 turn = mat2(vec2(0.8,0.6),vec2(-0.6,0.8));
        vec2 p = turn * world.xz / 0.32;
        vec2 ray = turn * travel / 0.32;
        float wind = 0.075 * sin(dot(world.xz,vec2(0.8,1.2)) + TIME*2.3);
        float lod = clamp(log2(max(dist*395.0/VIEWPORT_SIZE.y,1.0)),0.0,3.8);
        float shade = blades(0.94, p, ray, wind, lod);
        shade = blades(shade, p.yx+0.37, ray.yx, wind*0.6, lod);
        base *= mix(1.0, shade, grass);
    }
    ALBEDO = base;
    ROUGHNESS = roughness;
}
