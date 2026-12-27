#include "native_bands.h"

#include "crowd_clearance.h"

namespace godot {

void NativeBands::_bind_methods() {
	ClassDB::bind_method(D_METHOD("tile_arrays", "raw", "at", "points", "indices", "layers", "base", "flags", "uv", "uv2"), &NativeBands::tile_arrays);
	ClassDB::bind_method(D_METHOD("crowd_clearance", "points", "props", "doors", "radius", "margin", "door_clearance"),
			&NativeBands::crowd_clearance);
	ClassDB::bind_method(D_METHOD("version"), &NativeBands::version);
}

Variant NativeBands::crowd_clearance(const PackedVector3Array &points, const PackedVector3Array &props,
		const PackedVector3Array &doors, double radius, double margin, double door_clearance) const {
	if (points.is_empty() || (props.is_empty() && doors.is_empty())) {
		return points;
	}
	PackedVector3Array result;
	if (result.resize(points.size()) != 0) {
		return {};
	}
	const int64_t count = indemma::clear_points(points, props, doors, radius, margin, door_clearance, result.ptrw());
	if (result.resize(count) != 0) {
		return {};
	}
	return result;
}

String NativeBands::version() const {
	return "band_body 3 (tile arrays and crowd clearance)";
}

}
