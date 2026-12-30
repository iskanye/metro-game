shader_type spatial;
render_mode unshaded;

instance uniform vec2 drive = vec2(0.0);
varying float lamp;
varying float key;

void vertex() {
	key = float(VERTEX.y < 0.31);
	lamp = floor(VERTEX.x / 0.221 + 3.0);
}

void fragment() {
	float gate = floor(mod(drive.x * 2.0, 6.0));
	vec3 tint = mix(vec3(0.1, 0.68, 0.42), vec3(1.0, 0.46, 0.09), step(0.072, drive.y));
	ALBEDO = vec3(0.04, 0.085, 0.078) + tint * float(drive.x > 0.0 && gate == lamp);
	vec3 lamp_color = mix(vec3(0.10, 0.83, 0.68), vec3(1.0, 0.55, 0.13), step(0.001, drive.x));
	ALBEDO = mix(ALBEDO, lamp_color, key);
}
