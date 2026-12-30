shader_type spatial;
render_mode unshaded;

instance uniform vec2 drive = vec2(0.0);

void fragment() {
	float column = floor(UV.x * 32.0) / 32.0;
	float peak = 0.44 + 0.25 * sin(column * 23.0 + drive.x) + 0.17 * cos(column * 51.0 - drive.x);
	float bars = step(1.0 - peak, UV.y) * step(0.23, fract(UV.x * 32.0));
	vec3 tint = mix(vec3(0.33, 0.25, 0.61), vec3(0.15, 0.6, 0.54), smoothstep(0.1, 0.56, UV.x));
	tint = mix(tint, vec3(0.79, 0.42, 0.12), smoothstep(0.53, 0.93, UV.x));
	ALBEDO = vec3(0.016, 0.023, 0.03) + tint * bars * smoothstep(0.0, 0.5, drive.x);
}
