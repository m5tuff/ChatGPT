shader_type spatial;
render_mode unshaded, fog_disabled, cull_disabled, depth_draw_never, depth_test_disabled, shadows_disabled;
uniform sampler2D scene_tex : hint_screen_texture, repeat_disable, filter_nearest;
uniform sampler2D scene_depth : hint_depth_texture, repeat_disable, filter_nearest;
uniform vec3 sources[30];
uniform int count;
void vertex(){
    POSITION=vec4(VERTEX.xy,1.,1.);
}
void fragment(){
    vec3 rgb=textureLod(scene_tex,SCREEN_UV,0.).rgb;
    float luma=dot(rgb,vec3(.2126,.7152,.0722));
    float depth=textureLod(scene_depth,SCREEN_UV,0.).r;
    // Invert the depth buffer using the renderer's clip-space convention.
    vec3 ndc=vec3(SCREEN_UV*2.-1.,depth);
    #if CURRENT_RENDERER == RENDERER_COMPATIBILITY
        ndc.z=depth*2.-1.;
    #endif
    vec4 view=INV_PROJECTION_MATRIX*vec4(ndc,1.);
    vec3 world=(INV_VIEW_MATRIX*vec4(view.xyz/view.w,1.)).xyz;
    float nearest=4.;
    for(int i=0;i<count;i++){
        vec3 delta=world-sources[i];
        nearest=min(nearest,dot(delta,delta));
    }
    float heat=depth>0.?1.-smoothstep(.04,1.55,sqrt(nearest)):0.;
    vec3 col=vec3(.035+.59*luma);
    col=mix(col,vec3(.37,.08,.72),smoothstep(.0,.40,heat));
    col=mix(col,vec3(.99,.06,.12),smoothstep(.34,.71,heat));
    col=mix(col,vec3(1.,.76,.04),smoothstep(.68,.92,heat));
    col=mix(col,vec3(1.,1.,.94),smoothstep(.91,1.,heat));
    ALBEDO=col*(1.+heat*(luma-.5)*.37);
    ALPHA=1.;
}
