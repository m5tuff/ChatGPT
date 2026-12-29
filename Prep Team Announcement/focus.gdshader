shader_type canvas_item;
render_mode unshaded;
uniform sampler2D screen : hint_screen_texture, repeat_disable, filter_linear_mipmap;
uniform vec2 center;
uniform vec2 radius;
uniform float strength;
uniform bool full;
void fragment(){
    vec2 uv=SCREEN_UV;
    vec2 delta=uv-center;
    vec2 edge=abs(delta)/max(radius,vec2(.001));
    float ramp=full ? 1.0 : smoothstep(.96,1.58,max(edge.x,edge.y));
    float amount=ramp*strength;
    vec3 base=textureLod(screen,uv,0.).rgb;
    vec3 sum=vec3(0.);
    float weights=0.;
    for(int i=0;i<16;i++){
        float f=(float(i)+.5)/16.;
        float angle=float(i)*2.399963;
        vec2 disk=vec2(cos(angle),sin(angle))*sqrt(f)*SCREEN_PIXEL_SIZE*16.;
        vec2 streak=full ? vec2(0.) : delta*(f-.5)*.135;
        vec3 sample_rgb=textureLod(screen,uv+amount*(disk+streak),3.*amount).rgb;
        float weight=1.+dot(sample_rgb,sample_rgb)*.8;
        sum+=sample_rgb*weight;
        weights+=weight;
    }
    COLOR=vec4(mix(base,sum/weights*(full ? 0.62 : 0.87),amount),1.);
}
