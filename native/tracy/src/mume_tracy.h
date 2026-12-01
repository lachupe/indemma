// MumeTracy: Tracy's C API for GDScript (src/shared/core/prof.gd is the one caller). Zones nest per thread.
#pragma once

#include <godot_cpp/classes/ref_counted.hpp>
#include <godot_cpp/core/class_db.hpp>
#include <godot_cpp/variant/string.hpp>

namespace godot {

class MumeTracy : public RefCounted {
	GDCLASS(MumeTracy, RefCounted)

protected:
	static void _bind_methods();

public:
	// A zone named `name` on this thread, until the matching zone_end(); `source` (a script path) shows as its file,
	// `text` (may be empty) as the zone's text.
	void zone_begin(const String &name, const String &source, const String &text);
	// Ends this thread's innermost zone named `name` (the innermost of all when `name` is empty) and any zone left open
	// inside it; returns false and ends nothing where no zone of that name is open, so an end without its begin cannot
	// close the caller's zone.
	bool zone_end(const String &name);
	// One frame of the main loop (prof.gd calls it after each draw).
	void frame_mark();
	// A line on the timeline (a phase starting, a room id).
	void message(const String &text);
	// A value over time; names are kept for the run (Tracy keeps the pointer).
	void plot(const String &name, double value);
	bool is_connected() const;
};

} // namespace godot
