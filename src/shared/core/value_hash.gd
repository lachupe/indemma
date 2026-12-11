class_name ValueHash
extends RefCounted

# The client's one definition of each CPU hash behind a noise (ARCH.6): the same on every machine, whole numbers in and out. The
# constants and the vectors that hold this class, bake/shared/noise.py and native/band_body/src/terrain.cpp to each other are the one
# spec data/vocab/hash_noise.json (tests/test_hash_noise_parity.py, tests/hash_noise_parity_smoke.gd, tests/native_bands_smoke.gd).
# A const cannot read the file, so the numbers are written here once and the tests hold them to it. GDScript ints are 64 bits and
# wrap: a product's low 32 bits are the same as in 32-bit arithmetic, so a negative or large factor needs no mask first.

## edge_wander.gdshaderinc's edge_hash(a, b) and its salted forms, 0 to 1: the cell hash of two whole numbers and a salt (0: none).
## The one definition behind TerrainFacts' edge noise, the waterfalls', the lips', the crash's and the cover's hashes.
static func cell(a: int, b: int, salt: int = 0) -> float:
	var h: int = ((a * 1597334677) ^ (b * 3812015801) ^ (salt * 2654435761)) & 0xFFFFFFFF
	h ^= h >> 15
	h = (h * 2246822519) & 0xFFFFFFFF
	h ^= h >> 13
	return float(h & 16777215) / 16777215.0

## The value noise's 31-bit lattice at a point of whole numbers, 0 to 1 (`offset` is added to the sum before it is masked: a salt).
static func lattice(i: int, j: int, offset: int = 0) -> float:
	var h: int = (i * 374761393 + j * 668265263 + offset) & 0x7FFFFFFF
	h = ((h ^ (h >> 13)) * 1274126177) & 0x7FFFFFFF
	return float((h ^ (h >> 16)) & 0xFFFF) / 65535.0

## The hedges' 32-bit lattice, 0 to 1.
static func lattice24(x: int, y: int) -> float:
	var h: int = (x * 374761393 + y * 668265263) & 0xFFFFFFFF
	h = ((h ^ (h >> 13)) * 1274126177) & 0xFFFFFFFF
	h = h ^ (h >> 16)
	return float(h & 0xFFFFFF) / float(0xFFFFFF)

## A smooth value noise of `p`, 0 to 1, on lattice() at the whole points, eased between.
static func noise(p: Vector2) -> float:
	var i: int = floori(p.x)
	var j: int = floori(p.y)
	var f: Vector2 = p - Vector2(i, j)
	f = f * f * (Vector2(3.0, 3.0) - 2.0 * f)
	return lerpf(lerpf(lattice(i, j), lattice(i + 1, j), f.x), lerpf(lattice(i, j + 1), lattice(i + 1, j + 1), f.x), f.y)
