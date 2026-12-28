#pragma once

#include <cstdint>
#include <cstdlib>
#include <numeric>
#include <godot_cpp/core/defs.hpp>
#include <godot_cpp/templates/sort_array.hpp>
#include <godot_cpp/variant/array.hpp>
#include <godot_cpp/variant/packed_byte_array.hpp>
#include <godot_cpp/variant/packed_int32_array.hpp>
#include <godot_cpp/variant/packed_int64_array.hpp>

namespace godot::tile_preparation {

constexpr int64_t TILE_ROW = 28;
constexpr int64_t ROOM_ROW = 28;

inline uint16_t u16(const uint8_t *p) {
	return uint16_t(p[0]) | (uint16_t(p[1]) << 8);
}

inline uint32_t u32(const uint8_t *p) {
	return uint32_t(u16(p)) | (uint32_t(u16(p + 2)) << 16);
}

inline int64_t coordinate(const uint8_t *p) {
	return int64_t(u32(p) ^ 0x80000000u) - 0x80000000LL;
}

inline int64_t storey(const uint8_t *p) {
	return int64_t(u16(p + 2) ^ 0x8000u) - 0x8000;
}

inline PackedInt32Array order(const PackedByteArray &tiles, int64_t home) {
	const int64_t count = tiles.size() / TILE_ROW;
	PackedInt32Array result;
	if (count == 0 || count > INT32_MAX || tiles.size() % TILE_ROW || result.resize(count) != 0)
		return {};
	int32_t *ids = result.ptrw();
	std::iota(ids, ids + count, 0);
	if (home < 0 || home >= count)
		return result;

	PackedInt64Array distances;
	if (distances.resize(count) != 0)
		return {};
	int64_t *keys = distances.ptrw();
	const uint8_t *data = tiles.ptr();
	const uint8_t *origin = data + home * TILE_ROW;
	for (int64_t i = 0; i < count; ++i) {
		const uint8_t *tile = data + i * TILE_ROW;
		keys[i] = std::abs(coordinate(tile + 4) - coordinate(origin + 4)) +
				std::abs(coordinate(tile + 8) - coordinate(origin + 8)) +
				(u16(tile) == u16(origin) ? 0 : 1 << 20) + 4 * std::abs(storey(tile) - storey(origin));
	}
	auto nearer = [keys](int32_t a, int32_t b) { return keys[a] < keys[b]; };
	SortArray<int32_t, decltype(nearer)> sorter{nearer};
	sorter.sort(ids, count);
	return result;
}

inline Array groups(const PackedByteArray &rooms, const PackedInt32Array &order, int64_t ground, int64_t trees) {
	const int64_t count = order.size();
	const int64_t rows = rooms.size() / ROOM_ROW;
	if (count == 0 || count > (INT32_MAX - 1) / 2 || rows > INT32_MAX / 2 || rooms.size() % ROOM_ROW ||
			ground < 0 || ground > UINT16_MAX || trees < 0 || trees > UINT16_MAX)
		return {};

	PackedInt32Array positions, offsets, grouped;
	if (positions.resize(count) != 0 || offsets.resize(2 * count + 1) != 0)
		return {};
	positions.fill(-1);
	offsets.fill(0);
	int32_t *rank = positions.ptrw();
	int32_t *starts = offsets.ptrw();
	const int32_t *ids = order.ptr();
	for (int32_t i = 0; i < count; ++i) {
		const int32_t id = ids[i];
		if (id < 0 || id >= count || rank[id] != -1)
			return {};
		rank[id] = i;
	}

	if (!rows)
		return Array::make(offsets, grouped);
	const uint8_t *data = rooms.ptr();
	auto visit = [&](int64_t i, auto add) {
		const uint8_t *row = data + ROOM_ROW * i;
		const uint32_t tile = u32(row + 4);
		if (tile >= count)
			return;
		const uint16_t mask = u16(row + 10);
		if (mask & ground)
			add(rank[tile]);
		if (mask & trees)
			add(count + rank[tile]);
	};
	for (int64_t i = 0; i < rows; ++i)
		visit(i, [&](int64_t group) { ++starts[group]; });
	std::partial_sum(starts, starts + 2 * count + 1, starts);
	if (starts[2 * count] == 0)
		return Array::make(offsets, grouped);
	if (grouped.resize(starts[2 * count]) != 0)
		return {};
	int32_t *out = grouped.ptrw();
	for (int64_t i = rows - 1; i >= 0; --i)
		visit(i, [&](int64_t group) { out[--starts[group]] = int32_t(i); });
	return Array::make(offsets, grouped);
}

}
