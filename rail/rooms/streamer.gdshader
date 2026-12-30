shader_type spatial;
render_mode cull_disabled;

instance uniform vec2 drive = vec2(0.0);

void vertex() {
	// Cloth is pinned to the stationary grille at V = 0.
	float wind = smoothstep(0.0, 0.84, drive.x);
	float phase = drive.x * 10.1 + VERTEX.x * 5.0 - 5.7 * UV.y;
	float deflection = wind * (0.97 + 0.17 * sin(phase));
	VERTEX.y += 0.89 * UV.y * (1.0 - cos(deflection));
	VERTEX.z += 0.8 * UV.y * sin(deflection);
	VERTEX.x += 0.06 * wind * UV.y * sin(phase + 2.0);
}

void fragment() {
	float stripe = step(0.79, UV.y) - step(0.88, UV.y);
	ALBEDO = mix(vec3(0.58, 0.27, 0.044), vec3(0.045, 0.046, 0.034), stripe);
	ROUGHNESS = 0.92;
}
