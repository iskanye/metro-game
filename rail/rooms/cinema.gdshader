shader_type spatial;
render_mode unshaded, cull_disabled;

float hash(float n) {
	return fract(sin(n * 56.148) * 950.13);
}

float rect(vec2 p, vec2 c, vec2 s) {
	return step(abs(p.x - c.x), s.x) * step(abs(p.y - c.y), s.y);
}

void fragment() {
	// Hand-cranked film of the last suburban train crossing the river.
	float f = floor(TIME * 18.0);
	float t = f / 18.0;
	vec2 p = vec2(UV.x * 2.0, 1.0 - UV.y);
	p += 0.0026 * vec2(hash(f), hash(f + 1.0));
	float y = p.y;
	if (y < 0.23) {
		p.y = 0.46 - y + 0.006 * cos(y * 338.0 + f * 0.19);
		p.x += sin(y * 157.0 + f * 0.22) * 0.012;
	}
	float k = 1.03 - 0.63 * p.y;
	k += 0.61 * step(length(p - vec2(1.43, 0.736)), 0.118);
	vec2 cloud = vec2(fract(0.7 * p.x + 0.012 * t), p.y);
	k += 0.1 * (step(length((cloud - vec2(0.42, 0.79)) * vec2(1.0, 8.0)), 0.27) + step(length((cloud - vec2(0.51, 0.801)) * vec2(1.0, 6.0)), 0.15));
	vec2 town = vec2(p.x * 8.6, p.y * 22.0);
	if (p.y < 0.39 + 0.205 * hash(floor(town.x))) {
		k = 0.34 + 0.13 * hash(floor(town.x));
		if (fract(town.x * 4.0) < 0.42 && fract(town.y) < 0.37 && hash(floor(town.x * 4.0) + floor(town.y) * 124.0) < 0.51) {
			k = 0.94;
		}
	}
	float rail = abs(fract(2.4 * p.x) - 0.5);
	if (p.y < 0.334 && (p.y > 0.311 - 0.42 * rail * rail || rail > 0.462)) {
		k = 0.088;
	}
	vec2 coach = vec2(mod(p.x - t * 0.53, 6.0), p.y);
	if (coach.x < 2.4) {
		coach.x = fract(coach.x * 2.5);
		k = mix(k, 0.123, rect(coach, vec2(0.5, 0.408), vec2(0.485, 0.062)));
		k = mix(k, 0.8, rect(coach, vec2(0.5, 0.374), vec2(0.48, 0.004)));
		if (coach.x > 0.041 && coach.x < 0.96 && abs(coach.y - 0.426) < 0.022 && fract(coach.x * 9.0) > 0.23) {
			k = 0.94;
		}
		if (abs(abs(coach.x - 0.5) - 0.355) < 0.098 && coach.y < 0.373 && coach.y > 0.332) {
			k = 0.081;
		}
	}
	if (y < 0.23) {
		k = 0.21 + 0.54 * k + sin(371.0 * y + t) * 0.038;
	}
	k *= 1.0 - 0.46 * dot(UV - vec2(0.5), UV - vec2(0.5));
	k += (hash(dot(floor(p * 580.0), vec2(73.0, 111.0)) + f) - 0.5) * 0.128;
	k += 0.055 * hash(f);
	ALBEDO = vec3(1.0, 0.864, 0.647) * k;
}
