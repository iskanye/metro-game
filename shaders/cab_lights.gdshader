shader_type spatial;
render_mode unshaded;

uniform bool tail = false;

void vertex() {
	// The Opal surface has headlights below the windscreen, red markers above it
	// and, on the inspection car, an independent amber beacon on the roof.
	bool headlight = VERTEX.y < 1.0;
	bool marker = VERTEX.y > 2.2 && VERTEX.y < 2.4;
	if ((tail && headlight) || (!tail && marker)) {
		COLOR.rgb *= 0.13;
	}
}

void fragment() {
	ALBEDO = COLOR.rgb;
}
