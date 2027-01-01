shader_type spatial;
render_mode cull_disabled;
uniform sampler2D rock : source_color, filter_linear_mipmap,repeat_enable;
uniform sampler2D waves : filter_linear_mipmap,repeat_enable;
uniform int surface = 0;
varying vec3 world;
void vertex(){
	world = (MODEL_MATRIX * vec4(VERTEX,1.)).xyz;
}
void fragment(){
	if(!FRONT_FACING) NORMAL=-NORMAL;
	vec3 tint=COLOR.rgb;
	vec3 wn=(INV_VIEW_MATRIX*vec4(NORMAL,0.)).xyz;
	if(OUTPUT_IS_SRGB) tint=pow(tint,vec3(.56));
	ROUGHNESS=.86;
	if(surface==1 || surface==2){
		vec2 uv=world.xz*.08+world.y*vec2(.064,-.09);
		float grain=texture(rock,uv).r;
		float rough=texture(rock,uv*.27).r;
		float detail=texture(rock,uv*3.1).r;
		float layer=world.y+sin(dot(world.xz,vec2(.12,.06)))+2.35*rough+.48*grain+.15*detail;
		float strata=smoothstep(.15,.23,fract(.235*layer));
		tint*=.72+grain*.87;
		if(surface==1) tint*=.87+.055*strata+.045*sin(layer*5.)+.032*sin(layer*17.)+.08*sin(.66*layer)+.08*smoothstep(.89,.94,fract(.091*layer));
		else tint*=vec3(.95,.83,.76)*(.94+.05*sin(world.x*3.+world.z*7.+rough*17.));
		tint*=.69+.68*detail;
		if(surface==1){
			float cracks=smoothstep(.15,.55,rough*.63+grain*.37);
			tint*=.75+.39*cracks;
			tint=mix(tint,tint*vec3(1.25,1.42,1.51),smoothstep(.42,.98,wn.y)*.65);
			EMISSION+=vec3(.068,.043,.039)*max(0.,-wn.y);
		}
		vec2 grad=vec2(dFdx(grain),dFdy(grain));
		NORMAL=normalize(NORMAL+vec3(clamp(-grad*1.1,vec2(-.18),vec2(.18)),0.));
	}else if(surface==3){
		float grain=texture(rock,UV*.18).r;
		float rut=smoothstep(.44,1.56,abs(abs(UV.x)-3.4));
		tint*=.65+.65*grain+.125*rut;
		float fines=texture(rock,UV*.63).r;
		tint*=.80+.45*fines;
		float dust=smoothstep(6.7,9.8,abs(UV.x)+sin(UV.y*.54)+2.*grain+.45*fines);
		dust+=.53*smoothstep(.48,.86,grain)*smoothstep(2.,6.,abs(UV.x));
		tint=mix(tint,vec3(.94,.65,.36),dust*.51);
		tint*=1.-.24*smoothstep(7.7,9.3,abs(UV.x));
		ROUGHNESS=.72;
		float dash=1.-smoothstep(.09,.13,abs(UV.x));
		tint=mix(tint,vec3(.95,.62,.32),dash*step(.62,fract(UV.y*.095)));
	}else if(surface==4){
		vec2 flow=world.xz*vec2(.094,.042)+vec2(.0,TIME*.065);
		float w=texture(waves,flow+.17*texture(waves,flow.yx*.42).rg).r;
		w=.6*w+.4*texture(waves,flow.yx*2.7).r;
		tint=mix(vec3(.06,.34,.49),vec3(.91,.99,1.),smoothstep(.26,.65,w));
		EMISSION=tint*.22;
		ROUGHNESS=.23;
	}else if(surface==5){
		EMISSION=tint*1.42;
	}else if(surface==7){
		vec3 n=(INV_VIEW_MATRIX*vec4(NORMAL,0.)).xyz;
		float rib=sin(atan(n.z,n.x)*16.+world.y*.28);
		tint=mix(vec3(.23,.32,.13),vec3(.57,.61,.22),clamp(.43+.28*rib+.4*n.y,.0,1.));
		EMISSION=tint*.15;
	}else if(surface==6){
		vec2 board=vec2(world.x+world.z,world.y);
		if(abs(wn.y)>.65) board=world.xz;
		float timber=texture(rock,board*vec2(.07,1.28)).r;
		tint*=.66+.86*timber;
		tint*=.975+.025*sin(board.y*20.+3.*timber);
	}
	ALBEDO=tint;
	EMISSION+=tint*vec3(.065,.105,.15);
}
