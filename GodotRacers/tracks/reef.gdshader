shader_type spatial;
render_mode cull_disabled;
uniform sampler2D surf : repeat_enable,filter_linear_mipmap;
uniform int kind;
varying vec3 p;
varying vec3 n;
void vertex(){
 p=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
 n=normalize(MODEL_NORMAL_MATRIX*NORMAL);
}
void fragment(){
 vec2 uv=p.xz+vec2(.6,.81)*p.y;
 vec3 tex=texture(surf,uv*.046).rgb;
 vec3 detail=texture(surf,uv*.27).rgb;
 float wet=1.-smoothstep(-12.,-10.8,p.y);
 vec3 c=vec3(1.,.72,.39);
 float warm=0.;
 float grain=(tex.g-.5)*.24+(detail.g-.5)*.16;
 // Follow the planks along the slight bow of the existing deck. Sand overlaps
 // a few board ends in the original model and shares the same finish there.
 float x=p.x+133.+.008*(p.z-296.)*(p.z-296.);
 float along=p.z-0.016*x*(p.z-296.);
 bool deck=abs(x)<7.8 && along>280. && along<319. && p.y < -34. && p.y > -40.;
 if(kind==1){
  c=mix(vec3(.21,.17,.27),vec3(.61,.51,.5),tex.b);
  c=mix(c,mix(vec3(.09,.13,.24),vec3(.28,.32,.49),tex.b),wet);
  c*=.69+.53*n.y+grain*2.15;
  c+=vec3(.13,.16,.19)*smoothstep(.56,.82,detail.b)*(.25+.75*abs(n.y));
  c+=wet*vec3(.02,.11,.14)*smoothstep(-52.,-30.,p.y);
 }else if(kind==2 || deck){
  float t=along*.72;
  float board=floor(t);
  float wood=texture(surf,vec2(p.x*.024,along*.25+tex.b*.026)).g;
  float seam=smoothstep(.01,.115+fwidth(t)*.5,min(fract(t),1.-fract(t)));
  c=mix(vec3(.28,.11,.09),vec3(.85,.51,.29),wood*.74+.15+grain);
  c*=.93+.11*sin(board*73.);
  if(deck) {
   c*=vec3(1.24,1.00,1.04)*(.51+.49*seam);
   c+=vec3(.1,.065,.028)*smoothstep(.87,.98,fract(t));
   c*=1.-smoothstep(6.2,8.,abs(x))*.39;
   warm=exp(-.26*pow(abs(abs(x)-7.35),2.)-.18*pow(abs(mod(along-285.8+7.77,15.54)-7.77),2.));
  }
 }else if(kind==3){
  c=vec3(1.,.61,.305)*(1.+grain);
  c*=.83+.17*smoothstep(-6.,15.,p.y);
 }else{
  c=mix(vec3(.99,.74,.44),vec3(.85,.68,.54),wet);
  c*=1.+grain*.52+.06*sin(uv.y*2.+tex.b*7.);
 }
 vec2 ray=(p.xz+p.y*vec2(.18,.28))*.03;
 float lines=texture(surf,ray+vec2(.012,-.009)*TIME+.015*tex.b).r;
 float caustic=wet*max(0.,.28+.72*n.y)*smoothstep(.07,.87,lines);
 if(!OUTPUT_IS_SRGB)c=pow(max(c,vec3(0.)),vec3(2.2));
 // Cool distant battlements seen far beyond the gate.
 float sky_haze=kind==3 ? smoothstep(380.,520.,length(VERTEX))*smoothstep(95.,135.,p.x)*(1.-smoothstep(17.,31.,p.y)) : 0.;
 ALBEDO=c*(1.-sky_haze);
 ROUGHNESS=.85;
 EMISSION=vec3(.38,.69,.97)*sky_haze + c*.06+mix(vec3(1.,.94,.72),vec3(1.,.75,.39),float(deck))*caustic*(kind==1 ? .13 : (deck ? .46 : .34))+vec3(1.,.44,.05)*warm*1.44;
}
