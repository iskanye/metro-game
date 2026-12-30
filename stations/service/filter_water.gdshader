shader_type spatial;

instance uniform vec2 drive = vec2(0.0);

void fragment() {
	vec2 p = UV * vec2(2.69, 4.9);
	float pump = smoothstep(0.0, 0.9, drive.x);
	float swell = sin(p.x * 4.7 - 2.2 * drive.x + sin(p.y * 3.8));
	float ripples = sin(34.0 * p.y - drive.x * 5.2 + 1.4 * swell);
	float waves = sin(18.5 * p.y + p.x * 2.9 + drive.x * 3.1 + swell);
	float crest = smoothstep(0.91, 1.0, ripples) * (0.5 + 0.5 * waves);
	float grid = step(0.055, fract(p.x * 4.0)) * step(0.035, fract(p.y * 3.0));
	ALBEDO = vec3(0.062, 0.128, 0.13) * (0.79 + 0.21 * grid + pump * 0.08 * waves);
	ALBEDO += vec3(0.046, 0.074, 0.081) * pump * crest;
	NORMAL = normalize(NORMAL + pump * (0.032 * TANGENT * swell + 0.051 * BINORMAL * ripples));
	ROUGHNESS = 0.37;
}
