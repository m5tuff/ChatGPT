shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never;

uniform sampler2D ripples : repeat_enable, filter_linear_mipmap;

void fragment() {
	// Two scales of spray rise and drift across the impact zone.
	vec2 p = vec2(UV.x * 2.0 - 1.0, 1.0 - UV.y);
	float t = TIME + MODEL_MATRIX[3].y;
	float curl = texture(ripples, p * vec2(.55,.83) - vec2(.045,.15)*t).r;
	float detail = texture(ripples, p * vec2(1.7,2.4) + vec2(.11,-.33)*t).r;
	float cloud = curl*.64 + detail*.36;
	float height = p.y + .16 * (.5-cloud);
	float radius = abs(p.x - .10*sin(t*.9 + p.y*3.)*p.y);
	float edge = 1.-smoothstep(.42,.98,radius + .36*p.y);
	float density = smoothstep(.0,.13,p.y)*(1.-smoothstep(.18,.95,height));
	ALBEDO = mix(vec3(.67,.89,1.),vec3(1.),cloud);
	ALPHA = density*edge*clamp(cloud*1.35-.13,0.,.85);
}
