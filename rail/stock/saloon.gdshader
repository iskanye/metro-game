shader_type spatial;

uniform sampler2D decking : source_color, repeat_enable, filter_linear_mipmap;
uniform bool timber = false;

varying vec3 local;

void vertex() {
	local = VERTEX;
}

void fragment() {
	float floor_mask = 1.0 - step(0.08, local.y);
	float texture_value = texture(decking, UV).r;
	float wear = 1.0 - smoothstep(0.35, 0.77, abs(local.z));
	float strip = 1.0 - smoothstep(0.006, 0.018, abs(abs(local.z) - 0.565));
	float finish = timber ? 0.55 + 0.96 * texture_value : 0.62 + 0.81 * texture_value;
	float floor_tone = finish * (0.7 + 0.4 * wear) + 0.18 * strip;
	ALBEDO = COLOR.rgb * mix(0.92 + 0.12 * texture_value, floor_tone, floor_mask);
	float polish = timber ? 0.23 : 0.12;
	ROUGHNESS = 0.82 - polish * wear * floor_mask;
}
