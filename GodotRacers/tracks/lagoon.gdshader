shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never;
uniform sampler2D ripples : repeat_enable, filter_linear_mipmap;
varying vec3 world;
void vertex() { world = (MODEL_MATRIX * vec4(VERTEX, 1.)).xyz; }
void fragment(){
	vec2 uv = world.xz * 0.045;
	float wave = texture(ripples,uv+vec2(TIME*.019,TIME*.033)).r;
	float chop = texture(ripples,uv.yx*2.7-vec2(TIME*.044,TIME*.061)).g;
	float far = smoothstep(5.,105.,length(VERTEX));
	float gleam = pow(1.-abs(dot(VIEW,NORMAL)),3.);
	vec3 water = mix(vec3(.035,.76,.81),vec3(.07,.41,.76),far);
	water += vec3(.24,.28,.22)*gleam + (wave+chop-1.)*.095;
	water += vec3(.6,.76,.85)*smoothstep(1.43,1.77,wave+chop);
	if (!FRONT_FACING) water = mix(water, vec3(.32,.96,1.), .38);
	if (!OUTPUT_IS_SRGB) water = pow(max(water,vec3(0.)),vec3(2.2));
	ALBEDO = water;
	ALPHA = mix(.27,.96,far) + .17*gleam;
}
