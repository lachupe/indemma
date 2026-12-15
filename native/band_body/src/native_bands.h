// NativeBands: the bands' bodies in C++ as GDScript sees them (RoomBands, RoomPlans; the native-bands experiment).
#pragma once

#include <godot_cpp/classes/ref_counted.hpp>
#include <godot_cpp/core/class_db.hpp>
#include <godot_cpp/variant/dictionary.hpp>
#include <godot_cpp/variant/packed_float32_array.hpp>
#include <godot_cpp/variant/packed_float64_array.hpp>
#include <godot_cpp/variant/vector2.hpp>
#include <godot_cpp/variant/packed_byte_array.hpp>
#include <godot_cpp/variant/vector2i.hpp>
#include <godot_cpp/variant/vector3i.hpp>

namespace godot {

class NativeBands : public RefCounted {
	GDCLASS(NativeBands, RefCounted)

protected:
	static void _bind_methods();

public:
	// The band's body into ctx "out" (RoomBands.band_body()), true. Thread-safe: reads ctx and its kit's table, writes ctx
	// "out" (and "style", where a cliff falls back to the rock band as SideKindBands.cliff() does) only. What its frozen
	// copy of the kit's table lacks it says in "out" ("missed", "missing"), as a GDScript body on a worker does.
	bool body(Dictionary ctx) const;
	// The kit's name lists (spec "lists", from the consts of BandGrowth, RoomBands, SideKindBands, NatureKit) and the band numbers
	// to check against C++'s (spec "numbers"), built by NativeBandConfig. "" where body() is ready, else why it is not.
	// Call once, on the main thread, before the first body().
	String configure(Dictionary spec) const;
	// TerrainFacts.ground_height() and drawn_height(), RoomHedges.hedge_noise(), for the tests.
	double ground_height(PackedFloat32Array relief, PackedFloat32Array edge, Vector2 local) const;
	double drawn_height(PackedFloat32Array relief, PackedFloat32Array edge, Vector2 at) const;
	double hedge_noise(Vector2 p) const;
	// The hash definitions of terrain.cpp that data/vocab/hash_noise.json holds (ValueHash.cell(a, b) with no salt, ValueHash.lattice24()).
	double cell_hash(int64_t a, int64_t b) const;
	double lattice24(int64_t x, int64_t y) const;
	// The first `count` draws of RandomNumberGenerator seeded `seed`: randf(), randf_range(-3, 7), randi(), randi_range(1, 5),
	// in turn, for the tests to compare with the engine's.
	PackedFloat64Array rng_draws(int64_t seed, int64_t count) const;
	Array tile_arrays(const PackedByteArray &raw, int64_t at, int64_t points, int64_t indices, int64_t layers,
			Vector3i base, int64_t flags, Vector2i uv, Vector2i uv2) const;
	String version() const;
};

} // namespace godot
