shader_type sky;
uniform sampler2D horizon : source_color, filter_linear_mipmap, repeat_enable;

uniform bool tropical = false;
void sky() {
	vec2 uv = vec2(atan(EYEDIR.z, EYEDIR.x)/TAU, clamp(acos(clamp(EYEDIR.y,-1.0,1.0))/(PI*0.5+0.08),0.0003,0.9997));
	vec3 sky = texture(horizon,uv).rgb;
	if (tropical) {
		float blue = smoothstep(.08,.51,sky.b-sky.r);
		sky=mix(sky*vec3(1.03,1.01,1.08),sky*vec3(.95,.97,1.1),blue);
	}
	COLOR=sky;
}
