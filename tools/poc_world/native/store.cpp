#include <gdextension_interface.h>
#include <malloc.h>
#include <cstdio>
#include <cstdlib>
#include <cstring>
#include <algorithm>
#include <vector>
#include <godot_cpp/classes/ref_counted.hpp>
#include <godot_cpp/core/class_db.hpp>
#include <godot_cpp/core/defs.hpp>
#include <godot_cpp/godot.hpp>
using namespace godot;
template <class T, class A> static void fill(std::vector<T> &to, const A &from) { to.assign(from.ptr(), from.ptr() + from.size()); }
class WorldStorePoc : public RefCounted {
	GDCLASS(WorldStorePoc, RefCounted)
	std::vector<int32_t> number, x, y, z, exit_from, target_from, target, cell_room; std::vector<int64_t> cell_key; std::vector<uint8_t> terrain, dir, bits;
	int32_t find(const String &id) const { int64_t v = 0; const char32_t *p = id.ptr(); int64_t n = id.length(); for (int64_t i = 0; i < n; i++) v = v * 10 + (p[i] - '0'); return v < (int64_t)number.size() ? number[v] : -1; }
protected:
	static void _bind_methods() {
		ClassDB::bind_method(D_METHOD("take", "columns"), &WorldStorePoc::take);
		ClassDB::bind_method(D_METHOD("terrain_of", "id"), &WorldStorePoc::terrain_of);
		ClassDB::bind_method(D_METHOD("terrain_at", "n"), &WorldStorePoc::terrain_at);
		ClassDB::bind_method(D_METHOD("count_terrain", "rooms", "kind"), &WorldStorePoc::count_terrain);
		ClassDB::bind_method(D_METHOD("gather", "n"), &WorldStorePoc::gather);
		ClassDB::bind_method(D_METHOD("gather_all", "rooms"), &WorldStorePoc::gather_all);
		ClassDB::bind_method(D_METHOD("flood", "start", "most"), &WorldStorePoc::flood);
		ClassDB::bind_method(D_METHOD("scan", "kind", "level"), &WorldStorePoc::scan);
		ClassDB::bind_method(D_METHOD("window", "cx", "cy", "cz", "r"), &WorldStorePoc::window);
		ClassDB::bind_method(D_METHOD("heap_in_use"), &WorldStorePoc::heap_in_use);
	}
public:
	void take(const Dictionary &c) {
		fill(number, PackedInt32Array(c["number_of"])); fill(x, PackedInt32Array(c["x"])); fill(y, PackedInt32Array(c["y"])); fill(z, PackedInt32Array(c["z"]));
		fill(exit_from, PackedInt32Array(c["exit_from"])); fill(target_from, PackedInt32Array(c["target_from"])); fill(target, PackedInt32Array(c["target"]));
		fill(cell_room, PackedInt32Array(c["cell_room"])); fill(cell_key, PackedInt64Array(c["cell_key"]));
		fill(terrain, PackedByteArray(c["terrain"])); fill(dir, PackedByteArray(c["exit_dir"])); fill(bits, PackedByteArray(c["exit_bits"]));
	}
	int64_t terrain_of(const String &id) const { int32_t n = find(id); return n < 0 ? -1 : terrain[n]; }
	int64_t terrain_at(int64_t n) const { return n >= 0 && n < (int64_t)terrain.size() ? terrain[n] : -1; }
	int64_t count_terrain(const PackedInt32Array &r, int64_t kind) const { int64_t c = 0; const int32_t *p = r.ptr(); for (int64_t i = 0; i < r.size(); i++) c += terrain[p[i]] == kind; return c; }
	int64_t gather(int64_t n) const {
		if (n < 0 || n >= (int64_t)terrain.size()) return 0;
		int64_t s = x[n] + 3 * y[n] + 7 * z[n];
		for (int32_t k = exit_from[n]; k < exit_from[n + 1]; k++) { s += dir[k] + (bits[k] & 1); for (int32_t t = target_from[k]; t < target_from[k + 1]; t++) if (target[t] >= 0) s += terrain[target[t]] == terrain[n]; }
		return s;
	}
	int64_t gather_all(const PackedInt32Array &r) const { int64_t s = 0; const int32_t *p = r.ptr(); for (int64_t i = 0; i < r.size(); i++) s += gather(p[i]); return s; }
	PackedInt32Array flood(int64_t start, int64_t most) const {
		std::vector<uint8_t> seen(terrain.size()); std::vector<int32_t> q; q.reserve(most); q.push_back(start); seen[start] = 1;
		for (size_t h = 0; h < q.size() && (int64_t)q.size() < most; h++) for (int32_t k = exit_from[q[h]]; k < exit_from[q[h] + 1]; k++) for (int32_t t = target_from[k]; t < target_from[k + 1]; t++) { int32_t g = target[t]; if (g >= 0 && !seen[g] && (int64_t)q.size() < most) { seen[g] = 1; q.push_back(g); } }
		PackedInt32Array out; out.resize(q.size()); memcpy(out.ptrw(), q.data(), q.size() * 4); return out;
	}
	int64_t scan(int64_t kind, int64_t level) const { int64_t c = 0; for (size_t i = 0; i < terrain.size(); i++) c += terrain[i] == kind && z[i] == level; return c; }
	PackedInt32Array window(int64_t cx, int64_t cy, int64_t cz, int64_t r) const {
		PackedInt32Array out;
		for (int64_t yy = cy - r; yy <= cy + r; yy++) { int64_t lo = ((cz + 1024) << 40) | ((yy + 524288) << 20) | (cx - r + 524288), hi = lo + 2 * r; for (auto it = std::lower_bound(cell_key.begin(), cell_key.end(), lo); it != cell_key.end() && *it <= hi; ++it) out.push_back(cell_room[it - cell_key.begin()]); }
		return out;
	}
	int64_t heap_in_use() const {
		char *s = nullptr; size_t n = 0; FILE *f = open_memstream(&s, &n); malloc_info(0, f); fclose(f);
		char *end = s; for (char *p = s; (p = strstr(p, "</heap>")); p++) end = p;
		auto num = [&](const char *tag, const char *attr) { char *p = strstr(end, tag); if (!p) return (long long)0; p = strstr(p, attr); return p ? atoll(p + strlen(attr)) : 0LL; };
		long long v = num("<system type=\"current\"", "size=\"") - num("<total type=\"fast\"", "size=\"") - num("<total type=\"rest\"", "size=\"") + num("<total type=\"mmap\"", "size=\"");
		::free(s); return v;
	}
};
static void up(ModuleInitializationLevel l) { if (l == MODULE_INITIALIZATION_LEVEL_SCENE) GDREGISTER_CLASS(WorldStorePoc); }
static void down(ModuleInitializationLevel) {}
extern "C" GDExtensionBool GDE_EXPORT world_store_poc_init(GDExtensionInterfaceGetProcAddress g, const GDExtensionClassLibraryPtr lib, GDExtensionInitialization *i) {
	GDExtensionBinding::InitObject o(g, lib, i); o.register_initializer(up); o.register_terminator(down); o.set_minimum_library_initialization_level(MODULE_INITIALIZATION_LEVEL_SCENE); return o.init();
}
