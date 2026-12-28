shader_type spatial;
render_mode unshaded, cull_disabled;
uniform sampler2D irradiance : filter_linear, repeat_disable;
varying vec3 world;
void vertex() {
    world = (MODEL_MATRIX * vec4(VERTEX,1.)).xyz;
}
void fragment() {
    vec2 uv = (world.xz + vec2(6.,15.))/vec2(27.,36.);
    vec3 encoded = texture(irradiance,uv).rgb;
    vec3 energy = encoded*encoded*3.;
    float fleck = fract(52.982 * fract(dot(floor(world.xz*210.),vec2(.06711,.00584))));
    float weave = mix(.91,1.09,fleck);
    vec3 carpet = vec3(.128,.235,.136)*energy*weave;
    ALBEDO = OUTPUT_IS_SRGB ? pow(carpet,vec3(.4545)) : carpet;
}
