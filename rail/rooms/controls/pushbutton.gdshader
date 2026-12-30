shader_type spatial;
render_mode unshaded;

instance uniform bool engaged = false;

void fragment() {
	vec3 idle = vec3(0.10, 0.83, 0.68);
	vec3 running = vec3(1.0, 0.55, 0.13);
	ALBEDO = (engaged ? running : idle) * (0.73 + 0.27 * max(NORMAL.z, 0.0));
}
