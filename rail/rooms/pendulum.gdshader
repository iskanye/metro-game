shader_type spatial;

instance uniform vec2 drive = vec2(0.0);

void vertex() {
	// The pivot is the origin of the escapement, separate from the fixed bracket.
	float angle = 0.27 * sin(PI * drive.x);
	float c = cos(angle);
	float s = sin(angle);
	mat2 swing = mat2(vec2(c, s), vec2(-s, c));
	VERTEX.xy = swing * VERTEX.xy;
	NORMAL.xy = swing * NORMAL.xy;
}

void fragment() {
	ALBEDO = COLOR.rgb * (0.86 + 0.046 * sin(UV.y * 220.0));
	METALLIC = 0.51;
	ROUGHNESS = 0.46;
}
