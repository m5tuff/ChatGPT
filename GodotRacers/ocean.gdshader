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
	// Broken sun glints gather along a broad path across the bay.
	float shimmer = texture(ripples,p*vec2(.085,.35)+vec2(.03,-.05)*TIME).r;
	vec2 look = (p-CAMERA_POSITION_WORLD.xz)/max(.01,length(p-CAMERA_POSITION_WORLD.xz));
	float sun_path = pow(max(dot(look,vec2(.56,.828)),0.),12.);
	float crest = wave*.42 + shimmer*.76;
	float glitter = smoothstep(.525,.758,crest)*(.18+sun_path*.97);
	float flecks = smoothstep(.677,.74,crest)*(.85+sun_path*1.6);
	glitter *= 1.-smoothstep(100.,310.,length(VERTEX));
	float haze = smoothstep(110.,610.,length(VERTEX));
	vec3 sea = mix(vec3(.087,.366,.652),vec3(.02,.756,.84),shallows);
	sea += wave*vec3(.043,.085,.077)*(1.-smoothstep(80.,290.,length(VERTEX)));
	// Project the tower onto the choppy surface without a second camera.
	float along = -dot(delta,look);
	float side = abs(dot(delta,vec2(look.y,-look.x))+wave*8.0);
	float height = along*max(0.,CAMERA_POSITION_WORLD.y+3.)/max(.05,length(p-CAMERA_POSITION_WORLD.xz));
	float tower = (1.-smoothstep(3.,6.,side+height*.056))*smoothstep(2.,6.,height)*(1.-smoothstep(32.,40.,height));
	vec3 stripe = mix(vec3(.81,.8,.77),vec3(.76,.19,.18),smoothstep(.0,.45,sin((height-9.+wave*9.)*.7854)));
	sea = mix(sea,stripe,tower*.38);
	// A broad band of aerated teal water breaks up the shoreline.
	sea = mix(sea,vec3(.28,.84,.89),.37*(1.-smoothstep(.5,11.,abs(edge+wave*8.))));
	sea = mix(sea, vec3(.91,.99,1.), clamp(foam*1.37+glitter*.73,0.,1.));
	sea += vec3(1.,.98,.83)*flecks*.62*(1.-smoothstep(78.,200.,length(VERTEX)));
	float horizon = smoothstep(45.,265.,length(VERTEX));
	sea = mix(sea,vec3(.245,.532,.805)+wave*.04,horizon*.58);
	sea = mix(sea,vec3(.48,.68,.866),haze);
	if (!OUTPUT_IS_SRGB) { sea = pow(max(sea,vec3(0.)),vec3(2.2)); }
	ALBEDO = sea*.52;
	EMISSION = sea*.66;
	ROUGHNESS = .43;
	NORMAL_MAP = vec3(.5+.18*(a-.5),.5+.23*(b-.5),1.);
}
