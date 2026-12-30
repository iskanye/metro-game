shader_type spatial;

instance uniform vec2 drive = vec2(0.0);

void vertex() {
	// The stream ends just beneath the water surface as the cistern fills.
	float length_m = (1.438 - drive.y) * smoothstep(0.0, 0.33, drive.x);
	VERTEX.y = 1.566 - length_m * UV.y;
}

void fragment() {
	float streams = sin(TAU * UV.x * 6.0 + 0.47 * sin(14.0 * UV.y - 12.0 * drive.x));
	float froth = smoothstep(0.83, 1.0, UV.y) + 0.09 * sin(27.0 * UV.y - drive.x * 15.0);
	ALBEDO = mix(vec3(0.062, 0.213, 0.255), vec3(0.56, 0.69, 0.68), 0.17 + streams * 0.13 + froth);
	ROUGHNESS = 0.25;
}
