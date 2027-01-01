shader_type spatial;
render_mode specular_disabled;
uniform sampler2D lawn : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D rock : source_color, repeat_enable, filter_linear_mipmap;
uniform bool pasture = false;
uniform bool summits = false;
varying vec3 world;

void vertex(){
	world=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
}

void fragment(){
	vec2 uv=world.xz+world.y*vec2(.36,.1);
	float blades=texture(lawn,uv*.094).g;
	float broad=texture(lawn,uv*.022).g;
	vec3 tint=COLOR.rgb;
	if(summits){
		vec3 cliff=texture(rock,uv*vec2(.026,.017)).rgb;
		tint*=.52+cliff*1.35;
	}else{
		vec2 crop=vec2(uv.x-.21*uv.y,uv.y);
		float spacing=pasture?2.45:5.8;
		float rows = cos(crop.x*6.283/spacing);
		rows*=1.-smoothstep(.18,.7,fwidth(crop.x)/spacing);
		tint*=.54+.71*blades+.54*broad+rows*(pasture?.085:.049);
	}
	ALBEDO=tint;
	ROUGHNESS=.94;
}
