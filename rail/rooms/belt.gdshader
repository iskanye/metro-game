shader_type spatial;

uniform sampler2D rubber : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D relief : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D grain : filter_linear_mipmap_anisotropic, repeat_enable;
// Machine time (s) and displacement of the parcels (m).
instance uniform vec2 drive = vec2(0.0);

void fragment() {
	// U follows the complete 19.884 m loop around both end drums.
	vec2 p = vec2((UV.x - drive.y) / 0.9942, UV.y);
	vec3 base = texture(rubber, p).rgb;
	float edge = abs(p.y - 0.5);
	float wear = texture(grain, p).r;
	float seam = abs(fract(p.x + edge * 0.35) - 0.5);
	float aa = max(fwidth(p.x), 0.002);
	float stripe = 1.0 - smoothstep(0.013, 0.013 + aa, abs(edge - 0.438));
	stripe *= smoothstep(0.09, 0.12, seam);
	float fold = 1.0 - smoothstep(0.004, 0.007 + aa, seam);
	vec3 paint = vec3(0.68, 0.36, 0.07) * (0.36 + wear);
	ALBEDO = mix(base * vec3(1.05, 1.15, 1.24), paint, stripe * 0.84) * (1.0 - 0.68 * fold);
	ROUGHNESS = 0.64 + 0.3 * wear;
	SPECULAR = 0.22;
	NORMAL_MAP = texture(relief, p).rgb;
	NORMAL_MAP_DEPTH = 0.5;
}
