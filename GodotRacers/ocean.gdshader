shader_type spatial;
render_mode fog_disabled, diffuse_lambert, specular_disabled;
uniform sampler2D ripples : repeat_enable, filter_linear_mipmap;
varying vec2 p;
void vertex() {
	p = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xz;
}
void fragment() {
	vec2 uv = p*vec2(.067,.026);
	float a = texture(ripples,uv+TIME*vec2(.017,.014)).r;
	float b = texture(ripples,uv.yx*1.77-TIME*vec2(.013,.029)).r;
	float wave = a + b - 1.0;
	vec2 delta = p-vec2(160.,215.);
	float radius = length(delta);
	float edge = radius-17.5+2.3*sin(atan(delta.y,delta.x)*7.)+wave*4.;
	float shallows = 1.-smoothstep(0.,27.,min(edge,abs(p.y-182.)+abs(p.x-123.)*.22));
	float foam = (1.-smoothstep(0.,3.8,abs(edge)))*smoothstep(-.45,-.04,wave);
	foam += (1.-smoothstep(.0,.48,abs(edge-4.0+sin(TIME))))*.55;
	// Broken bands of surf wash over the outer rocks.
	float swell = sin(edge*2.35+TIME*1.8+b*5.0);
	foam += (1.-smoothstep(1.0,6.7,abs(edge-2.0)))*smoothstep(.15,.88,swell)*.82;
	float glitter = smoothstep(.41,.64,wave)*(1.-smoothstep(80.,225.,length(VERTEX)));
	float haze = smoothstep(90.,530.,length(VERTEX));
	vec3 sea = mix(vec3(.055,.36,.61),vec3(.015,.81,.82),shallows);
	sea += wave*vec3(.08,.14,.12);
	sea = mix(sea, vec3(.91,.99,1.), clamp(foam+glitter,0.,1.));
	sea = mix(sea,vec3(.47,.68,.86),haze);
	if (!OUTPUT_IS_SRGB) { sea = pow(max(sea,vec3(0.)),vec3(2.2)); }
	ALBEDO = sea*.52;
	EMISSION = sea*.66;
	ROUGHNESS = .43;
	NORMAL_MAP = vec3(.5+.18*(a-.5),.5+.23*(b-.5),1.);
}
