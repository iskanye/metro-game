shader_type spatial;
render_mode unshaded, fog_disabled, cull_disabled, depth_draw_never, depth_test_disabled;

uniform sampler2D depth_texture : hint_depth_texture, repeat_disable, filter_nearest;

void vertex() {
	POSITION = vec4(VERTEX.xy, 1.0, 1.0);
}

vec3 view_position(vec2 uv, mat4 inverse_projection) {
	float depth = textureLod(depth_texture, uv, 0.0).r;
	// Compatibility uses OpenGL clip coordinates on all three axes.
	vec4 point = inverse_projection * vec4(vec3(uv, depth) * 2.0 - 1.0, 1.0);
	return point.xyz / point.w;
}

void fragment() {
	vec3 point = view_position(SCREEN_UV, INV_PROJECTION_MATRIX);
	vec3 normal = normalize(cross(dFdx(point), dFdy(point)));
	normal = faceforward(normal, point, normal);
	float occlusion = 0.0;
	if (point.z > -16.0) {
		// Rotate a short spiral per pixel to soften edges without a separate blur pass.
		float angle = TAU * fract(dot(FRAGCOORD.xy, vec2(0.75488, 0.56984)));
		vec2 direction = vec2(cos(angle), sin(angle));
		vec2 scale = vec2(PROJECTION_MATRIX[0][0], PROJECTION_MATRIX[1][1]);
		scale *= 0.5 / max(-point.z, 1.25);
		for (int i = 0; i < 6; i++) {
			vec2 uv = SCREEN_UV + direction * scale * (0.03 + 0.045 * float(i));
			vec3 delta = view_position(uv, INV_PROJECTION_MATRIX) - point;
			float distance_sq = dot(delta, delta);
			float facing = (dot(delta, normal) - 0.006) * inversesqrt(distance_sq + 0.0001);
			occlusion += max(facing - 0.06, 0.0) * max(1.0 - distance_sq * 2.5, 0.0);
			direction = mat2(vec2(-0.73737, 0.67549), vec2(-0.67549, -0.73737)) * direction;
		}
	}
	ALBEDO = vec3(0.024, 0.018, 0.049);
	ALPHA = min(0.44, occlusion * 0.22) * (1.0 - smoothstep(10.0, 16.0, -point.z));
}
