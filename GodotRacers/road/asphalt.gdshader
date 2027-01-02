shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;

uniform sampler2D aggregate : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D grain : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D indirect : filter_linear, repeat_disable;
uniform bool baked_bounce;
uniform bool baked_lamps;

void fragment() {
    // The exported strip wraps its albedo 150 times per lap. The light atlas
    // spans the full circuit, including the tunnel portals and tree cover.
    vec2 sample_uv = vec2((UV.x*24.0+0.5)/25.0, (1.0-UV.y)/150.0);
    vec3 lighting = texture(indirect,sample_uv).rgb;
    vec3 base = texture(aggregate,UV).rgb;
    float fleck = texture(grain,UV*3.1).r - 0.5;
    float rubber = 1.0-smoothstep(0.038,0.12,abs(abs(UV.x-0.5)-0.25));
    ALBEDO = base * vec3(1.08,1.047,1.07) * (1.0 + 0.21*fleck);
    NORMAL_MAP = texture(grain,UV).rgb;
    NORMAL_MAP_DEPTH = 0.56;
    ROUGHNESS = clamp(0.72 - rubber*0.17 + fleck*0.5, 0.44, 0.91);
    SPECULAR = 0.35;
    AO = mix(0.28,1.0,lighting.r);
    AO_LIGHT_AFFECT = 0.12;
    // Soft reflected skylight on shaded asphalt, excluding the enclosed vault.
    float daylight = smoothstep(25.,34.,abs(sample_uv.y*1800.-474.));
    float grazing = pow(1.-clamp(dot(NORMAL,VIEW),0.,1.),3.);
    EMISSION = base*vec3(.17,.18,.24)*daylight*(1.+grazing*1.6);
    // Web uses the same five pools along the strip as the desktop omnis.
    // Avoid a light loop over every mesh whose bounds touch the tunnel.
    if (baked_lamps) {
        float along = sample_uv.y * 1800.0;
        float lamp = clamp(round((along - 447.0) / 14.0), 0.0, 4.0);
        vec2 delta = vec2((UV.x - 0.5) * 14.0, (along - 447.0 - lamp * 14.0) * 1.12);
        EMISSION += base * vec3(0.48,0.31,0.15) * (1.0 - smoothstep(0.0,92.0,dot(delta,delta)));
    }
    if (baked_bounce) {
        EMISSION += base*vec3(lighting.g,lighting.b,lighting.b*0.61)*1.95;
    }
}
