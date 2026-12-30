shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled;

instance uniform vec2 drive = vec2(0.0);

void fragment() {
	float shutter = 0.94 + 0.06 * sin(floor(drive.x * 18.0) * 2.8);
	float rays = 0.8 + 0.2 * sin(UV.x * TAU * 7.0 + drive.x);
	float fade = (1.0 - UV.y) * (1.0 - UV.y);
	ALBEDO = vec3(0.97, 0.77, 0.5);
	ALPHA = (0.022 + 0.19 * fade) * rays * shutter * smoothstep(0.0, 0.24, drive.x);
}
