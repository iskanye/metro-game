shader_type spatial;

instance uniform vec2 drive = vec2(0.0);

void fragment() {
	float lens = 0.84 + 0.16 * sin(UV.y * 36.0);
	float mirror = max(0.0, cos(UV.x * TAU - drive.x * 4.6));
	ALBEDO = vec3(0.37, 0.092, 0.014) * lens;
	EMISSION = vec3(1.0, 0.36, 0.04) * lens * (0.21 + 2.5 * mirror * mirror)
			* smoothstep(0.0, 0.27, drive.x);
	ROUGHNESS = 0.31;
}
