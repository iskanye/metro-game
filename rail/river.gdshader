shader_type spatial;
render_mode unshaded;

uniform sampler2D sky : source_color, filter_linear_mipmap, repeat_enable;

void fragment() {
	vec2 p = (UV - 0.5) * 460.0;
	float swirl = sin(1.33 * p.x + 0.8 * p.y + TIME * 0.54) + sin(p.y - 0.76 * p.x);
	float chop = sin(p.y * 4.1 + p.x + TIME + swirl * 1.7);
	float swell = sin(p.y * 1.7 - 0.41 * p.x + swirl - TIME * 0.85);
	float gust = 1.0 - smoothstep(24.0, 110.0, abs(p.y));
	vec3 normal = normalize(vec3(0.023 * swell, 1.0, (chop + swell) * (0.01 + 0.023 * gust)));
	vec3 ray = reflect(-(mat3(INV_VIEW_MATRIX) * VIEW), normal);
	vec2 uv = vec2(atan(ray.x, ray.z) / TAU, acos(abs(ray.y)) / PI);
	vec3 reflection = textureLod(sky, uv, 2.5).rgb;
	vec3 water = mix(vec3(0.11, 0.17, 0.27), reflection, 0.64 - abs(ray.y) * 0.36);
	float shade = smoothstep(4.0, 11.0, abs(p.y));
	ALBEDO = water * mix(0.42, 1.0, shade);
}
