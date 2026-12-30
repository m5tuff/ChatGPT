shader_type canvas_item;
render_mode unshaded;
uniform sampler2D scene_tex : hint_screen_texture, repeat_disable, filter_linear;
uniform vec4 sources[30];
uniform int count;
void fragment() {
    float luma = dot(textureLod(scene_tex,SCREEN_UV,0.).rgb,vec3(.2126,.7152,.0722));
    float heat = 0.;
    vec2 aspect = vec2(SCREEN_PIXEL_SIZE.y/SCREEN_PIXEL_SIZE.x,1.);
    for(int i=0;i<count;i++){
        vec2 d=(SCREEN_UV-sources[i].xy)*aspect;
        heat=max(heat,1.-smoothstep(0.,sources[i].z,length(d)));
    }
    vec3 col=vec3(.035+.59*luma);
    col=mix(col,vec3(.37,.08,.72),smoothstep(.0,.40,heat));
    col=mix(col,vec3(.99,.06,.12),smoothstep(.34,.71,heat));
    col=mix(col,vec3(1.,.76,.04),smoothstep(.68,.92,heat));
    col=mix(col,vec3(1.,1.,.94),smoothstep(.91,1.,heat));
    COLOR=vec4(col*(1.+heat*(luma-.5)*.37),1.);
}
