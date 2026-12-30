shader_type spatial;
render_mode unshaded, cull_front, shadows_disabled, depth_test_disabled, depth_draw_never, fog_disabled;
void vertex(){
    vec4 clip=PROJECTION_MATRIX*MODELVIEW_MATRIX*vec4(VERTEX,1.);
    vec2 n=(MODELVIEW_MATRIX*vec4(NORMAL,0.)).xy;
    clip.xy+=n/max(.001,length(n))*7.*clip.w/VIEWPORT_SIZE;
    POSITION=clip;
}
void fragment(){
    ALBEDO=vec3(.98,.75,.19);
    ALPHA=.53+.15*sin(TIME*9.);
}
