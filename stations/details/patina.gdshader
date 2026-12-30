shader_type spatial;
render_mode cull_disabled, depth_draw_never, specular_disabled;

uniform sampler2D finish : source_color, repeat_enable, filter_linear_mipmap;

varying vec2 tile;

void vertex() {
	tile = VERTEX.xz;
}

void fragment() {
	float grain = texture(finish, tile * 2.4).r;
	ALBEDO = COLOR.rgb * (0.85 + grain);
	ROUGHNESS = 0.96;
	ALPHA = UV.x * clamp(0.13 + grain * 1.65, 0.0, 0.83);
}
