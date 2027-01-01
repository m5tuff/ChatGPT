shader_type spatial;
render_mode cull_disabled;
uniform sampler2D sky : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D surface : filter_linear_mipmap, repeat_enable;
uniform int finish = 0;
varying vec3 world;
void vertex(){
	if(finish==8){
		float a=TIME*.54+MODEL_MATRIX[3].x;
		VERTEX.xy=mat2(vec2(cos(a),sin(a)),vec2(-sin(a),cos(a)))*VERTEX.xy;
		NORMAL.xy=mat2(vec2(cos(a),sin(a)),vec2(-sin(a),cos(a)))*NORMAL.xy;
	}
	if(finish==7){
		float t=TIME+MODEL_MATRIX[3].z;
		VERTEX.z+=.24*sin(4.*t+VERTEX.x)*max(0.,-VERTEX.x);
		VERTEX.x+=2.6*sin(.52*t);
		VERTEX.y+=.46*sin(1.6*t);
	}
	if(finish==12){
		float phase=TIME*1.95+MODEL_MATRIX[3].z;
		float wing=max(abs(VERTEX.x)-.85,0.);
		VERTEX.y+=.083*wing*wing*sin(phase-.54*wing);
		NORMAL.x-=sign(VERTEX.x)*.16*wing*sin(phase-.54*wing)*NORMAL.y;
		VERTEX.z+=2.6*sin(.21*phase);
	}
	if(finish==9){
		float phase = TIME*.21+MODEL_MATRIX[3].x;
		VERTEX.x += 6.*sin(phase);
		VERTEX.y += 1.25*cos(phase*1.72);
	}
	world=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
}
vec3 sky_color(vec3 d){
	vec2 uv=vec2(atan(d.z,d.x)/TAU,clamp(acos(clamp(abs(d.y)*.65+.083,0.,1.))/1.65,.002,.999));
	return texture(sky,uv).rgb;
}
void fragment(){
	vec3 n=normalize(NORMAL);
	if(!FRONT_FACING)n=-n;
	NORMAL=n;
	vec3 r=mat3(INV_VIEW_MATRIX)*reflect(-VIEW,n);
	float rim=pow(1.-clamp(dot(n,VIEW),0.,1.),3.);
	vec3 tint=COLOR.rgb;
	ROUGHNESS=.42;
	SPECULAR=.38;
	if(finish==0){
		vec2 f=fract(UV);
		vec2 aa=clamp(fwidth(UV),vec2(.001),vec2(.32));
		vec2 panes=smoothstep(.011-aa*.4,.026+aa*.65,min(f,1.-f));
		float glass=panes.x*panes.y;
		float variation=fract(sin(dot(floor(UV),vec2(13.71,31.23)))*4782.56);
		vec3 reflection=sky_color(r+vec3(variation*.017,.0,.0));
		float gradient=smoothstep(-.4,.51,r.y);
		vec3 body=mix(tint*.24+vec3(.006,.068,.12),tint*1.03,gradient);
		body=mix(body,reflection,.26+.21*gradient+rim*.38);
		body*=.86+.20*variation;
		// Reflected horizon and sunlit edges on the curved curtain walls.
		body += vec3(.08,.14,.15)*smoothstep(.72,.92,reflection.b)*gradient;
		body *= mix(.7,1.,smoothstep(2.,21.,world.y));
		body+=vec3(.27,.53,.6)*smoothstep(.85,.96,f.y)*.19;
		body=mix(vec3(.30,.64,.78),body,glass);
		body+=.37*pow(max(0.,dot(r,normalize(vec3(.73,.7,.2)))),30.);
		ALBEDO=body*.42;
		EMISSION=body*.64;
		ROUGHNESS=.16;
		METALLIC=.28;
	}else if(finish==2){
		vec3 reflection=sky_color(r);
		float shine=smoothstep(.34,.52,n.y);
		ALBEDO=tint*.62;
		EMISSION=tint*(.27+.12*shine)+reflection*(.15+.38*rim+.37*shine)+.35*rim;
		ROUGHNESS=.15;
	}else if(finish==3){
		float d=abs(UV.x);
		float a=max(.014,fwidth(d));
		float plaza=1.-smoothstep(48.,70.,min(UV.y,968.75-UV.y));
		float stripe=mix(5.8,8.35,plaza);
		float white=(1.-smoothstep(.06-a,.1+a,abs(d-stripe)));
		float dash=(1.-smoothstep(.1-a,.14+a,d))*step(.57,fract(UV.y*.093));
		float glow=1.-smoothstep(.08-a,.11+a,abs(d-stripe-.4));
		float wave=texture(surface,UV*.18).r;
		float underpass = smoothstep(430.,443.,UV.y)*(1.-smoothstep(545.,558.,UV.y));
		vec3 road=mix(vec3(.21,.32,.43),vec3(.40,.58,.69),smoothstep(6.6,8.5,d)*(1.-.86*plaza));
		road*=.89+mix(.024,.20,underpass)*wave;
		float seam=abs(fract(UV.y*.128)-.5);
		road*=.95+.05*smoothstep(0.,max(.011,fwidth(UV.y)*.14),seam);
		road+=.065*rim+.08*sky_color(r)*rim;
		road*=1.-.11*smoothstep(8.,13.,d);
		ALBEDO=mix(road,vec3(.97,1.,1.),max(dash,white));
		EMISSION=vec3(.04,.087,.11)+vec3(.02,.88,1.)*glow+vec3(.48)*max(dash,white);
		if(plaza>0.){
			float grain=texture(surface,UV*1.26).g;
			float speckle=fract(52.982*fract(dot(floor(world.xz*32.),vec2(.0671,.00584))))-.5;
			grain+=speckle*.54;
			ALBEDO*=mix(vec3(1.),vec3(.48,.60,.77)+.12*grain,plaza*(1.-max(white,dash)));
			// Project the curved street lamps into the glossy start straight.
			vec2 hit=world.xz+r.xz*3.86/max(.035,r.y);
			float dz=mod(hit.y+16.+grain*3.5,12.5)-6.25;
			float dx=abs(hit.x)-13.+(grain-.5)*1.24;
			float lobe=exp(-dx*dx*1.28-dz*dz*.066)*smoothstep(-90.,-48.,hit.y)*(1.-smoothstep(-10.,1.,hit.y));
			vec2 edge=world.xz+r.xz*2.7/max(.035,r.y);
			float cyan=exp(-.56*pow(abs(abs(edge.x)-15.8),2.)-.035*pow(abs(edge.y-3.),2.));
			EMISSION+=plaza*(vec3(1.,.66,.35)*lobe*(.65+grain)+vec3(.01,.35,.74)*cyan+vec3(.045,.072,.135)*grain);
		}
		ROUGHNESS=mix(.46,.29,plaza);
	}else if(finish==4){
		ALBEDO=tint;
		EMISSION=tint*.86;
	}else if(finish==5){
		vec2 uv=world.xz*.043;
		float w=texture(surface,uv+TIME*.029).r+texture(surface,uv.yx*1.37-TIME*.042).g;
		vec3 body=mix(vec3(.006,.31,.73),vec3(.0,.89,.86),smoothstep(.25,1.77,w));
		body=mix(body,sky_color(r+vec3(.0,w*.18,.0)),.12+.55*rim);
		ALBEDO=body*.55;
		EMISSION=body*.52+smoothstep(1.44,1.74,w)*vec3(.58,.8,.93);
		ROUGHNESS=.2;
	}else if(finish==6){
		vec2 uv=world.xz*.036+world.y*.03;
		float w=texture(surface,uv+TIME*.017).r+texture(surface,uv.yx-TIME*.022).g;
		float height=smoothstep(1.,18.,world.y);
		vec3 pool=mix(vec3(.0,.08,.42),vec3(.0,.77,1.),height);
		float ray=pow(max(0.,sin(world.z*.39+world.y*.34+w)),5.);
		pool*=.77+.23*height;
		ALBEDO=pool*.22;
		EMISSION=pool*(.66+.22*w)+vec3(.27,.65,.82)*(.22*ray+smoothstep(1.33,1.77,w)*.65);
	}else if(finish==13){
		float bevel = abs(n.z);
		vec3 paint=mix(tint,tint*vec3(1.,1.16,1.32),1.-tint.r);
		float blue=(1.-smoothstep(.15,.55,tint.r))*smoothstep(.12,.49,tint.b);
		float highlight=.5+.5*cos(world.y*2.7+.35*abs(world.x));
		paint*=1.-blue*(.34-.18*highlight);
		ALBEDO=paint*.61;
		EMISSION=paint*(.39+.47*bevel+.16*max(0.,n.y)) + vec3(.023,.096,.167)*bevel+.08*rim;
		EMISSION+=vec3(.012,.06,.10)*blue*highlight*bevel;
		ROUGHNESS=.28;
		SPECULAR=.29;
	}else if(finish==14){
		// Frosted cyan inserts. Broad internal facets catch the sky along the bevel.
		float y=world.y-3.54;
		float cap=step(11.,y);
		float edge=abs(world.x-.22)+y*.28;
		float gradient=mix(1.-smoothstep(2.7,9.,y),smoothstep(13.,16.,y),cap);
		vec3 ice=mix(vec3(.002,.36,.91),vec3(.015,.87,1.),gradient);
		float facet=fract(edge*.21-world.y*.34+world.x*.05);
		float stripe=fract(.113*(world.x-y));
		ice+=vec3(.025,.16,.22)*smoothstep(.46,.51,stripe)*(1.-smoothstep(.63,.77,stripe));
		ice+=vec3(.02,.255,.32)*(smoothstep(.72,1.,facet)+rim);
		ALBEDO=ice*.45;
		EMISSION=ice*.68+.13*sky_color(r);
		ROUGHNESS=.13;
	}else if(finish==15){
		ALBEDO=tint*.42;
		EMISSION=tint*(.78+.31*max(0.,dot(n,VIEW)))+vec3(.28,.11,.015)*pow(max(0.,dot(n,normalize(vec3(-.4,.33,.86)))),7.);
		ROUGHNESS=.19;
	}else if(finish==16){
		ALBEDO=tint;
		EMISSION=tint*.26+vec3(.04,.05,.105);
		ROUGHNESS=.74;
	}else if(finish==9){
		ALBEDO=tint*.77;
		EMISSION=.38*tint+.25*rim;
		ROUGHNESS=.23;
	}else if(finish==10){
		ALBEDO=tint*.49;
		EMISSION=tint*(.83+.18*sin(TIME*3.+world.x*.09));
	}else if(finish==11 || finish==12){
		ALBEDO=tint*.77;
		EMISSION=tint*(.48+.18*sin(world.x+world.z+TIME*2.));
		ROUGHNESS=.56;
	}else{
		ALBEDO=tint;
		EMISSION=tint*(finish==7?.54:.085);
	}
}
