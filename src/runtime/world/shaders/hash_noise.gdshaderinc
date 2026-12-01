#ifndef HASH_NOISE_INC
#define HASH_NOISE_INC
// The one hash of whole numbers the shaders' noises are built on (ARCH.6; it was copied into ten files). The map's positions run
// into the thousands, where a sine hash loses its fractions and repeats in blocks, and differing compilations of one shader round
// a sine of some hundred thousand radians differently; a hash of the lattice corner's integers is the same everywhere. Include it
// before anything that hashes a corner. Its constants, and the CPU twins that reproduce its values bit for bit (LayoutLand,
// ForestBand, RoomCeiling), are one definition: change them together or not at all. gs_hash() of ground_surface.gdshaderinc is
// another hash, on purpose (it makes a hexagon's turn and shift, not a value).

// The hash of the lattice corner `c`, 0 to 1.
float cell_hash(ivec2 c) {
	uint h = (uint(c.x) * 1597334677u) ^ (uint(c.y) * 3812015801u);
	h ^= h >> 15u;
	h *= 2246822519u;
	h ^= h >> 13u;
	return float(h & 16777215u) / 16777215.0;
}

// cell_hash() of the four corners of the lattice cell `c`, (c, c + x, c + y, c + x + y), the same values for less: a corner one
// on in x is the hash's first product plus its factor, so the two first products of each axis are two multiplies instead of eight.
// The noises hash every corner of every cell they read; with a multiply apiece they cost an iGPU several ms a frame (archive:
// perf/igpu-2026-09-30.md (git tag docs-archive-2026-10-21), round 2).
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
