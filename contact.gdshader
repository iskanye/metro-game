shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never;
void fragment() {
	vec2 uv = abs(UV * 2.0 - 1.0);
	float falloff = smoothstep(0.0, 1.0, length(uv));
	ALBEDO = vec3(0.028, 0.016, 0.030);
	ALPHA = (1.0 - falloff) * 0.77;
}
