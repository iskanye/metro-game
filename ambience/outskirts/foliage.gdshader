shader_type spatial;
render_mode cull_disabled, specular_disabled;

uniform sampler2D sprig : source_color, filter_linear_mipmap, repeat_disable;
uniform sampler2D bark : source_color, filter_linear_mipmap, repeat_enable;

void fragment() {
	// Vertex alpha tags the folded leaf cards so the whole tree shares one surface.
	if (COLOR.a > 0.5) {
		vec4 leaves = texture(sprig, UV);
		ALBEDO = COLOR.rgb * (0.25 + 0.84 * leaves.r);
		NORMAL = normalize(mix(FRONT_FACING ? NORMAL : -NORMAL, VIEW, 0.42));
		ALPHA = leaves.a;
	} else {
		ALBEDO = COLOR.rgb * (0.71 + texture(bark, UV).r * 0.62);
		ALPHA = 1.0;
	}
	ROUGHNESS = 1.0;
	ALPHA_SCISSOR_THRESHOLD = 0.43;
}
