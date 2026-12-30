shader_type spatial;
render_mode unshaded;

instance uniform vec2 drive = vec2(0.0);
varying vec2 screen;
varying float bank;
varying float key;

void vertex() {
	key = float(VERTEX.y < -0.34);
	vec2 cell = step(vec2(0.0, 0.42), VERTEX.xy);
	screen = (VERTEX.xy - vec2((cell.x - 0.5) * 1.408, cell.y * 0.85)) / vec2(1.141, 0.607);
	bank = cell.x + 2.0 * cell.y;
}

void fragment() {
	// Four low resolution views share a single surface, with no secondary cameras.
	float depth = 1.04 - screen.y;
	float u = abs(screen.x / depth + (bank - 1.5) * 0.085);
	float step_phase = 15.0 / depth + drive.x * (mod(bank, 2.0) - 0.5) * 4.0;
	float tread = mix(0.16, 0.39, smoothstep(0.2, 0.45, fract(step_phase)));
	float luma = mix(tread, 0.078, step(0.22, u));
	luma += 0.52 * (1.0 - smoothstep(0.008, 0.027, abs(u - 0.25)));
	luma *= 0.93 + 0.07 * sin(289.0 * screen.y);
	luma *= 1.0 - dot(screen, screen);
	ALBEDO = vec3(0.016, 0.029, 0.027) + vec3(0.62, 1.0, 0.88) * luma * float(drive.x > 0.0);
	vec3 lamp_color = mix(vec3(0.10, 0.83, 0.68), vec3(1.0, 0.55, 0.13), step(0.001, drive.x));
	ALBEDO = mix(ALBEDO, lamp_color, key);
}
