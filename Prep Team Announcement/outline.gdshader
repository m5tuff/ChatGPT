shader_type spatial;
render_mode unshaded, cull_front, shadows_disabled;
void vertex() {
    vec4 clip = PROJECTION_MATRIX * MODELVIEW_MATRIX * vec4(VERTEX,1.);
    vec2 dir = (MODELVIEW_MATRIX * vec4(NORMAL,0.)).xy;
    vec2 radial = (MODELVIEW_MATRIX * vec4(VERTEX,0.)).xy;
    dir += radial / max(length(radial),.0001);
    clip.xy += dir / max(length(dir),.001) * 5.5 * clip.w / VIEWPORT_SIZE;
    POSITION = clip;
}
void fragment(){ ALBEDO=vec3(.39,1.,.72); }
