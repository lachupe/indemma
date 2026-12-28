#pragma once

#include <godot_cpp/classes/ref_counted.hpp>
#include <godot_cpp/core/class_db.hpp>

namespace godot {

class HeapTrim : public RefCounted {
	GDCLASS(HeapTrim, RefCounted)

protected:
	static void _bind_methods();

public:
	bool is_supported() const;
	bool trim();
};

} // namespace godot
