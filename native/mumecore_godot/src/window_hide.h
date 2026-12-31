#pragma once

#include <godot_cpp/classes/ref_counted.hpp>
#include <godot_cpp/core/class_db.hpp>

#include <cstdint>

namespace godot {

class WindowHide : public RefCounted {
	GDCLASS(WindowHide, RefCounted)

protected:
	static void _bind_methods();

public:
	bool hide(int64_t display, int64_t window);
};

} // namespace godot
