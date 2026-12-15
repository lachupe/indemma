#include "native_bands.h"

#include <cmath>
#include <godot_cpp/classes/mesh.hpp>
#include <godot_cpp/variant/packed_color_array.hpp>
#include <godot_cpp/variant/packed_int32_array.hpp>
#include <godot_cpp/variant/packed_vector2_array.hpp>
#include <godot_cpp/variant/packed_vector3_array.hpp>

namespace godot {
namespace {

struct Delta16 {
	const uint8_t *low;
	const uint8_t *high;
	uint16_t value = 0;

	Delta16(const uint8_t *data, int64_t count) : low(data), high(data + count) {}

	uint16_t next() {
		value += uint16_t(*low++) | (uint16_t(*high++) << 8);
		return value;
	}
};

PackedVector2Array unpack_uv(const uint8_t *data, int64_t count, Vector2i base, double steps) {
	Delta16 u(data, count), v(data + 2 * count, count);
	PackedVector2Array result;
	result.resize(count);
	Vector2 *out = result.ptrw();
	for (int64_t k = 0; k < count; ++k)
		out[k] = Vector2((double(base.x) + u.next()) / steps, (double(base.y) + v.next()) / steps);
	return result;
}

double signed_normal(uint8_t v) {
	return (v > 127 ? int(v) - 256 : int(v)) / 127.0;
}

}

Array NativeBands::tile_arrays(const PackedByteArray &raw, int64_t at, int64_t points, int64_t indices,
		int64_t layers, Vector3i base, int64_t flags, Vector2i uv, Vector2i uv2) const {
	if (at < 0 || at > raw.size() || points < 1 || points > 65535 || layers < 0 || layers > 8 ||
			indices < 0 || indices % 3 != 0 || indices > (raw.size() - at) / 2)
		return {};
	const int64_t bytes = points * (11 + layers + ((flags & 1) ? 4 : 0) + ((flags & 2) ? 4 : 0));
	if (bytes > raw.size() - at - indices * 2)
		return {};
	const uint8_t *data = raw.ptr() + at;
	Delta16 index(data + bytes, indices);
	PackedInt32Array triangles;
	triangles.resize(indices);
	int32_t *ids = triangles.ptrw();
	for (int64_t k = 0; k < indices; ++k) {
		ids[k] = index.next();
		if (ids[k] >= points)
			return {};
	}
	Delta16 x(data, points), y(data + 2 * points, points), z(data + 4 * points, points);
	PackedVector3Array positions, normals;
	PackedColorArray colours;
	PackedByteArray first, second;
	positions.resize(points);
	normals.resize(points);
	colours.resize(points);
	if (layers > 0)
		first.resize(4 * points);
	if (layers > 4)
		second.resize(4 * points);
	Vector3 *vertices = positions.ptrw();
	Vector3 *directions = normals.ptrw();
	Color *tints = colours.ptrw();
	uint8_t *lower = layers > 0 ? first.ptrw() : nullptr;
	uint8_t *upper = layers > 4 ? second.ptrw() : nullptr;
	uint8_t a = 0, b = 0, red = 0, green = 0, blue = 0, channels[8] = {};
	for (int64_t k = 0; k < points; ++k) {
		vertices[k] = Vector3((double(base.x) + x.next()) / 64.0, (double(base.y) + y.next()) / 64.0,
				(double(base.z) + z.next()) / 64.0);
		a += data[6 * points + k];
		b += data[7 * points + k];
		double u = signed_normal(a), v = signed_normal(b);
		const double up = 1.0 - std::abs(u) - std::abs(v);
		if (up < 0.0) {
			const double folded = (1.0 - std::abs(v)) * (u >= 0.0 ? 1.0 : -1.0);
			v = (1.0 - std::abs(u)) * (v >= 0.0 ? 1.0 : -1.0);
			u = folded;
		}
		directions[k] = Vector3(u, up, v).normalized();
		red += data[8 * points + k];
		green += data[9 * points + k];
		blue += data[10 * points + k];
		tints[k] = Color(red / 128.0f, green / 128.0f, blue / 128.0f);
		for (int c = 0; c < layers; ++c)
			channels[c] += data[(11 + c) * points + k];
		if (lower)
			for (int c = 0; c < 4; ++c)
				lower[4 * k + c] = channels[c];
		if (upper)
			for (int c = 0; c < 4; ++c)
				upper[4 * k + c] = channels[4 + c];
	}
	Array arrays;
	arrays.resize(Mesh::ARRAY_MAX);
	arrays[Mesh::ARRAY_VERTEX] = positions;
	arrays[Mesh::ARRAY_NORMAL] = normals;
	arrays[Mesh::ARRAY_COLOR] = colours;
	if (lower)
		arrays[Mesh::ARRAY_CUSTOM0] = first;
	if (upper)
		arrays[Mesh::ARRAY_CUSTOM1] = second;
	const uint8_t *texture = data + (11 + layers) * points;
	if (flags & 1) {
		arrays[Mesh::ARRAY_TEX_UV] = unpack_uv(texture, points, uv, 4096.0);
		texture += 4 * points;
	}
	if (flags & 2)
		arrays[Mesh::ARRAY_TEX_UV2] = unpack_uv(texture, points, uv2, 1024.0);
	arrays[Mesh::ARRAY_INDEX] = triangles;
	return arrays;
}

}
