// MumeCoreGodot: MMapper's core library (mmapper::MumeCore, indemma-libs mumecore/src/core/MumeCore.h) as a Godot Node (ADR 0170).
// Thin bindings, one call each; the socket to MUME stays GDScript's (src/runtime/session/embedded_core.gd).
//
// One thread: the core is made on the first call (Godot's main thread, where the node is used) and every call must come
// from there; nothing blocks, nothing calls back. One core per process (its settings and timers are process/thread
// globals): a second node refuses with an error and answers nothing.
#pragma once

#include <godot_cpp/classes/node.hpp>
#include <godot_cpp/core/class_db.hpp>
#include <godot_cpp/variant/array.hpp>
#include <godot_cpp/variant/packed_byte_array.hpp>
#include <godot_cpp/variant/string.hpp>

#include <memory>

namespace mmapper {
class MumeCore; // the core's own class, mmapper::MumeCore (indemma-libs)
}

namespace godot {

class MumeCoreGodot : public Node {
	GDCLASS(MumeCoreGodot, Node)

	std::unique_ptr<mmapper::MumeCore> core;
	bool refused = false;

	mmapper::MumeCore *get_core();

protected:
	static void _bind_methods();

public:
	MumeCoreGodot();
	~MumeCoreGodot() override;

	// The caller's connection to MUME.
	void connected();
	void disconnected();
	void connection_failed(const String &reason);
	void feed_from_mud(const PackedByteArray &bytes);
	PackedByteArray take_to_mud();
	bool take_close_request();

	// The caller as the driving frontend.
	void send_from_frontend(const String &name, const String &json);
	void type_line(const String &line);
	// Each package [name, json]: the WebSocket frame `name + " " + json`, its JSON text not parsed (the caller parses it
	// the way MumeLink.receive() does, so numbers and errors are the wire's).
	Array take_packages();
	// The core's own log lines (what mmapper-core prints to stderr).
	PackedStringArray take_log();

	// Time: the caller's monotonic clock in ms (Time.get_ticks_msec()).
	void tick(int64_t now_ms);
	// When the next timer is due, in the clock tick() is given; -1 for none.
	int64_t next_timer_due_ms();

	// The host's map for the position sync (FEAT.414; MMapper's src/frontend/FrontendSync.h has the file's format): an
	// absolute file path. "" when loaded, else why not (the map loaded before stays).
	String load_sync_map(const String &path);

	// Whether this node holds the process's core (false: another node had it first).
	bool is_core();
	String version() const;
};

} // namespace godot
