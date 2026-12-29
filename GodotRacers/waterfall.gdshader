shader_type spatial;
render_mode cull_disabled;
uniform sampler2D ripples : repeat_enable, filter_linear_mipmap;
varying vec3 world;

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	// Vertical ribbons and faster moving spray at the base.
	vec2 uv = vec2(dot(world.xz, vec2(.66,.75))*.14, world.y*.021);
	float stream = texture(ripples, uv + vec2(0., TIME*.18)).r;
	float spray = texture(ripples, uv*vec2(.6,3.) + vec2(.013,.74)*TIME).r;
	float foam = smoothstep(.34,.95,stream*.7+spray*.3);
	foam += 1.-smoothstep(1.,6.,world.y+spray*1.6);
	vec3 water = mix(vec3(.18,.62,.85),vec3(.95,1.,1.),min(foam,1.));
	ALBEDO = water;
	EMISSION = water * .4;
	ROUGHNESS = .47;
}
