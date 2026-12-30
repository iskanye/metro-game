shader_type spatial;

// One UV-mapped steel finish shared by the shell, door leaves and cabs.
uniform sampler2D steel : source_color, repeat_enable, filter_linear_mipmap;
uniform sampler2D grain : repeat_enable, filter_linear_mipmap;

varying float height;

void vertex() {
	height = VERTEX.y;
}

void fragment() {
	float scuffs = texture(steel, UV).r;
	float dust = 1.0 - smoothstep(-0.2, 0.62, height);
	float finish = texture(grain, UV).r;
	ALBEDO = COLOR.rgb * (0.72 + 0.44 * scuffs) * (1.0 - dust * 0.23);
	ROUGHNESS = clamp(0.39 + 0.43 * finish + 0.13 * dust, 0.45, 0.91);
	METALLIC = 0.14;
}
