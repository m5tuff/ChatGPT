shader_type spatial;
render_mode cull_disabled;
varying vec3 world;
void vertex(){world=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;}
void fragment(){
    vec3 n=abs((INV_VIEW_MATRIX*vec4(NORMAL,0.)).xyz);
    vec2 plane=vec2(dot(world.xz,n.zx),world.y);
    float base=smoothstep(.04,1.35,world.y);
    float upper=1.-smoothstep(2.94,4.,world.y);
    float stripes=abs(fract(plane.x*.52+plane.y*.34)-.5);
    float beam=smoothstep(.02,.13,stripes)*smoothstep(.2,.8,sin(plane.x*.9-plane.y*2.7));
    float edge=smoothstep(.18,1.,world.y)*(1.-smoothstep(2.5,3.8,world.y));
    ALBEDO=vec3(.95,.918,.897)*(.66+.34*base)*(.82+.18*upper);
    EMISSION=vec3(1.,.61,.28)*edge*(.046+.225*beam)*(.5+.5*n.x);
    ROUGHNESS=.89;
    SPECULAR=.15;
}
