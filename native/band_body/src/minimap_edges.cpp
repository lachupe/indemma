#include "native_bands.h"

namespace godot {

PackedByteArray NativeBands::minimap_edges(const PackedInt32Array &cells, const PackedByteArray &sides,
		const PackedInt32Array &arcs) const {
	constexpr uint8_t open = 0, wall = 1, door = 2, hidden = 3;
	constexpr int dx[] = {-1, 0, 1, 0};
	constexpr int dy[] = {0, 1, 0, -1};
	const int64_t rooms = cells.size() / 3;
	if (cells.size() % 3 || sides.size() != rooms * 4 || arcs.size() % 2)
		return {};
	PackedByteArray result;
	if (result.resize(sides.size()) != 0)
		return {};
	const auto *own = sides.ptr();
	const auto *pos = cells.ptr();
	const auto *links = arcs.ptr();
	auto *merged = result.ptrw();
	for (int64_t i = 0; i < sides.size(); ++i) {
		if (own[i] > hidden)
			return {};
		merged[i] = own[i] == hidden ? wall : own[i];
	}
	for (int64_t i = 0; i < arcs.size(); i += 2) {
		const int64_t from = links[i], to = links[i + 1];
		if (from < 0 || from >= sides.size() || to < 0 || to >= rooms)
			return {};
		const int side = from % 4;
		const int64_t back = to * 4 + (side + 2) % 4;
		if (own[back] == hidden || (own[from] != open && own[from] != door))
			continue;
		const auto *a = pos + (from / 4) * 3;
		const auto *b = pos + to * 3;
		if (a[2] == b[2] && int64_t(a[0]) + dx[side] == b[0] && int64_t(a[1]) + dy[side] == b[1])
			merged[back] = (own[from] == door || merged[back] == door) ? door : open;
	}
	return result;
}

}
