shader_type spatial;
render_mode cull_disabled;
varying vec3 world;
void vertex(){ world=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz; }
float grain(vec2 p){return fract(52.982*fract(dot(p,vec2(.06711,.00584))));}
void fragment(){
    vec2 p=world.xz*2.;
    vec2 edge=min(fract(p),1.-fract(p));
    float pixel=max(.0001,length(fwidth(p)));
    float seam=1.-smoothstep(.0,.004+pixel,min(edge.x,edge.y));
    float tile=grain(floor(p));
    float axis=mix(p.x,p.y,step(.5,tile));
    float fiber=(grain(floor(p*95.))-.5)*.24+sin(axis*270.)*.06;
    float weave=mix(fiber,0.,smoothstep(.002,.026,pixel));
    vec3 dye=OUTPUT_IS_SRGB?vec3(.385,.52,.414):vec3(.125,.232,.144);
    ALBEDO=dye*(.94+.12*tile+weave-.10*seam);
    ROUGHNESS=.96;
    SPECULAR=.13;
}
