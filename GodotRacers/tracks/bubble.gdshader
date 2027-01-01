shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never;
void fragment(){
	float edge=1.-smoothstep(.0,.56,dot(NORMAL,VIEW));
	float glint=smoothstep(.94,.99,dot(NORMAL,normalize(vec3(-.46,.63,.54))));
	ALBEDO=vec3(.39,.89,1.)*edge+vec3(glint);
	ALPHA=(edge+glint+.06)*smoothstep(0.,2.,-11.3-(INV_VIEW_MATRIX*vec4(VERTEX,1.)).y);
}
