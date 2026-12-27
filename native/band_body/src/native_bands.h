// NativeBands: the room tiles' mesh arrays unpacked in C++ as GDScript sees them (RoomFill).
#pragma once

#include <godot_cpp/classes/ref_counted.hpp>
#include <godot_cpp/core/class_db.hpp>
#include <godot_cpp/variant/packed_byte_array.hpp>
#include <godot_cpp/variant/vector2i.hpp>
#include <godot_cpp/variant/vector3i.hpp>

namespace godot {

class NativeBands : public RefCounted {
	GDCLASS(NativeBands, RefCounted)

protected:
	static void _bind_methods();

public:
	PackedByteArray minimap_edges(const PackedInt32Array &cells, const PackedByteArray &sides, const PackedInt32Array &arcs) const;
	Array tile_arrays(const PackedByteArray &raw, int64_t at, int64_t points, int64_t indices, int64_t layers,
			Vector3i base, int64_t flags, Vector2i uv, Vector2i uv2) const;
	String version() const;
};

} // namespace godot
