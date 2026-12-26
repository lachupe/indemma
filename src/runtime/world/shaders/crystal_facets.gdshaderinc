const float CRYSTAL_SCALE = 3.2;
const float CRYSTAL_TILT = 0.5;

vec3 crystal_seed(ivec3 c) {
	return vec3(detail_hash(c), detail_hash(c + ivec3(17, 5, 3)), detail_hash(c + ivec3(7, 23, 11)));
}

vec3 crystal_facet(vec3 p, vec3 surface) {
	vec3 q = p * CRYSTAL_SCALE;
	ivec3 base = ivec3(floor(q));
	ivec3 held = base;
	float nearest = 8.0;
	for (int x = -1; x <= 1; x++) {
		for (int y = -1; y <= 1; y++) {
			for (int z = -1; z <= 1; z++) {
				ivec3 c = base + ivec3(x, y, z);
				vec3 off = vec3(c) + crystal_seed(c) - q;
				float away = dot(off, off);
				if (away < nearest) {
					nearest = away;
					held = c;
				}
			}
		}
	}
	vec3 lean = crystal_seed(held + ivec3(31, 41, 47)) * 2.0 - 1.0;
	return normalize(surface + lean * CRYSTAL_TILT);
}
