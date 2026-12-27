#include "native_bands.h"

namespace godot {

void NativeBands::_bind_methods() {
	ClassDB::bind_method(D_METHOD("minimap_edges", "cells", "sides", "arcs"), &NativeBands::minimap_edges);
	ClassDB::bind_method(D_METHOD("tile_arrays", "raw", "at", "points", "indices", "layers", "base", "flags", "uv", "uv2"), &NativeBands::tile_arrays);
	ClassDB::bind_method(D_METHOD("version"), &NativeBands::version);
}

String NativeBands::version() const {
	return "band_body 2 (tile arrays)";
}

} // namespace godot
