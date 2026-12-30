shader_type spatial;

instance uniform vec2 drive = vec2(0.0);

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float flutes = 0.9 + 0.1 * cos(p.x * 36.0);
	float reflector = max(0.0, 1.0 - dot(p, p));
	ALBEDO = vec3(0.18, 0.16, 0.1) * flutes;
	ROUGHNESS = 0.36;
	EMISSION = vec3(1.0, 0.74, 0.42) * flutes * (0.32 + reflector * 1.3)
			* smoothstep(0.0, 0.28, drive.x);
}
