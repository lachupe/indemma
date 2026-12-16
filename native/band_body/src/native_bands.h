#pragma once

#include <godot_cpp/classes/ref_counted.hpp>
#include <godot_cpp/core/class_db.hpp>
#include <godot_cpp/variant/dictionary.hpp>
#include <godot_cpp/variant/packed_float32_array.hpp>
#include <godot_cpp/variant/packed_int32_array.hpp>
#include <godot_cpp/variant/packed_vector3_array.hpp>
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
	bool body(Dictionary ctx) const;
	String configure(Dictionary spec) const;
	double ground_height(PackedFloat32Array relief, PackedFloat32Array edge, Vector2 local) const;
	double drawn_height(PackedFloat32Array relief, PackedFloat32Array edge, Vector2 at) const;
	double hedge_noise(Vector2 p) const;
	double cell_hash(int64_t a, int64_t b) const;
	double lattice24(int64_t x, int64_t y) const;
	PackedFloat64Array rng_draws(int64_t seed, int64_t count) const;
	Array tile_arrays(const PackedByteArray &raw, int64_t at, int64_t points, int64_t indices, int64_t layers,
			Vector3i base, int64_t flags, Vector2i uv, Vector2i uv2) const;
	Dictionary model_levels(const PackedVector3Array &points, const PackedVector3Array &normals,
			const PackedInt32Array &indices, double cell, int64_t count, double share, bool facing) const;
	String version() const;
};

} // namespace godot
