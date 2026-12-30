shader_type spatial;

uniform sampler2D fabric : source_color, repeat_enable, filter_linear_mipmap;
uniform sampler2D relief : hint_normal, repeat_enable, filter_linear_mipmap;
uniform float grain = 0.45;

varying float contact;

void vertex() {
	contact = smoothstep(0.37, 0.57, VERTEX.y);
}

void fragment() {
	float fibres = dot(texture(fabric, UV).rgb, vec3(0.54, 0.33, 0.13));
	ALBEDO = COLOR.rgb * (0.84 + 0.16 * contact) * (0.72 + 0.74 * fibres);
	NORMAL_MAP = texture(relief, UV).rgb;
	NORMAL_MAP_DEPTH = grain;
	ROUGHNESS = 0.85 - fibres * 0.17;
}
