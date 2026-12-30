shader_type spatial;
render_mode unshaded;

instance uniform vec2 drive = vec2(0.0);

void fragment() {
	// Each relay face occupies one of three UV islands, spaced two units apart.
	float relay = floor(UV.x * 0.5);
	float aspect = mod(floor(drive.x / 1.5) - relay, 3.0);
	vec2 p = vec2(fract(UV.x), UV.y);
	float line = floor(p.y * 3.0);
	float selected = 1.0 - step(0.5, abs(line - aspect));
	float path = 1.0 - smoothstep(0.055, 0.1, abs(fract(p.y * 3.0) - 0.5));
	float contacts = smoothstep(0.44, 0.46, cos((p.x - 0.08) * 30.0));
	vec3 lamp = line < 0.5 ? vec3(0.83, 0.07, 0.025)
			: line < 1.5 ? vec3(0.9, 0.55, 0.09) : vec3(0.06, 0.71, 0.32);
	ALBEDO = vec3(0.012, 0.018, 0.015) + (path + contacts * step(0.28, path))
			* (vec3(0.046) + lamp * selected * step(0.001, drive.x));
}
