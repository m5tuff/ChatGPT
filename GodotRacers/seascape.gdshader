shader_type sky;
uniform sampler2D horizon : source_color, filter_linear_mipmap, repeat_enable;

void sky() {
	vec2 uv = vec2(atan(EYEDIR.z, EYEDIR.x)/TAU, acos(clamp(EYEDIR.y,-1.0,1.0))/PI);
	COLOR = texture(horizon,uv).rgb;
}
