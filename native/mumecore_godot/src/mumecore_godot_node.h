// MumeCoreGodot: MMapper's core library (mmapper::MumeCore, indemma-libs mumecore/src/core/MumeCore.h) as a Godot Node (ADR 0170).
// Thin bindings, one call each; the socket to MUME stays GDScript's (src/runtime/session/embedded_core.gd).
//
// No exception leaves a method (FIX.823, ADR 0223): each body runs in guarded(); what throws becomes a core fault. The
// fault's reason is kept (take_fault()), the core refuses MUME's bytes until the next connected(), and CoreTransport
// closes the link with the reason. The game never sees the exception.
//
// One thread: the core is made on the first call (Godot's main thread, where the node is used) and every call must come
// from there; nothing blocks, nothing calls back. One core per process (its settings and timers are process/thread
// globals): a second node refuses with an error and answers nothing.
#pragma once

#include <godot_cpp/classes/node.hpp>
#include <godot_cpp/core/class_db.hpp>
#include <godot_cpp/variant/array.hpp>
#include <godot_cpp/variant/dictionary.hpp>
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
	// A core fault not yet taken (take_fault()), and whether MUME's bytes are refused until the next connected().
	String fault;
	bool faulted = false;

	mmapper::MumeCore *get_core();
	void record_fault(const char *method, const String &why);
	// Runs `body` (which returns R) and returns its result; an exception becomes a core fault and `fallback` is returned.
	template <typename R, typename F>
	R guarded(const char *method, R fallback, F &&body);
	template <typename F>
	void guarded(const char *method, F &&body);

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
	void keep_from_mud(bool keep);
	PackedByteArray take_from_mud();
	int64_t from_mud_at();
	bool take_close_request();

	// The caller as the driving frontend.
	void send_from_frontend(const String &name, const String &json);
	void type_line(const String &line);
	// Each package [name, json]: the WebSocket frame `name + " " + json`, its JSON text not parsed (the caller parses it
	// the way MumeLink.receive() does, so numbers and errors are the wire's). While MUME's bytes are kept a third element
	// says what made it: {cause, from, to, since}, places in those bytes (indemma-libs global/MudOrigin.h).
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

	// The last core fault's reason since the last call ("method: what"), "" for none; taking it clears it.
	String take_fault();
	// How many inputs from MUME the core ignored instead of failing (indemma-libs global/IgnoredInput.h), process-wide.
	int64_t ignored_inputs();
	// The test seam: throws inside the guard, as a failing core call would (FIX.823's smoke).
	void simulate_fault(const String &reason);

	// Whether this node holds the process's core (false: another node had it first).
	bool is_core();
	String version() const;
};

} // namespace godot
