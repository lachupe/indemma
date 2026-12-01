#include "mumecore_godot_node.h"

#include "core/MumeCore.h"

#include <godot_cpp/variant/utility_functions.hpp>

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
} // namespace

MumeCoreGodot::MumeCoreGodot() {}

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
	g_core_taken = true;
	core = std::make_unique<mmapper::MumeCore>();
	return core.get();
}

void MumeCoreGodot::connected() {
	if (auto *c = get_core()) {
		c->connected();
	}
}

void MumeCoreGodot::disconnected() {
	if (auto *c = get_core()) {
		c->disconnected();
	}
}

void MumeCoreGodot::connection_failed(const String &reason) {
	if (auto *c = get_core()) {
		c->connectionFailed(utf8(reason));
	}
}

void MumeCoreGodot::feed_from_mud(const PackedByteArray &bytes) {
	if (bytes.is_empty()) {
		return;
	}
	if (auto *c = get_core()) {
		c->feedFromMud(std::string_view(reinterpret_cast<const char *>(bytes.ptr()), static_cast<size_t>(bytes.size())));
	}
}

PackedByteArray MumeCoreGodot::take_to_mud() {
	PackedByteArray out;
	if (auto *c = get_core()) {
		const std::string bytes = c->takeToMud();
		out.resize(static_cast<int64_t>(bytes.size()));
		if (!bytes.empty()) {
			memcpy(out.ptrw(), bytes.data(), bytes.size());
		}
	}
	return out;
}

bool MumeCoreGodot::take_close_request() {
	auto *c = get_core();
	return c != nullptr && c->takeCloseRequest();
}

void MumeCoreGodot::send_from_frontend(const String &name, const String &json) {
	if (auto *c = get_core()) {
		c->sendFromFrontend(utf8(name), utf8(json));
	}
}

void MumeCoreGodot::type_line(const String &line) {
	if (auto *c = get_core()) {
		c->typeLine(utf8(line));
	}
}

Array MumeCoreGodot::take_packages() {
	Array out;
	if (auto *c = get_core()) {
		for (const auto &package : c->takePackages()) {
			Array pair;
			pair.push_back(from_utf8(package.name));
			pair.push_back(from_utf8(package.json));
			out.push_back(pair);
		}
	}
	return out;
}

PackedStringArray MumeCoreGodot::take_log() {
	PackedStringArray out;
	if (auto *c = get_core()) {
		for (const auto &line : c->takeLog()) {
			out.push_back(from_utf8(line));
		}
	}
	return out;
}

void MumeCoreGodot::tick(int64_t now_ms) {
	if (auto *c = get_core()) {
		c->tick(now_ms);
	}
}

int64_t MumeCoreGodot::next_timer_due_ms() {
	if (auto *c = get_core()) {
		const auto due = c->nextTimerDueMs();
		return due ? *due : -1;
	}
	return -1;
}

String MumeCoreGodot::load_sync_map(const String &path) {
	auto *c = get_core();
	if (c == nullptr) {
		return "no core";
	}
	std::string error;
	if (c->loadSyncMap(utf8(path), &error)) {
		return String();
	}
	return error.empty() ? String("not loaded") : from_utf8(error);
}

bool MumeCoreGodot::is_core() {
	return get_core() != nullptr;
}

String MumeCoreGodot::version() const {
	return "mumecore_godot 2 (indemma-libs mumecore, ADRs 0170 and 0188)";
}

void MumeCoreGodot::_bind_methods() {
	ClassDB::bind_method(D_METHOD("connected"), &MumeCoreGodot::connected);
	ClassDB::bind_method(D_METHOD("disconnected"), &MumeCoreGodot::disconnected);
	ClassDB::bind_method(D_METHOD("connection_failed", "reason"), &MumeCoreGodot::connection_failed);
	ClassDB::bind_method(D_METHOD("feed_from_mud", "bytes"), &MumeCoreGodot::feed_from_mud);
	ClassDB::bind_method(D_METHOD("take_to_mud"), &MumeCoreGodot::take_to_mud);
	ClassDB::bind_method(D_METHOD("take_close_request"), &MumeCoreGodot::take_close_request);
	ClassDB::bind_method(D_METHOD("send_from_frontend", "name", "json"), &MumeCoreGodot::send_from_frontend);
	ClassDB::bind_method(D_METHOD("type_line", "line"), &MumeCoreGodot::type_line);
	ClassDB::bind_method(D_METHOD("take_packages"), &MumeCoreGodot::take_packages);
	ClassDB::bind_method(D_METHOD("take_log"), &MumeCoreGodot::take_log);
	ClassDB::bind_method(D_METHOD("tick", "now_ms"), &MumeCoreGodot::tick);
	ClassDB::bind_method(D_METHOD("next_timer_due_ms"), &MumeCoreGodot::next_timer_due_ms);
	ClassDB::bind_method(D_METHOD("load_sync_map", "path"), &MumeCoreGodot::load_sync_map);
	ClassDB::bind_method(D_METHOD("is_core"), &MumeCoreGodot::is_core);
	ClassDB::bind_method(D_METHOD("version"), &MumeCoreGodot::version);
}

} // namespace godot
