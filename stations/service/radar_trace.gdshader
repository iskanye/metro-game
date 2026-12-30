shader_type spatial;
render_mode unshaded;

instance uniform vec2 drive = vec2(0.0);

void fragment() {
	vec2 p = (UV - 0.5) * vec2(2.0, -2.0);
	float r = length(p);
	float angle = atan(p.y, p.x + 0.00001);
	float lag = mod(drive.x * 2.0944 - angle, TAU);
	float spoke = step(abs(sin(angle * 6.0)) * r, 0.004);
	float rings = step(abs(fract(5.0 * r + 0.5) - 0.5), 0.017);
	float sweep = max(0.0, 1.0 - lag * 0.92);
	float lines = 0.96 + 0.04 * sin(p.x * 160.0);
	float signal = 0.18 * max(spoke, rings) + 0.82 * sweep * sweep;
	ALBEDO = vec3(0.027, 0.093, 0.083)
			+ vec3(0.08, 0.52, 0.34) * signal * lines * smoothstep(0.0, 0.32, drive.x);
}
