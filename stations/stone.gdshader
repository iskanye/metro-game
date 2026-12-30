shader_type spatial;

uniform sampler2D finish : source_color, repeat_enable, filter_linear_mipmap;
uniform float contrast = 0.94;
uniform float matte = 0.72;
uniform vec4 facing : source_color = vec4(1.0);

varying float height;

void vertex() {
	height = VERTEX.y;
}

void fragment() {
	vec3 sample_color = texture(finish, UV).rgb;
	float grain = dot(sample_color, vec3(0.35, 0.5, 0.15));
	float dust = 1.0 - smoothstep(0.04, 0.52, height);
	float relief = clamp((grain - 0.39) * contrast, -0.51, 0.48);
	vec3 pigment = mix(facing.rgb, vec3(1.0), smoothstep(4.3, 4.7, height));
	ALBEDO = COLOR.rgb * pigment * (0.95 + relief - dust * 0.17);
	ROUGHNESS = clamp(matte - relief * 0.20 + dust * 0.13, 0.48, 0.96);
}
