shader_type sky;
uniform vec3 sun_dir;
float hash(vec3 p){
	p = fract(p*vec3(0.1031,0.1030,0.0973));
	p += dot(p,p.yxz+33.33);
	return fract((p.x+p.y)*p.z);
}
float noise3(vec3 p){
	vec3 i=floor(p), f=fract(p);
	f=f*f*(3.0-2.0*f);
	vec3 x=vec3(1,0,0),y=x.zxy,z=x.yzx;
	return mix(mix(mix(hash(i),hash(i+x),f.x),mix(hash(i+y),hash(i+x+y),f.x),f.y),
		mix(mix(hash(i+z),hash(i+x+z),f.x),mix(hash(i+y+z),hash(i+x+y+z),f.x),f.y),f.z);
}
void sky(){
	vec3 dir=EYEDIR;
	vec3 p=dir*6.0;
	float clouds=noise3(p)*0.56+noise3(p*2.2)*0.28+noise3(p*5.0)*0.16;
	float cover=smoothstep(0.50,0.68,clouds+noise3(p*11.0)*0.065);
	vec3 sky=mix(vec3(0.055,0.31,0.95),vec3(0.29,0.68,1.0),clouds);
	sky=mix(sky,mix(vec3(0.63,0.81,1.0),vec3(1.0),smoothstep(0.56,0.78,clouds)),cover);
	float d=length(dir-sun_dir);
	sky+=vec3(1.0,0.76,0.36)*(0.011/(d*d+0.009)+3.0*(1.0-smoothstep(0.060,0.064,d)));
	COLOR=sky;
}
