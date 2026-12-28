#include "mumecore_godot_node.h"

#include "guard.h"

#include "core/MumeCore.h"
#include "global/IgnoredInput.h"

#include <godot_cpp/variant/utility_functions.hpp>

#include <exception>
#include <stdexcept>
#include <string>
#include <string_view>

namespace godot {

namespace {
// One core per process (MumeCore.h: its settings and timer schedule are globals).
bool g_core_taken = false;

std::string utf8(const String &text) {
	const CharString chars = text.utf8();
	return std::string(chars.get_data(), static_cast<size_t>(chars.length()));
}

String from_utf8(const std::string &text) {
	return String::utf8(text.data(), static_cast<int64_t>(text.size()));
}

PackedByteArray packed(const std::string &bytes) {
	PackedByteArray out;
	out.resize(static_cast<int64_t>(bytes.size()));
	if (!bytes.empty()) {
		memcpy(out.ptrw(), bytes.data(), bytes.size());
	}
	return out;
}
} // namespace

MumeCoreGodot::MumeCoreGodot() {}

void MumeCoreGodot::record_fault(const char *method, const String &why) {
	if (faulted) {
		return;
	}
	faulted = true;
	fault = String(method) + ": " + why;
	UtilityFunctions::push_error("MumeCoreGodot: core fault in ", fault, " (the link closes; the game goes on)");
}

template <typename R, typename F>
R MumeCoreGodot::guarded(const char *method, R fallback, F &&body) {
	return guarded_call([&body]() -> R { return body(); }, [this, method, &fallback](const String &why) -> R {
		record_fault(method, why);
		return fallback;
	});
}

template <typename F>
void MumeCoreGodot::guarded(const char *method, F &&body) {
	guarded(method, true, [&body]() {
		body();
		return true;
	});
}

MumeCoreGodot::~MumeCoreGodot() {
	if (core) {
		core.reset();
		g_core_taken = false;
	}
}

// Made on first use, not in the constructor: Godot may construct a node off the caller's thread or for its defaults, and
// the core pins its "main thread" to the thread that makes it.
mmapper::MumeCore *MumeCoreGodot::get_core() {
	if (core) {
		return core.get();
	}
	if (refused) {
		return nullptr;
	}
	if (g_core_taken) {
		refused = true;
		UtilityFunctions::push_error("MumeCoreGodot: one core per process; another MumeCoreGodot node holds it");
		return nullptr;
	}
	core = std::make_unique<mmapper::MumeCore>(); // may throw: then no core is taken (the caller's guard)
	g_core_taken = true;
	return core.get();
}

mmapper::MumeCore *MumeCoreGodot::stream_core() {
	return faulted ? nullptr : get_core();
}

void MumeCoreGodot::begin_stream() {
	guarded("begin_stream", [this]() {
		faulted = false;
		fault = String();
	});
}

void MumeCoreGodot::connected() {
	guarded("connected", [this]() {
		if (auto *c = stream_core()) {
			c->connected();
		}
	});
}

void MumeCoreGodot::disconnected() {
	guarded("disconnected", [this]() {
		if (auto *c = get_core()) {
			c->disconnected();
		}
	});
}

void MumeCoreGodot::connection_failed(const String &reason) {
	guarded("connection_failed", [this, &reason]() {
		if (auto *c = get_core()) {
			c->connectionFailed(utf8(reason));
		}
	});
}

void MumeCoreGodot::feed_from_mud(const PackedByteArray &bytes) {
	guarded("feed_from_mud", [this, &bytes]() {
		if (bytes.is_empty()) {
			return;
		}
		if (auto *c = stream_core()) {
			c->feedFromMud(std::string_view(reinterpret_cast<const char *>(bytes.ptr()), static_cast<size_t>(bytes.size())));
		}
	});
}

PackedByteArray MumeCoreGodot::take_to_mud() {
	return guarded("take_to_mud", PackedByteArray(), [this]() {
		auto *c = stream_core();
		return c != nullptr ? packed(c->takeToMud()) : PackedByteArray();
	});
}

void MumeCoreGodot::keep_from_mud(bool keep) {
	guarded("keep_from_mud", [this, keep]() {
		if (auto *c = get_core()) {
			c->keepFromMud(keep);
		}
	});
}

PackedByteArray MumeCoreGodot::take_from_mud() {
	return guarded("take_from_mud", PackedByteArray(), [this]() {
		auto *c = get_core();
		return c != nullptr ? packed(c->takeFromMud()) : PackedByteArray();
	});
}

int64_t MumeCoreGodot::from_mud_at() {
	return guarded("from_mud_at", int64_t(-1), [this]() {
		auto *c = get_core();
		return c != nullptr ? int64_t(c->fromMudAt()) : int64_t(-1);
	});
}

bool MumeCoreGodot::take_close_request() {
	return guarded("take_close_request", false, [this]() {
		auto *c = get_core();
		return c != nullptr && c->takeCloseRequest();
	});
}

void MumeCoreGodot::send_from_frontend(const String &name, const String &json) {
	guarded("send_from_frontend", [this, &name, &json]() {
		if (auto *c = stream_core()) {
			c->sendFromFrontend(utf8(name), utf8(json));
		}
	});
}

void MumeCoreGodot::type_line(const String &line) {
	guarded("type_line", [this, &line]() {
		if (auto *c = stream_core()) {
			c->typeLine(utf8(line));
		}
	});
}

Array MumeCoreGodot::take_packages() {
	return guarded("take_packages", Array(), [this]() {
		Array out;
		if (auto *c = stream_core()) {
			for (const auto &package : c->takePackages()) {
				Array pair;
				pair.push_back(from_utf8(package.name));
				pair.push_back(from_utf8(package.json));
				if (!package.cause.empty()) {
					Dictionary origin;
					origin["cause"] = from_utf8(package.cause);
					origin["from"] = package.from;
					origin["to"] = package.to;
					origin["since"] = package.since;
					pair.push_back(origin);
				}
				out.push_back(pair);
			}
		}
		return out;
	});
}

PackedStringArray MumeCoreGodot::take_log() {
	return guarded("take_log", PackedStringArray(), [this]() {
		PackedStringArray out;
		if (auto *c = get_core()) {
			for (const auto &line : c->takeLog()) {
				out.push_back(from_utf8(line));
			}
		}
		return out;
	});
}

void MumeCoreGodot::tick(int64_t now_ms) {
	guarded("tick", [this, now_ms]() {
		if (auto *c = stream_core()) {
			c->tick(now_ms);
		}
	});
}

int64_t MumeCoreGodot::next_timer_due_ms() {
	return guarded("next_timer_due_ms", int64_t(-1), [this]() -> int64_t {
		if (auto *c = get_core()) {
			const auto due = c->nextTimerDueMs();
			return due ? *due : -1;
		}
		return -1;
	});
}

String MumeCoreGodot::load_sync_map(const String &path) {
	return guarded("load_sync_map", String("the core failed loading it"), [this, &path]() -> String {
		auto *c = get_core();
		if (c == nullptr) {
			return "no core";
		}
		std::string error;
		if (c->loadSyncMap(utf8(path), &error)) {
			return String();
		}
		return error.empty() ? String("not loaded") : from_utf8(error);
	});
}

String MumeCoreGodot::take_fault() {
	return guarded("take_fault", String(), [this]() {
		const String out = fault;
		fault = String();
		return out;
	});
}

int64_t MumeCoreGodot::ignored_inputs() {
	return guarded("ignored_inputs", int64_t(-1), []() { return static_cast<int64_t>(ignored_input::total()); });
}

void MumeCoreGodot::simulate_fault(const String &reason) {
	guarded("simulate_fault", [&reason]() { throw std::runtime_error(utf8(reason)); });
}

bool MumeCoreGodot::is_core() {
	return guarded("is_core", false, [this]() { return get_core() != nullptr; });
}

String MumeCoreGodot::version() const {
	return "mumecore_godot 2 (indemma-libs mumecore, ADRs 0170 and 0188)";
}

void MumeCoreGodot::_bind_methods() {
	ClassDB::bind_method(D_METHOD("begin_stream"), &MumeCoreGodot::begin_stream);
	ClassDB::bind_method(D_METHOD("connected"), &MumeCoreGodot::connected);
	ClassDB::bind_method(D_METHOD("disconnected"), &MumeCoreGodot::disconnected);
	ClassDB::bind_method(D_METHOD("connection_failed", "reason"), &MumeCoreGodot::connection_failed);
	ClassDB::bind_method(D_METHOD("feed_from_mud", "bytes"), &MumeCoreGodot::feed_from_mud);
	ClassDB::bind_method(D_METHOD("take_to_mud"), &MumeCoreGodot::take_to_mud);
	ClassDB::bind_method(D_METHOD("keep_from_mud", "keep"), &MumeCoreGodot::keep_from_mud);
	ClassDB::bind_method(D_METHOD("take_from_mud"), &MumeCoreGodot::take_from_mud);
	ClassDB::bind_method(D_METHOD("from_mud_at"), &MumeCoreGodot::from_mud_at);
	ClassDB::bind_method(D_METHOD("take_close_request"), &MumeCoreGodot::take_close_request);
	ClassDB::bind_method(D_METHOD("send_from_frontend", "name", "json"), &MumeCoreGodot::send_from_frontend);
	ClassDB::bind_method(D_METHOD("type_line", "line"), &MumeCoreGodot::type_line);
	ClassDB::bind_method(D_METHOD("take_packages"), &MumeCoreGodot::take_packages);
	ClassDB::bind_method(D_METHOD("take_log"), &MumeCoreGodot::take_log);
	ClassDB::bind_method(D_METHOD("tick", "now_ms"), &MumeCoreGodot::tick);
	ClassDB::bind_method(D_METHOD("next_timer_due_ms"), &MumeCoreGodot::next_timer_due_ms);
	ClassDB::bind_method(D_METHOD("load_sync_map", "path"), &MumeCoreGodot::load_sync_map);
	ClassDB::bind_method(D_METHOD("take_fault"), &MumeCoreGodot::take_fault);
	ClassDB::bind_method(D_METHOD("ignored_inputs"), &MumeCoreGodot::ignored_inputs);
	ClassDB::bind_method(D_METHOD("simulate_fault", "reason"), &MumeCoreGodot::simulate_fault);
	ClassDB::bind_method(D_METHOD("is_core"), &MumeCoreGodot::is_core);
	ClassDB::bind_method(D_METHOD("version"), &MumeCoreGodot::version);
}

} // namespace godot
