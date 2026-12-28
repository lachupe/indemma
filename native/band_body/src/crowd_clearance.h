#pragma once

#include <cmath>
#include <cstdint>

namespace indemma {

inline bool within(float x, float z, double clearance) {
	return std::sqrt(x * x + z * z) < clearance;
}

template <class Points, class Output>
int64_t clear_points(const Points &points, const Points &props, const Points &doors,
		double radius, double margin, double door_clearance, Output output) {
	int64_t count = 0;
	for (const auto &point : points) {
		bool clear = true;
		for (const auto &circle : props) {
			if (within(point.x - circle.x, point.z - circle.y, radius + circle.z + margin)) {
				clear = false;
				break;
			}
		}
		if (!clear) {
			continue;
		}
		for (const auto &door : doors) {
			if (within(point.x - door.x, point.z - door.z, door_clearance)) {
				clear = false;
				break;
			}
		}
		if (clear) {
			output[count++] = point;
		}
	}
	return count;
}

}
