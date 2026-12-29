shader_type spatial;
render_mode cull_disabled;
uniform sampler2D uniform_map : source_color, filter_linear_mipmap;
uniform sampler2D detail : hint_normal, filter_linear_mipmap;
uniform vec3 dye : source_color;
uniform int style;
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
}
