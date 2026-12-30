shader_type spatial;
varying vec2 position;
void vertex() {
    position = VERTEX.xz;
}
void fragment() {
    vec2 delta = abs(position) - vec2(.738, position.y < 0.0 ? .668 : .706);
    vec2 tire = vec2(max(abs(delta.x) - .136, 0.0), delta.y);
    float contact = exp(-dot(tire,tire)*84.0);
    float body = exp(-dot(position*vec2(1.44,1.1),position*vec2(1.44,1.1)));
    float fade = smoothstep(1.5, 12.0, length(position));
    ALBEDO = mix(vec3(.096,.124,.19),vec3(.039,.052,.095),fade) * (1.-.91*contact)*(1.-.8*body);
    ROUGHNESS = .65;
    SPECULAR = .08;
}
