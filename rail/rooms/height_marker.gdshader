shader_type spatial;

instance uniform vec2 drive = vec2(0.0);

void fragment() {
	float height = (1.0 - UV.y) * 4.54 + 0.108;
	float tick = abs(fract(height * 4.0 + 0.5) - 0.5);
	float scale = step(tick, 0.072) * step(0.67, UV.x);
	// The lower bumper covers the bottom of the gauge.
	float carriage = mix(4.59, 0.95, -drive.y / 4.43);
	float level = 1.0 - smoothstep(0.063, 0.117, abs(height - carriage));
	float track = step(0.1, UV.x) * step(UV.x, 0.56);
	ALBEDO = vec3(0.019 + scale * 0.64);
	EMISSION = vec3(1.0, 0.49, 0.08) * track * level * step(0.001, drive.x);
	ROUGHNESS = 0.76;
}
