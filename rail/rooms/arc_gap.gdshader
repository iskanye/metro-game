shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled;

instance uniform vec2 drive = vec2(0.0);

void fragment() {
	float t = drive.x * 8.0;
	float bow = sin(PI * UV.x);
	float y = 0.5 + bow * (0.15 * sin(15.0 * UV.x + t) + 0.067 * sin(47.0 * UV.x - 2.0 * t));
	float d = abs(y - UV.y);
	float core = 1.0 - smoothstep(0.005, 0.019 + fwidth(y), d);
	float corona = max(0.0, 1.0 - 6.0 * d);
	ALBEDO = vec3(0.35, 0.58, 1.0) + 0.44 * core;
	ALPHA = (core + corona * corona * 0.31) * smoothstep(0.0, 0.6, drive.x);
}
