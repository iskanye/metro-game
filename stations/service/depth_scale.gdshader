shader_type spatial;

instance uniform vec2 drive = vec2(0.0);

void fragment() {
	// Match the downward feed on the 2.502 m column.
	float h = (1.0 - UV.y) * 2.502;
	float tick = abs(fract(10.0 * h + 0.5) - 0.5);
	float major = step(0.39, abs(fract(2.0 * h + 0.5) - 0.5));
	float ink = step(tick, 0.075) * step(UV.x, 0.25 + 0.24 * major);
	float pointer = abs(h - (1.86 + drive.y));
	float needle = step(pointer, 0.021 + 0.098 * max(UV.x - 0.4, 0.0));
	ALBEDO = mix(vec3(0.45, 0.44, 0.345) * (1.0 - ink), vec3(0.44, 0.055, 0.01), needle);
	EMISSION = vec3(0.65, 0.16, 0.022) * needle * step(0.001, drive.x);
	ROUGHNESS = 0.77;
}
