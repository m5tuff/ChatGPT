shader_type spatial;
varying vec3 pos;
void vertex(){pos=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;}
void fragment(){
    vec3 ray=(INV_VIEW_MATRIX*vec4(reflect(-VIEW,NORMAL),0.)).xyz;
    float sky=smoothstep(.0,.72,ray.y+.36);
    float window=smoothstep(.51,.91,max(-ray.x,-ray.z));
    float soft=sin(ray.x*6.+pos.z*.4)*.5+.5;
    ALBEDO=vec3(.047,.046,.066);
    ROUGHNESS=.38;
    SPECULAR=.17;
    EMISSION=vec3(.055,.058,.081)*sky*(.36+.64*soft)+vec3(.125,.08,.05)*window*sky;
}
