shader_type spatial;
render_mode unshaded;
uniform sampler2D print_image : source_color, filter_linear_mipmap;
void fragment() {
	float frame = floor(TIME * 18.0);
	float weave = sin(frame * 1.32) * 0.0015;
	vec2 uv = clamp((UV - vec2(0.5)) * (0.945 + 0.044 * cos(0.21 * TIME)) + vec2(0.5 + weave, 0.5 - weave), vec2(0.0), vec2(1.0));
	vec3 image = texture(print_image, uv).rgb;
	float paper = dot(image, vec3(0.30, 0.57, 0.13));
	float falloff = 1.0 - 0.82 * dot(UV - vec2(0.5), UV - vec2(0.5));
	vec3 tone = mix(vec3(paper) * vec3(1.25, 1.07, 0.84), image, 0.32);
	ALBEDO = (tone * 1.43 + vec3(0.067, 0.045, 0.026)) * falloff * (1.0 + 0.018 * sin(frame));
}
