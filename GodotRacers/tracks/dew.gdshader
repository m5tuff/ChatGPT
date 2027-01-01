shader_type spatial;
render_mode unshaded,depth_draw_never;
varying float seed;
void vertex(){
	seed=VERTEX.x;
	VERTEX.y+=.49*sin(.77*TIME+seed*.061);
}
void fragment(){
	vec3 n=normalize(NORMAL);
	float edge=pow(1.-max(0.,dot(n,VIEW)),1.6);
	vec3 film=.60+.4*cos(vec3(.0,2.,4.)+edge*7.+seed*.09+n.y*3.+TIME*.48);
	float glint=smoothstep(.95,.978,dot(n,normalize(vec3(-.44,.62,.65))));
	float glow=smoothstep(.9,.995,dot(n,normalize(vec3(.49,-.8,.33))));
	float pearl=smoothstep(.74,.97,edge);
	float arc=pow(max(0.,1.-abs(n.z-.49)*4.),2.)*smoothstep(.33,.86,n.y);
	ALBEDO=mix(film,vec3(1.),clamp(glint+pearl+arc,0.,1.));
	ALPHA=clamp(.055+1.28*edge+.93*glint+.35*glow+arc,0.,1.);
}
