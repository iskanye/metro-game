shader_type spatial;
render_mode unshaded;

instance uniform vec2 drive = vec2(0.0);
varying vec2 gauge;

void vertex() {
	gauge = VERTEX.xy - vec2(0.12, 0.48);
}

void fragment() {
	float level = 0.31 + 0.008 * sin(drive.x * 7.0 + gauge.x * 30.0) - drive.x * 0.012;
	vec3 glass = mix(vec3(0.046, 0.24, 0.31), vec3(0.038, 0.06, 0.07), step(level, gauge.y));
	float mark = step(0.025, gauge.x) * step(0.87, fract(gauge.y * 20.0));
	ALBEDO = glass * (0.32 + 0.68 * float(drive.x > 0.0)) + vec3(0.41) * mark;
}
