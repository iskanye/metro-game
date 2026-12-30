shader_type spatial;

instance uniform vec2 drive = vec2(0.0);

// Air pockets drift at different speeds in the curved inspection tube.
float bubbles(vec2 uv, float speed) {
	vec2 cell = vec2(uv.x * 8.0 - drive.x * speed, uv.y * 19.0);
	vec2 id = floor(cell);
	float seed = fract(sin(dot(id, vec2(19.15, 62.23))) * 981.4);
	vec2 q = fract(cell) - vec2(0.25 + 0.5 * seed, 0.3 + seed * 0.4 + 0.11 * sin(drive.x * 4.0 + seed * 32.0));
	float d = length(q * vec2(1.5, 1.0));
	float edge = 0.026 + 0.136 * seed * seed;
	return (1.0 - smoothstep(edge, edge + 0.09, d)) * (0.18 + 0.47 * seed);
}

void fragment() {
	float rim = pow(1.0 - max(dot(VIEW, NORMAL), 0.0), 2.0);
	float wave = sin(TAU * UV.y * 4.0 + 0.26 * sin(UV.x * 14.0 - drive.x * 5.0));
	float air = bubbles(UV, 2.1) + 0.58 * bubbles(UV + vec2(0.1, 0.035), 1.3);
	float moving = smoothstep(0.0, 0.75, drive.x);
	vec3 water = mix(vec3(0.014, 0.096, 0.113), vec3(0.015, 0.186, 0.203), moving);
	float current = sin(UV.x * 17.0 - drive.x * 10.0 + wave * 2.0);
	float streak = pow(0.5 + 0.5 * sin(TAU * UV.y * 9.0 + 0.6 * current), 5.0);
	vec3 glints = vec3(0.48, 0.71, 0.74) * (rim + moving * (air + 0.12 * streak));
	ALBEDO = water * (0.84 + 0.19 * wave) + glints;
	ROUGHNESS = 0.19;
	SPECULAR = 0.45;
}
