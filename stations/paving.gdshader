shader_type spatial;

uniform sampler2D paving : source_color, repeat_enable, filter_linear_mipmap;
uniform vec3 tint : source_color;
uniform float repeat_scale;

// Anchor the joints to the station so adjacent slabs meet even around stair openings.
varying vec3 world;

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec3 axis = abs((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz);
	vec2 plane = axis.y > 0.7 ? world.xz : (axis.x > axis.z ? world.zy : world.xy);
	vec3 stone = texture(paving, plane * repeat_scale).rgb;
	float chips = dot(stone, vec3(0.3, 0.6, 0.1));
	vec2 tile = abs(fract(plane * 0.625) - 0.5);
	float seam = smoothstep(0.489, 0.499, max(tile.x, tile.y));
	float fade = 1.0 - smoothstep(4.0, 17.0, length(VERTEX));
	ALBEDO = tint * (0.075 + 0.84 * stone) * (1.0 - seam * fade * 0.24);
	ROUGHNESS = clamp(0.82 - 0.21 * chips + 0.1 * seam, 0.59, 0.95);
}
