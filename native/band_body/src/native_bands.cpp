#include "native_bands.h"
#include "tile_preparation.h"

namespace godot {

void NativeBands::_bind_methods() {
	ClassDB::bind_method(D_METHOD("tile_arrays", "raw", "at", "points", "indices", "layers", "base", "flags", "uv", "uv2"), &NativeBands::tile_arrays);
	ClassDB::bind_method(D_METHOD("tile_order", "tiles", "home"), &NativeBands::tile_order);
	ClassDB::bind_method(D_METHOD("tile_groups", "rooms", "order", "ground", "trees"), &NativeBands::tile_groups);
	ClassDB::bind_method(D_METHOD("version"), &NativeBands::version);
}

PackedInt32Array NativeBands::tile_order(const PackedByteArray &tiles, int64_t home) const {
	return tile_preparation::order(tiles, home);
}

Array NativeBands::tile_groups(const PackedByteArray &rooms, const PackedInt32Array &order, int64_t ground, int64_t trees) const {
	return tile_preparation::groups(rooms, order, ground, trees);
}

String NativeBands::version() const {
	return "band_body 2 (tile arrays)";
}

}
