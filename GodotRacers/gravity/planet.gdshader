shader_type spatial;
uniform bool ring = false;
uniform sampler2D grass : repeat_enable, filter_linear_mipmap;
uniform sampler2D asphalt : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
varying vec3 p;
void vertex(){ p = VERTEX; }
void fragment(){
	float crossroad = ring ? abs(p.y) : abs(p.x);
	float angle = ring ? atan(p.x,p.z) : atan(p.z,p.y);
	float d = ring ? min(abs(p.x),crossroad) : min(abs(p.y),crossroad);
	vec2 uv = vec2(angle * (ring ? 16.0 : 46.0),d);
	vec3 turf = ring ? vec3(0.39,0.105,0.39) : vec3(0.046,0.43,0.19);
	vec3 cells = abs(fract(p/4.0)-0.5);
	float grid = smoothstep(0.475,0.495,max(max(cells.x,cells.z),cells.y));
	vec3 col = turf*(1.0+0.19*grid+0.12*sin(2.0*p.y));
	if(!ring){
		vec3 w=pow(abs(normalize(p)),vec3(4.0)); w/=dot(w,vec3(1.0));
		vec3 g=vec3(texture(grass,p.yz*0.09).b,texture(grass,p.zx*0.09).b,texture(grass,p.xy*0.09).b);
		col=mix(vec3(0.025,0.21,0.05),vec3(0.29,0.64,0.065),dot(w,g));
	}
	float limit = ring ? 2.6 : 5.5;
	if(d < limit+0.5){
		float grain = texture(asphalt,uv/6.0).r;
		col = vec3(0.048,0.065,0.119)*(0.85+grain);
		if(d > limit) col = sin(angle*(ring ? 32.0 : 70.0))>0.0 ? vec3(0.95,0.055,0.085) : vec3(0.95);
		if(abs(d-limit+0.20)<0.065 || (d<0.085 && cos(angle*(ring ? 22.0 : 48.0))>0.3)) col=vec3(0.92);
	}
	ALBEDO=col;
	ROUGHNESS=0.85;
	EMISSION=col*0.16;
}
