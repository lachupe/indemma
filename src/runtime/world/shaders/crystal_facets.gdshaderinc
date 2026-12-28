const float CRYSTAL_SCALE = 3.2;
const float CRYSTAL_TILT = 0.5;
const float CRYSTAL_JITTER = 0.7;

vec3 crystal_seed(uvec3 point) {
	uvec3 x = uvec3(point.x) + uvec3(0u, 17u, 7u) * DETAIL_STEP.x;
	uvec3 y = uvec3(point.y) + uvec3(0u, 5u, 23u) * DETAIL_STEP.y;
	uvec3 z = uvec3(point.z) + uvec3(0u, 3u, 11u) * DETAIL_STEP.z;
	return detail_corners(uvec4(x ^ y ^ z, 0u)).xyz;
}

vec3 crystal_facet(vec3 p, vec3 surface) {
	vec3 q = p * CRYSTAL_SCALE;
	ivec3 base = ivec3(floor(q - 0.5));
	uvec3 first = uvec3(base) * DETAIL_STEP;
	uvec3 held = first;
	float nearest = 8.0;
	for (int i = 0; i < 8; i++) {
		ivec3 corner = ivec3(i & 1, (i >> 1) & 1, (i >> 2) & 1);
		uvec3 point = first + uvec3(corner) * DETAIL_STEP;
		vec3 off = vec3(base + corner) + 0.5 + (crystal_seed(point) - 0.5) * CRYSTAL_JITTER - q;
		float away = dot(off, off);
		if (away < nearest) {
			nearest = away;
			held = point;
		}
	}
	vec3 lean = crystal_seed(held + uvec3(31u, 41u, 47u) * DETAIL_STEP) * 2.0 - 1.0;
	return normalize(surface + lean * CRYSTAL_TILT);
}
