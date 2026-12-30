shader_type spatial;

instance uniform vec2 drive = vec2(0.0);

void fragment() {
	vec2 q = (UV - 0.5) * vec2(2.0, -2.0);
	float radius = length(q);
	float aa = clamp(fwidth(radius), 0.006, 0.08);
	float angle = atan(q.x, q.y);
	float index = angle / (PI * 0.75);
	vec3 face = vec3(0.84, 0.795, 0.627) * (1.0 - 0.38 * smoothstep(0.65, 1.0, radius));
	if (abs(index) < 1.02) {
		float major = step(abs(fract(index * 4.0 + 0.5) - 0.5), 0.045);
		float mark = abs(fract(index * 20.0 + 0.5) - 0.5);
		float ticks = (1.0 - smoothstep(0.075, 0.095 + 3.0 * aa, mark))
			* smoothstep(0.76 - major * 0.145, 0.77 - major * 0.145 + aa, radius);
		vec3 ink = index > 0.62 ? vec3(0.76, 0.041, 0.008) : vec3(0.023, 0.03, 0.032);
		face = mix(face, ink, ticks);
	}
	float pressure = smoothstep(0.0, 1.6, drive.x);
	float theta = mix(-2.31, 0.77 + 0.07 * sin(drive.x * 5.0), pressure);
	vec2 direction = vec2(sin(theta), cos(theta));
	float axial = dot(q, direction);
	float crosswise = abs(dot(q, vec2(-direction.y, direction.x)));
	float needle = (1.0 - smoothstep(0.034, 0.035 + aa, crosswise))
		* step(-0.19, axial) * step(axial, 0.81);
	ALBEDO = mix(face, vec3(0.56, 0.025, 0.012), needle);
	ROUGHNESS = 0.42;
}
