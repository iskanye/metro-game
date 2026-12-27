shader_type spatial;
render_mode unshaded, cull_disabled, blend_add, depth_draw_never;

uniform vec3 tint : source_color = vec3(1.0, 0.58, 0.22);

void fragment() {
	float r = length(UV * 2.0 - 1.0);
	ALBEDO = tint;
	ALPHA = 0.38 * pow(max(1.0 - r, 0.0), 3.1);
}
