shader_type spatial;
render_mode unshaded;

instance uniform vec2 drive = vec2(0.0);

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	p *= 1.0 + 0.035 * dot(p, p);
	vec2 grid = abs(fract(p * vec2(5.0, 4.0) + 0.5) - 0.5);
	float lines = 1.0 - smoothstep(0.01, 0.04, min(grid.x, grid.y));
	float sweep = fract(drive.x * 0.86 - UV.x);
	float amplitude = 0.31 + 0.18 * cos(2.1 * drive.x);
	float signal = amplitude * sin(11.0 * p.x + 1.7 * drive.x) + 0.11 * sin(24.0 * p.x);
	float ink = 1.0 - smoothstep(0.006, 0.029 + fwidth(signal), abs(p.y - signal));
	float trace = ink * (0.25 + 0.89 * (1.0 - sweep) * (1.0 - sweep));
	ALBEDO = vec3(0.008, 0.029, 0.024) * (1.0 - 0.35 * dot(p, p))
			+ vec3(0.24, 0.85, 0.42) * (lines * 0.084 + trace) * smoothstep(0.0, 0.4, drive.x);
}
