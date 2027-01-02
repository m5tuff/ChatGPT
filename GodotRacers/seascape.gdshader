shader_type sky;
uniform sampler2D horizon : source_color, filter_linear_mipmap, repeat_enable;

uniform bool bay = false;
uniform bool tropical = false;
uniform bool canyon = false;
uniform bool sunset = false;
void sky() {
	vec2 uv = vec2(atan(EYEDIR.z, EYEDIR.x)/TAU, clamp(acos(clamp(EYEDIR.y,-1.0,1.0))/(PI*0.5+0.08),0.0003,0.9997));
	// Lift the billowing cloud belt above the canyon rim.
	if (canyon) {
		uv.y = min(.931, .959 - max(0.,EYEDIR.y)*.53);
		uv.x = uv.x + .66;
	}
	vec3 sky = texture(horizon,uv).rgb;
	if (bay) {
		float blue=smoothstep(.03,.44,sky.b-sky.r);
		sky=mix(sky*vec3(1.06,1.035,1.035),sky*vec3(1.22,1.085,1.12),blue);
	}
	if (tropical) {
		float blue = smoothstep(.08,.51,sky.b-sky.r);
		sky=mix(sky*vec3(1.03,1.01,1.08),sky*vec3(.95,.97,1.1),blue);
	}
	if(sunset){
		float h = max(EYEDIR.y,0.0);
		vec3 sun = normalize(vec3(.669,.32,-.743));
		float d = max(dot(EYEDIR,sun),0.0);
		vec3 gradient = mix(vec3(1.,.51,.45),vec3(.35,.15,.55),smoothstep(.0,.61,h));
		sky = gradient+vec3(.46,.29,.26)*smoothstep(.26,.86,sky.r)+vec3(1.,.52,.23)*pow(d,28.)+vec3(2.,1.62,.94)*smoothstep(.996,.9966,d);
	}
	COLOR=sky;
}
