shader_type spatial;
render_mode unshaded;

// A lens inherits visibility from its own signal light.
instance uniform vec3 tint = vec3(1.0);

void fragment() {
	float r = length(UV * 2.0 - 1.0);
	float grooves = 0.95 + 0.05 * cos(r * 62.83);
	float rim = 1.0 - 0.37 * smoothstep(0.82, 1.0, r);
	float centre = max(0.0, 1.0 - r * r);
	ALBEDO = tint * grooves * rim + 0.18 * centre * centre;
}
