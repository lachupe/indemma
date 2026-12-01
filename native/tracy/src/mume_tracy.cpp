#include "mume_tracy.h"

#include <tracy/TracyC.h>

#include <memory>
#include <mutex>
#include <string>
#include <unordered_map>
#include <vector>

using namespace godot;

namespace {
struct Open {
	TracyCZoneCtx ctx;
	String name;
};
thread_local std::vector<Open> zones;
std::mutex plot_names_lock;
std::unordered_map<std::string, std::unique_ptr<std::string>> plot_names;
} // namespace

void MumeTracy::_bind_methods() {
	ClassDB::bind_method(D_METHOD("zone_begin", "name", "source", "text"), &MumeTracy::zone_begin);
	ClassDB::bind_method(D_METHOD("zone_end", "name"), &MumeTracy::zone_end);
	ClassDB::bind_method(D_METHOD("frame_mark"), &MumeTracy::frame_mark);
	ClassDB::bind_method(D_METHOD("message", "text"), &MumeTracy::message);
	ClassDB::bind_method(D_METHOD("plot", "name", "value"), &MumeTracy::plot);
	ClassDB::bind_method(D_METHOD("is_connected"), &MumeTracy::is_connected);
}

void MumeTracy::zone_begin(const String &name, const String &source, const String &text) {
	const CharString n = name.utf8();
	const CharString s = source.utf8();
	const uint64_t location = ___tracy_alloc_srcloc_name(0, s.get_data(), s.length(), n.get_data(), n.length(),
			n.get_data(), n.length(), 0);
	const TracyCZoneCtx ctx = ___tracy_emit_zone_begin_alloc(location, 1);
	if (!text.is_empty()) {
		const CharString t = text.utf8();
		___tracy_emit_zone_text(ctx, t.get_data(), t.length());
	}
	zones.push_back(Open{ ctx, name });
}

bool MumeTracy::zone_end(const String &name) {
	size_t keep = zones.size();
	while (keep > 0 && !name.is_empty() && zones[keep - 1].name != name) {
		keep--;
	}
	if (keep == 0) {
		return false;
	}
	// Zones opened inside `name` and left open (an early return between a begin and its end) end with it.
	while (zones.size() >= keep) {
		___tracy_emit_zone_end(zones.back().ctx);
		zones.pop_back();
	}
	return true;
}

void MumeTracy::frame_mark() {
	___tracy_emit_frame_mark(nullptr);
}

void MumeTracy::message(const String &text) {
	const CharString t = text.utf8();
	___tracy_emit_logString(TracyMessageSeverityInfo, 0, 0, t.length(), t.get_data());
}

void MumeTracy::plot(const String &name, double value) {
	const CharString n = name.utf8();
	const char *kept;
	{
		std::lock_guard<std::mutex> guard(plot_names_lock);
		auto &slot = plot_names[n.get_data()];
		if (!slot) {
			slot = std::make_unique<std::string>(n.get_data());
		}
		kept = slot->c_str();
	}
	___tracy_emit_plot(kept, value);
}

bool MumeTracy::is_connected() const {
	return ___tracy_connected() != 0;
}
