shader_type spatial;
render_mode specular_disabled;

uniform sampler2D soil : source_color, repeat_enable, filter_linear_mipmap;
uniform sampler2D road : source_color, repeat_enable, filter_linear_mipmap;
uniform sampler2D paving : source_color, repeat_enable, filter_linear_mipmap;

void fragment() {
	// Vertex alpha selects the surface on the shared street mesh.
	vec3 texel;
	if (COLOR.a > 0.75) {
		texel = texture(paving, UV * 1.63).rgb * 0.72;
	} else if (COLOR.a > 0.25) {
		texel = texture(road, UV).rgb;
	} else {
		texel = texture(soil, UV * 0.52).rgb;
		texel *= 0.35 + texture(soil, UV * 2.3).r * 2.6;
	}
	ALBEDO = COLOR.rgb * (0.52 + texel * 1.49);
	ROUGHNESS = 0.94;
}
