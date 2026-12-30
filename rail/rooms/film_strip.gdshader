shader_type spatial;
render_mode unshaded;

instance uniform vec2 drive = vec2(0.0);

void fragment() {
	float frame = UV.x * 6.0 - floor(drive.x * 12.0) * 0.25;
	float x = fract(frame);
	float edge = abs(UV.y - 0.5);
	float sprocket = step(abs(edge - 0.426), 0.037) * step(0.58, fract(frame * 4.0));
	float gate = step(edge, 0.331) * step(abs(x - 0.5), 0.454);
	float skyline = 0.52 + 0.097 * sin(floor((x + floor(frame) * 0.084) * 9.0) * 6.9);
	float film = 0.12 + 0.52 * step(UV.y, skyline) + 0.23 * step(0.69, UV.y);
	float intensity = 0.055 + 0.945 * smoothstep(0.0, 0.22, drive.x);
	ALBEDO = vec3(0.039, 0.022, 0.01) + vec3(1.0, 0.72, 0.38)
			* (sprocket + gate * film) * intensity;
}
