shader_type spatial;
uniform sampler2D panorama : source_color, filter_linear_mipmap;
uniform sampler2D shops : source_color, filter_linear_mipmap_anisotropic;

void fragment() {
    vec3 surface = texture(shops, UV).rgb;
    // The bottom strip of the atlas holds glass. The top right holds lit shops.
    float lobby = step(.75, UV.x) * (1.0-step(.125, UV.y));
    float glass = max(lobby, step(.75, UV.y));
    float rim = pow(1.0-clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0);
    vec3 ray = (INV_VIEW_MATRIX*vec4(reflect(-VIEW,NORMAL),0.)).xyz;
    vec3 reflection=texture(panorama, vec2(atan(ray.z,ray.x)/TAU,.92-.39*abs(ray.y))).rgb;
    ALBEDO = mix(surface,surface*.8+.28*reflection,glass);
    ROUGHNESS = mix(.78, .23, glass);
    SPECULAR = mix(.32, .62, glass);
    EMISSION = surface * (vec3(.11,.15,.22)*glass + vec3(1.38,.83,.44)*lobby)
             + vec3(.12,.2,.29)*rim*glass;
}
