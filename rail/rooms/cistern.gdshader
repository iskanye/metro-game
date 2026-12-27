shader_type spatial;
render_mode unshaded, cull_disabled;
varying vec3 world;

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 p = world.xz;
	float ripple = sin(6.7 * p.y + sin(p.x * 3.28) + TIME * 1.15);
	ripple += 0.88 * cos(4.31 * (p.x + 0.74 * p.y) + TIME * 1.61);
	ripple += 0.52 * sin(27.27 * p.y + 3.82 * p.x - TIME * 2.4);
	float glint = smoothstep(1.63, 2.58, ripple);
	ALBEDO = vec3(0.023, 0.192, 0.249) * (1.0 + ripple * 0.156) + vec3(0.25, 0.62, 0.64) * glint;
}
