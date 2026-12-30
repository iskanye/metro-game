shader_type spatial;
render_mode unshaded;

varying vec2 panel;

void vertex() {
	panel = VERTEX.xz;
}

void fragment() {
	// Suppress the narrow ribs when they fall below a pixel.
	float fin = panel.x * 36.0;
	float ribs = (1.0 - smoothstep(0.17, 0.52, fwidth(fin))) * cos(TAU * fin);
	float edge = smoothstep(0.13, 0.22, abs(panel.y));
	ALBEDO = COLOR.rgb * (0.96 + 0.06 * ribs - 0.19 * edge);
}
