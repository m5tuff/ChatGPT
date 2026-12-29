shader_type spatial;
render_mode cull_disabled;
uniform bool mill_race = false;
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
	if (mill_race) {
		// Blend vertical streaks into downstream ripples and foam below each drop.
		vec2 flow = world.xz * vec2(.15,.24) - vec2(0.,TIME*.29);
		float wave = texture(ripples, flow).r + texture(ripples,flow.yx*1.7 + TIME*.08).r;
		float lip = min(abs(world.z+197.46), min(abs(world.z+227.), abs(world.z+234.)));
		lip = min(lip, min(abs(world.z+109.6),abs(world.z+98.1)));
		float froth = smoothstep(1.19,1.56,wave+.64*(1.-smoothstep(.2,2.,lip)));
		vec3 pool = mix(vec3(.045,.34,.43)*(.6+wave*.48), vec3(.87,.98,1.),froth);
		vec3 slope = normalize(cross(dFdx(world), dFdy(world)));
		water = mix(water,pool,smoothstep(.42,.91,abs(slope.y)));
		// Irregular whitewater along the two plunge lines, fading downstream.
		float distance_to_drop = min(length((world.yz-vec2(19.2,-227.))*vec2(.75,1.)),
			length(world.yz-vec2(30.5,-233.))*1.55);
		float churn = texture(ripples,world.xz*.54+vec2(.14,-.6)*TIME).r;
		float whitewater = 1.-smoothstep(.6,4.7,distance_to_drop+2.4*(.54-churn));
		water = mix(water,vec3(.86,.97,1.),whitewater*(.72+.28*churn));
	}
	ALBEDO = water;
	EMISSION = water * .4;
	ROUGHNESS = .47;
}
