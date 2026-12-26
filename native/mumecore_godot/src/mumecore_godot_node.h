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
	String fault;
	bool faulted = false;

	mmapper::MumeCore *get_core();
	mmapper::MumeCore *stream_core();
	void record_fault(const char *method, const String &why);
	template <typename R, typename F>
	R guarded(const char *method, R fallback, F &&body);
	template <typename F>
	void guarded(const char *method, F &&body);

protected:
	static void _bind_methods();

public:
	MumeCoreGodot();
	~MumeCoreGodot() override;

	void begin_stream();
	void connected();
	void disconnected();
	void connection_failed(const String &reason);
	void feed_from_mud(const PackedByteArray &bytes);
	PackedByteArray take_to_mud();
	void keep_from_mud(bool keep);
	PackedByteArray take_from_mud();
	int64_t from_mud_at();
	bool take_close_request();

	void send_from_frontend(const String &name, const String &json);
	void type_line(const String &line);
	Array take_packages();
	PackedStringArray take_log();

	void tick(int64_t now_ms);
	int64_t next_timer_due_ms();

	String load_sync_map(const String &path);

	String take_fault();
	int64_t ignored_inputs();
	void simulate_fault(const String &reason);

	bool is_core();
	String version() const;
};

} // namespace godot
