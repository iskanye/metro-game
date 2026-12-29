shader_type spatial;
render_mode cull_disabled;

// Only the blue enamel of Cab0476 changes. Keep the glass, trim and running gear.
void vertex() {
	if (COLOR.b > 0.32 && COLOR.b > COLOR.r * 2.0) {
		float shade = COLOR.b / 0.55;
		COLOR.rgb = (VERTEX.y > 1.98 ? vec3(0.922, 0.792, 0.573) : vec3(0.659, 0.239, 0.177)) * shade;
	}
}

void fragment() {
	ALBEDO = COLOR.rgb;
	ROUGHNESS = 0.72;
}
