shader_type spatial;
render_mode unshaded, depth_draw_never;

varying vec2 floor_offset;

void vertex() {
	floor_offset = VERTEX.xz;
}

void fragment() {
	// The nearest lamps are about 4 m along the platform and 3 m across.
	vec2 offset = abs(floor_offset);
	float radius = length(offset);
	float contact = 1.0 - smoothstep(0.55, 1.62, radius);
	float edge = abs(dot(offset, vec2(0.6, -0.8)));
	float blur = 0.09 + 0.16 * radius;
	float shade = 1.0 - smoothstep(0.68 - blur, 0.68 + blur, edge);
	ALBEDO = vec3(0.028, 0.016, 0.030);
	ALPHA = 0.36 * contact + 0.21 * shade * (1.0 - smoothstep(0.74, 3.0, radius));
}
