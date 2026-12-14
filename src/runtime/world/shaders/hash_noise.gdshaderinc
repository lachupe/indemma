#ifndef HASH_NOISE_INC
#define HASH_NOISE_INC

float cell_hash(ivec2 c) {
	uint h = (uint(c.x) * 1597334677u) ^ (uint(c.y) * 3812015801u);
	h ^= h >> 15u;
	h *= 2246822519u;
	h ^= h >> 13u;
	return float(h & 16777215u) / 16777215.0;
}

vec4 lattice_hash(ivec2 c) {
	uint x0 = uint(c.x) * 1597334677u;
	uint y0 = uint(c.y) * 3812015801u;
	uint x1 = x0 + 1597334677u;
	uint y1 = y0 + 3812015801u;
	uvec4 h = uvec4(x0 ^ y0, x1 ^ y0, x0 ^ y1, x1 ^ y1);
	h ^= h >> uvec4(15u);
	h *= uvec4(2246822519u);
	h ^= h >> uvec4(13u);
	return vec4(h & uvec4(16777215u)) / 16777215.0;
}
#endif
