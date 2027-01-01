shader_type spatial;

uniform sampler2D stone : source_color, repeat_enable, filter_linear_mipmap_anisotropic;

uniform bool wall = false;

void fragment() {
	vec2 p = UV * (wall ? vec2(.33,.64) : vec2(.68, .95));
	float row = floor(p.y);
	p.x += .5 * mod(row, 2.);
	vec2 edge = abs(fract(p)-.5);
	vec2 aa = max(fwidth(UV),vec2(.001));
	vec2 joint = smoothstep(.49-aa,.50+aa,edge) * (1.-smoothstep(.06,.38,aa));
	float hash = fract(sin(dot(floor(p),vec2(93.7,51.2))) * 1725.45);
	float shade = 1.0 + (hash-.5)*.09 - max(joint.x,joint.y)*(wall?.55:.28);
	vec3 grain = texture(stone, UV*.092).rgb;
	ALBEDO = COLOR.rgb * shade * (.68 + grain*.76);
	ROUGHNESS = .65;
	SPECULAR = .29;
}
