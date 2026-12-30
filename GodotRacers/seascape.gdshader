shader_type sky;
uniform sampler2D horizon : source_color, filter_linear_mipmap, repeat_enable;

void sky() {
	vec2 uv = vec2(atan(EYEDIR.z, EYEDIR.x)/TAU, clamp(acos(clamp(EYEDIR.y,-1.0,1.0))/(PI*0.5+0.08),0.0003,0.9997));
	COLOR = texture(horizon,uv).rgb;
}
