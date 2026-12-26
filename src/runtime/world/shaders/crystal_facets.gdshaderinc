const float CRYSTAL_SCALE = 3.2;
const float CRYSTAL_TILT = 0.5;
const float CRYSTAL_JITTER = 0.7;

vec3 crystal_seed(ivec3 c) {
	return vec3(detail_hash(c), detail_hash(c + ivec3(17, 5, 3)), detail_hash(c + ivec3(7, 23, 11)));
}

vec3 crystal_facet(vec3 p, vec3 surface) {
	vec3 q = p * CRYSTAL_SCALE;
	ivec3 base = ivec3(floor(q - 0.5));
	ivec3 held = base;
	float nearest = 8.0;
	for (int i = 0; i < 8; i++) {
		ivec3 c = base + ivec3(i & 1, (i >> 1) & 1, (i >> 2) & 1);
		vec3 off = vec3(c) + 0.5 + (crystal_seed(c) - 0.5) * CRYSTAL_JITTER - q;
		float away = dot(off, off);
		if (away < nearest) {
			nearest = away;
			held = c;
		}
	}
	vec3 lean = crystal_seed(held + ivec3(31, 41, 47)) * 2.0 - 1.0;
	return normalize(surface + lean * CRYSTAL_TILT);
}
