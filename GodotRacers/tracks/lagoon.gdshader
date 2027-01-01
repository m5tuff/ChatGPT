shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never;
uniform sampler2D ripples : repeat_enable, filter_linear_mipmap;
uniform sampler2D scene_depth : hint_depth_texture, repeat_disable, filter_nearest;
varying vec3 world;
void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.)).xyz;
	VERTEX.y += .12*sin(world.x*.21+TIME)+.09*sin(world.z*.31+world.x*.1-TIME*1.3);
	world.y += VERTEX.y;
}
void fragment(){
	vec2 uv = world.xz * 0.045;
	float wave = texture(ripples,uv+vec2(TIME*.019,TIME*.033)).r;
	float chop = texture(ripples,uv.yx*2.7-vec2(TIME*.044,TIME*.061)).g;
	float far = smoothstep(5.,105.,length(VERTEX));
	float gleam = pow(1.-abs(dot(VIEW,NORMAL)),3.);
	vec3 water = mix(vec3(.035,.76,.81),vec3(.07,.41,.76),far);
	water += vec3(.24,.28,.22)*gleam + (wave+chop-1.)*.095;
	water += vec3(.6,.76,.85)*smoothstep(1.43,1.77,wave+chop);
	// Look through the shallows on steep aerial views. Grazing angles still reflect the sky.
	float aerial = smoothstep(10.,21.,CAMERA_POSITION_WORLD.y) * smoothstep(.16,.42,abs(dot(VIEW,NORMAL)));
	float glitter = smoothstep(1.33,1.66,wave+chop);
	vec3 lagoon = mix(vec3(.015,.83,.88),vec3(.01,.46,.74),smoothstep(42.,135.,length(VERTEX)));
	water = mix(water,lagoon + vec3(.82,.76,.65)*glitter,aerial);
	if (!FRONT_FACING) water = mix(water, vec3(.32,.96,1.), .38);
	// Reconstruct the opaque surface behind the water in view space.
	float z = texture(scene_depth, SCREEN_UV).r;
	vec3 ndc = vec3(SCREEN_UV * 2.0 - 1.0, mix(CLIP_SPACE_FAR, 1.0, z));
	vec4 hit = INV_PROJECTION_MATRIX * vec4(ndc, 1.0);
	float gap = max(0.0, VERTEX.z - hit.z / hit.w);
	// A solid contact fringe breaks into drifting flecks further out.
	float swell = wave + chop - 1.0;
	// The sky reflection breaks along a rolling wave when seen at a shallow angle.
	vec3 dir = normalize(world-CAMERA_POSITION_WORLD);
	float ridge = abs(dir.y) + .004*sin(world.x*.25+world.z*.11+TIME*.83)
		+ .002*sin(world.x*.62+world.z*.3-TIME*.71);
	float rim = 1.-smoothstep(.067,.073,ridge);
	float lip = 1.-smoothstep(.0002,.0027,abs(ridge-.069));
	float crest = smoothstep(.24,.57,swell);
	float broad = texture(ripples,world.xz*.011+TIME*.004).r;
	vec3 reflection = mix(vec3(.16,.44,.69),vec3(.28,.77,.94),smoothstep(.23,.82,broad));
	float ripple = sin(.32*world.z+.098*world.x+4.4*broad+TIME*1.6);
	crest *= .32;
	crest=max(crest,smoothstep(.36,1.,ripple)*smoothstep(.18,.65,broad)*.74);
	reflection = mix(reflection,vec3(.84,.98,1.),crest);
	// Long streaks of sunlight fade away below the surface.
	float shaft = texture(ripples,world.xz*.013+vec2(TIME*.006,.0)).g;
	float rays = smoothstep(.43,.8,shaft)*smoothstep(10.,85.,gap)*(1.-smoothstep(.09,.31,ridge));
	water = mix(water, vec3(.12,.97,1.),rays*.76);
	water += vec3(.03,.38,.45)*(1.-smoothstep(.065,.14,abs(dir.y)))*shaft;
	water = mix(water,reflection,rim);
	water = mix(water,vec3(.84,.99,1.),lip*.93);
	// Scatter light over the submerged length of each sight line.
	float path = gap/max(.5,dot(VIEW,vec3(0.,0.,1.)));
	float mist = smoothstep(25.,156.,path)*(1.-rim)*float(FRONT_FACING);
	water = mix(water,vec3(.23,.73,.85),mist*.88);
	float band = gap / max(.45, 1.45 + swell * 1.6);
	float foam = 1.0 - smoothstep(.08, .53, band);
	foam += (1.0 - smoothstep(.35, 1.65, band)) * smoothstep(.0, .35, swell);
	foam = clamp(foam, 0.0, 1.0);
	water = mix(water, vec3(.96, 1., 1.), foam);
	if (!OUTPUT_IS_SRGB) water = pow(max(water,vec3(0.)),vec3(2.2));
	ALBEDO = water;
	float opacity = .28 + .58*smoothstep(85.,190.,length(VERTEX)) + .11*wave + .28*glitter;
	ALPHA = 0.5 * min(1.,mix(mix(.27,.96,far) + .17*gleam, opacity, aerial));
	ALPHA += rays*.085+mist*.245;
	ALPHA = mix(ALPHA, .78+.21*crest,rim);
	ALPHA = mix(ALPHA, .84,lip);
	ALPHA = mix(ALPHA, .94, foam);
}
