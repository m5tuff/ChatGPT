shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
uniform sampler2D grain : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
varying vec3 world;
varying vec3 local;
void vertex(){
    world=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
    local=VERTEX;
}
// Soft projected window divisions. Broad panes survive minification in WebGL.
float pane(float u, float softness){
    return smoothstep(.052,.052+softness,abs(fract(u)-.5));
}
void fragment(){
    vec3 n=normalize((INV_VIEW_MATRIX*vec4(NORMAL,0.)).xyz);
    vec3 v=normalize((INV_VIEW_MATRIX*vec4(VIEW,0.)).xyz);
    vec3 wood=texture(grain,UV).rgb;
    float top=smoothstep(.75,.99,abs(n.y));
    float across=dot(world.xz,vec2(.72,-1.0));
    float bands=pane(across*.83,.079)*pane(dot(world.xz,vec2(.84,.5))*.46,.075);
    float patches=smoothstep(-.49,.62,sin(across*2.7+.3)+.55*cos(world.z*4.6));
    float pool=bands*(.11+.89*patches)*top;
    float edge=1.-smoothstep(.0,.012,.66053-local.y);
    float grain_luma=dot(wood,vec3(.3,.57,.13));
    ALBEDO=max(vec3(.01),wood*vec3(.89,.83,.80)+(grain_luma-.51)*.23);
    ROUGHNESS=clamp(.47-.26*(grain_luma-.3),.36,.57);
    SPECULAR=.34;
    float fres=pow(1.-clamp(dot(n,v),0.,1.),3.);
    vec3 window=vec3(1.,.72,.44);
    vec3 reflected=reflect(-v,n);
    float gloss=smoothstep(.34,.99,abs(dot(reflected.xz,vec2(.85,.527))));
    ALBEDO*=1.-.24*(1.-pool)*top;
    EMISSION=window*(pool*(.214+.31*grain_luma+.135*gloss)+fres*.085*top+edge*(1.-top)*.28);
}
