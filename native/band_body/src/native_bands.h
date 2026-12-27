#pragma once

#include <godot_cpp/classes/ref_counted.hpp>
#include <godot_cpp/core/class_db.hpp>
#include <godot_cpp/variant/packed_byte_array.hpp>
#include <godot_cpp/variant/packed_int32_array.hpp>
#include <godot_cpp/variant/vector2i.hpp>
#include <godot_cpp/variant/vector3i.hpp>

namespace godot {

class NativeBands : public RefCounted {
	GDCLASS(NativeBands, RefCounted)

protected:
	static void _bind_methods();

public:
	Array tile_arrays(const PackedByteArray &raw, int64_t at, int64_t points, int64_t indices, int64_t layers,
			Vector3i base, int64_t flags, Vector2i uv, Vector2i uv2) const;
	PackedInt32Array tile_order(const PackedByteArray &tiles, int64_t home) const;
	Array tile_groups(const PackedByteArray &rooms, const PackedInt32Array &order, int64_t ground, int64_t trees) const;
	String version() const;
};

}
