shader_type spatial;
render_mode cull_disabled;
uniform sampler2D uniform_map : source_color, filter_linear_mipmap;
uniform sampler2D detail : hint_normal, filter_linear_mipmap;
uniform vec3 dye : source_color;
uniform int style;
uniform sampler2D mouths : source_color, filter_linear, repeat_disable;
uniform vec4 face_size;
uniform vec3 skin : source_color;
uniform int expression = 0;
uniform bool shut = false;
void fragment() {
    vec3 fabric = texture(uniform_map, UV).rgb;
    // The rig supplies a bind-pose garment mask. Select the fabric within
    // it so that faces, badges, fingers and the floral print keep their colors.
    float mask = smoothstep(.19,.42,fabric.b) * smoothstep(.53,.72,fabric.b/max(fabric.r,.001));
    vec3 tinted = fabric*dye;
    if (style == 1) {
        mask = smoothstep(.008,.045,fabric.b-max(fabric.r,fabric.g));
        tinted = dye*(fabric.b/.24);
    } else if (style == 2) {
        mask = step(fabric.g*1.35,fabric.b)*step(fabric.g*1.25,fabric.r)*step(fabric.b,.16);
        tinted = dye*(fabric.r/.084);
    } else if (style == 3) {
        mask = step(fabric.b*1.32,fabric.g)*step(fabric.r*.62,fabric.g)*step(fabric.r,.18);
        tinted = dye*(fabric.g/.075);
    }
    ALBEDO = mix(fabric,tinted,mask * COLOR.r);
    NORMAL_MAP = texture(detail,UV).rgb;
    ROUGHNESS = .55;
    if (COLOR.g>.5 && (expression!=0 || shut)) {
        vec2 mouth=UV2/vec2(face_size.x,face_size.x*.57);
        if (expression!=0 && abs(mouth.x)<1.32 && abs(mouth.y)<1.32) {
            float cover=1.-smoothstep(.95,1.29,length(mouth*vec2(.92,1.11)));
            vec2 tile=clamp(mouth*.39+.5,vec2(.005),vec2(.995));
            vec4 paint=texture(mouths,vec2((tile.x+float(expression))*.1,tile.y));
            ALBEDO=mix(mix(ALBEDO,skin,cover),paint.rgb,paint.a);
            NORMAL_MAP=mix(NORMAL_MAP,vec3(.5,.5,1.),cover);
        }
        if (shut) {
            vec2 eye=(vec2(abs(UV2.x),UV2.y)-face_size.zy)/face_size.w;
            float lid=1.-smoothstep(.93,1.18,length(eye));
            float arc=abs(eye.y+.16-.42*eye.x*eye.x);
            float line=(1.-smoothstep(.065,.14,arc))*(1.-smoothstep(.76,.94,abs(eye.x)));
            ALBEDO=mix(ALBEDO,mix(skin,vec3(.044,.014,.012),line),lid);
            NORMAL_MAP=mix(NORMAL_MAP,vec3(.5,.5,1.),lid);
        }
    }
}
