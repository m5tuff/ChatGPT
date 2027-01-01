shader_type spatial;
render_mode cull_disabled;
uniform int fabric = 0;
uniform bool turquoise = false;
uniform sampler2D thread_map : repeat_enable, filter_linear_mipmap_anisotropic;
varying vec3 pos;
void vertex(){pos=VERTEX;}
void fragment(){
 if(!FRONT_FACING) NORMAL=-NORMAL;
 vec3 tint=COLOR.rgb;
 if(OUTPUT_IS_SRGB) tint=pow(tint,vec3(.475));
 float edge=pow(1.-clamp(dot(NORMAL,VIEW),0.,1.),3.);
 float detail=.5;
 ROUGHNESS=.78;
 if(fabric==5){
    vec2 st=UV*vec2(6.,1.28);
    float course=floor(st.y*2.);
    float slope=mod(course,2.)<1. ? .6666667 : -.6666667;
    detail=texture(thread_map,vec2(st.x,st.y*1.94+slope*st.x)).g;
    tint*=.55+.65*detail;
    tint*=.82+.18*smoothstep(0.,.19,UV.y);
 }else if(fabric==1){
    vec2 st=vec2(UV.x*2.7,UV.y*.34);
    detail=texture(thread_map,st).r;
    float dye=texture(thread_map,st*.28).r;
    tint*=.55+.53*detail+.37*dye;
    tint*=1.-.39*smoothstep(.58,1.,abs(UV.x));
    float seam=abs(abs(UV.x)-.67);
    float gold=(1.-smoothstep(.005,.012,seam))*step(.28,fract(UV.y*2.));
    tint=mix(tint,vec3(1.,.61,.21),gold);
    // Warm pools align with the 15-sample lantern spacing.
    float span=18.75;
    float arc=mod(UV.y+span*.5,span)-span*.5;
    float pool=exp(-.30*arc*arc-28.*pow(1.-abs(UV.x),2.));
    tint+=pool*vec3(.53,.19,.04);
 }else if(fabric==2){
    if(turquoise && pos.y < -7.94 && tint.r > tint.g*1.35) tint=vec3(.035+.23*tint.g,.48+.68*tint.g,.5+.61*tint.g);
    detail=texture(thread_map,vec2(pos.x+pos.z,pos.y+.4*pos.x)*.82).g;
    tint*=.6+.78*detail;
 }else if(fabric==6){
    vec2 fiber=texture(thread_map,UV*vec2(2.4,1.36)).rg;
    detail=.4+.2*fiber.r;
    tint*=.86+dot(fiber,vec2(.17,.11));
    tint=mix(tint,vec3(1.,.68,.46),edge*.28);
    ROUGHNESS=.96;
 }else if(fabric==0){
    vec2 st=vec2(pos.x+.8*pos.z,pos.y+.17*pos.z-.09*pos.x);
    detail=texture(thread_map,st*.25).b;
    float brushed=texture(thread_map,st*.054).b;
    tint*=.81+.22*detail+.155*brushed;
    detail=mix(.5,detail,.37);
    ROUGHNESS=.59;
 }
 vec2 grad=clamp(vec2(dFdx(detail),dFdy(detail)),vec2(-.14),vec2(.14));
 NORMAL=normalize(NORMAL+vec3(-grad.x,grad.y,0.)*.39);
 ALBEDO=tint;
 EMISSION=.069*tint+edge*vec3(.22,.09,.07);
 if(fabric==3){
    vec3 n=mat3(INV_VIEW_MATRIX)*NORMAL;
    vec2 uv=pos.xz*.011+pos.y*vec2(.007,-.021);
    float fleck=texture(thread_map,uv).b;
    float light=smoothstep(-.7,1.,dot(n,normalize(vec3(.44,.8,-.4)))+.32*(fleck-.5));
    vec3 cotton=mix(vec3(.78,.45,.82),vec3(1.,.73,.63),light);
    ALBEDO=cotton*.19;
    EMISSION=cotton*.83+edge*vec3(.19,.14,.12);
 }
 if(fabric==4)EMISSION+=vec3(1.,.72,.24);
}
