shader_type spatial;
render_mode cull_disabled, diffuse_burley;
uniform sampler2D rock : source_color, repeat_enable, filter_linear_mipmap;
uniform sampler2D clouds : source_color, repeat_enable, filter_linear_mipmap;
uniform int finish = 0;
varying vec3 world;

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX,1.)).xyz;
}
void fragment() {
	vec3 base = COLOR.rgb;
	if (OUTPUT_IS_SRGB) base = pow(base,vec3(.62));
	if (!FRONT_FACING) NORMAL=-NORMAL;
	vec3 n=(INV_VIEW_MATRIX*vec4(NORMAL,0.)).xyz;
	float edge=pow(1.-clamp(dot(NORMAL,VIEW),0.,1.),3.);
	ROUGHNESS=.75;
	SPECULAR=.26;
	if (finish==1) {
		// Blend the two exposed faces of a cliff into the cap.
		vec3 weights=n*n;
		vec3 coord=world*vec3(.072,.11,.072);
		vec3 grit = texture(rock,coord.zy).rgb*weights.x+
			texture(rock,coord.xz).rgb*weights.y+texture(rock,coord.xy).rgb*weights.z;
		float fleck=grit.g-(OUTPUT_IS_SRGB?.48:.2);
		float turf=smoothstep(.56,.94,n.y+fleck*.98);
		base = mix(base*(.97+fleck*1.29),vec3(.35,.52,.163)*(.91+fleck),turf);
		base *= mix(vec3(.71,.81,.97),vec3(1.09,1.,.94),smoothstep(-2.,8.,world.y));
		EMISSION=vec3(.046,.068,.096);
	} else if(finish==2) {
		vec3 ray=reflect(-VIEW,NORMAL);
		ray=(INV_VIEW_MATRIX*vec4(ray,0.)).xyz;
		float glass=smoothstep(.06,.27,base.b-base.r);
		vec2 uv=vec2(atan(ray.z,ray.x)/TAU,.915-.35*abs(ray.y));
		vec3 sky=texture(clouds,uv).rgb;
		base=mix(base,base*.69+sky*.42,glass);
		EMISSION=glass*sky*(.18+edge*.21)+base*.09;
		ROUGHNESS=.63-.44*glass;
	} else if(finish==3) {
		float light=smoothstep(-.8,.82,n.y);
		base*=mix(vec3(.71,.81,.82),vec3(1.13,1.04,.81),light);
		EMISSION=base*(.16+.16*light+.11*edge);
	} else {
		ROUGHNESS=.4;
		EMISSION=base*(finish==5 ? 2.1 : (finish==4 ? .58 : .16));
	}
	ALBEDO=base;
}
