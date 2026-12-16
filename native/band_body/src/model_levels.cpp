#include "native_bands.h"

#include <algorithm>
#include <cmath>
#include <limits>
#include <vector>

namespace godot {

Dictionary NativeBands::model_levels(const PackedVector3Array &points, const PackedVector3Array &normals,
		const PackedInt32Array &indices, double cell, int64_t count, double share, bool facing) const {
	if (points.is_empty() || points.size() > std::numeric_limits<int32_t>::max() || indices.is_empty() ||
			indices.size() % 3 || !(cell > 0) || !std::isfinite(cell) || count < 1 || count > 20)
		return {};
	const Vector3 *vertices = points.ptr();
	const int32_t *index = indices.ptr();
	const int32_t size = int32_t(points.size());
	for (int64_t i = 0; i < indices.size(); ++i)
		if (index[i] < 0 || index[i] >= size)
			return {};

	Vector3 low = vertices[0];
	for (int32_t i = 1; i < size; ++i)
		low = low.min(vertices[i]);
	const Vector3 *directions = facing && normals.size() == size ? normals.ptr() : nullptr;
	std::vector<uint64_t> cells(size);
	for (int32_t i = 0; i < size; ++i) {
		const Vector3 at = (vertices[i] - low) / real_t(cell);
		if (!at.is_finite() || at[at.max_axis_index()] >= (1 << 20))
			return {};
		uint64_t face = 0;
		if (directions) {
			const auto axis = directions[i].abs().max_axis_index();
			face = 2 * axis + (directions[i][axis] < 0);
		}
		cells[i] = (face << 60) | (uint64_t(at.x) << 40) | (uint64_t(at.y) << 20) | uint64_t(at.z);
	}

	Dictionary levels;
	int64_t last = indices.size();
	std::vector<int32_t> remap(size);
	unsigned bits = 1;
	while ((uint64_t(1) << bits) < uint64_t(size) * 2)
		++bits;
	std::vector<int32_t> first(size_t(1) << bits);
	std::vector<int32_t> coarse;
	coarse.reserve(indices.size());
	for (int64_t level = 0; level < count; ++level) {
		std::fill(first.begin(), first.end(), -1);
		for (int32_t i = 0; i < size; ++i) {
			const uint64_t key = cells[i];
			size_t slot = (key * UINT64_C(0x9e3779b97f4a7c15)) >> (64 - bits);
			while (first[slot] >= 0 && cells[first[slot]] != key)
				slot = (slot + 1) & (first.size() - 1);
			if (first[slot] < 0)
				first[slot] = i;
			remap[i] = first[slot];
		}
		for (uint64_t &key : cells) {
			constexpr uint64_t face = uint64_t(15) << 60;
			constexpr uint64_t bottom = (uint64_t(1) << 40) | (uint64_t(1) << 20) | 1;
			key = (key & face) | ((key & ~(face | bottom)) >> 1);
		}
		coarse.clear();
		for (int64_t i = 0; i < indices.size(); i += 3) {
			const int32_t a = remap[index[i]], b = remap[index[i + 1]], c = remap[index[i + 2]];
			if (a != b && b != c && a != c) {
				coarse.push_back(a);
				coarse.push_back(b);
				coarse.push_back(c);
			}
		}
		if (coarse.empty())
			break;
		if (coarse.size() <= last * share) {
			last = int64_t(coarse.size());
			PackedInt32Array kept;
			kept.resize(last);
			std::copy(coarse.begin(), coarse.end(), kept.ptrw());
			levels[cell * (1 << level)] = kept;
		}
	}
	return levels;
}

}
