// Loose stones, at most one to a cell of `cell` units, at a jittered point: x is how much of
// this point a stone covers, y how lit its face is from the north-west, z its own tone.
vec3 road_stones(vec2 p, float cell, float chance, float pixel) {
	vec2 q = p / cell;
	ivec2 c = ivec2(floor(q));
	if (cell_hash(c + ivec2(31, 17)) > chance) {
		return vec3(0.0);
	}
	vec2 f = fract(q);
	vec2 centre = 0.3 + vec2(cell_hash(c), cell_hash(c + ivec2(7, 3))) * 0.4;
	float radius = mix(0.12, 0.24, cell_hash(c + ivec2(5, 11)));
	vec2 d = (f - centre) * vec2(1.0, 0.75 + cell_hash(c + ivec2(2, 9)) * 0.5);
	// Some round, some angular, rather than a scatter of identical pebbles.
	float angular = cell_hash(c + ivec2(4, 21));
	float reach = mix(length(d), max(abs(d.x), abs(d.y)) * 1.12, angular * 0.8);
	float soft = pixel / cell * 1.5 + 0.015;
	float covered = 1.0 - smoothstep(radius - soft, radius + soft, reach);
	float lit = clamp(0.55 - dot(d / radius, vec2(0.45, 0.45)), 0.0, 1.0);
	return vec3(covered * (1.0 - smoothstep(0.2, 0.5, pixel / cell)), lit, cell_hash(c + ivec2(13, 29)));
}

vec3 gravel_stones(vec2 p, vec3 bed, float pixel, bool wet_bed) {
	if (wet_bed) {
		vec2 drift = vec2(noise_d(p * 1.2).x, noise_d(p * 1.2 + vec2(3.1, 7.7)).x);
		p += (drift - 0.5) * 0.37;
	}
	for (int layer = 0; layer < 2; layer++) {
		float cell = layer == 0 ? (wet_bed ? 0.46 : 0.3) : (wet_bed ? 0.21 : 0.14);
		vec3 stone = road_stones(p + float(layer) * 17.3, cell, wet_bed ? 0.78 : (layer == 0 ? 0.55 : 0.75), pixel);
		vec3 pebble = mix(vec3(0.44, 0.42, 0.38), vec3(0.64, 0.61, 0.55), stone.z);
		if (wet_bed) {
			pebble = mix(vec3(0.26, 0.20, 0.16), vec3(0.75, 0.41, 0.27), stone.z);
			pebble = mix(pebble, vec3(0.94, 0.79, 0.52), smoothstep(0.52, 0.93, stone.z));
		}
		bed = mix(bed, pebble * (0.85 + stone.y * 0.3), stone.x * 0.85);
	}
	return bed;
}
