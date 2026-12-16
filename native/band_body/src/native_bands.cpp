#include "native_bands.h"

#include "body.h"

namespace godot {

void NativeBands::_bind_methods() {
	ClassDB::bind_method(D_METHOD("model_levels", "points", "normals", "indices", "cell", "count", "share", "facing"), &NativeBands::model_levels);
	ClassDB::bind_method(D_METHOD("body", "ctx"), &NativeBands::body);
	ClassDB::bind_method(D_METHOD("configure", "spec"), &NativeBands::configure);
	ClassDB::bind_method(D_METHOD("ground_height", "relief", "edge", "local"), &NativeBands::ground_height);
	ClassDB::bind_method(D_METHOD("drawn_height", "relief", "edge", "at"), &NativeBands::drawn_height);
	ClassDB::bind_method(D_METHOD("hedge_noise", "p"), &NativeBands::hedge_noise);
	ClassDB::bind_method(D_METHOD("cell_hash", "a", "b"), &NativeBands::cell_hash);
	ClassDB::bind_method(D_METHOD("lattice24", "x", "y"), &NativeBands::lattice24);
	ClassDB::bind_method(D_METHOD("rng_draws", "seed", "count"), &NativeBands::rng_draws);
	ClassDB::bind_method(D_METHOD("tile_arrays", "raw", "at", "points", "indices", "layers", "base", "flags", "uv", "uv2"), &NativeBands::tile_arrays);
	ClassDB::bind_method(D_METHOD("version"), &NativeBands::version);
}

bool NativeBands::body(Dictionary ctx) const {
	return nb::band_body(ctx);
}

String NativeBands::configure(Dictionary spec) const {
	return nb::configure(spec);
}

double NativeBands::ground_height(PackedFloat32Array relief, PackedFloat32Array edge, Vector2 local) const {
	return nb::ground_height(nb::Floats(relief), nb::Floats(edge), local);
}

double NativeBands::drawn_height(PackedFloat32Array relief, PackedFloat32Array edge, Vector2 at) const {
	return nb::drawn_height(nb::Floats(relief), nb::Floats(edge), at);
}

double NativeBands::hedge_noise(Vector2 p) const {
	return nb::native_hedge_noise(p);
}

double NativeBands::cell_hash(int64_t a, int64_t b) const {
	return nb::native_cell_hash(a, b);
}

double NativeBands::lattice24(int64_t x, int64_t y) const {
	return nb::native_lattice24(x, y);
}

PackedFloat64Array NativeBands::rng_draws(int64_t seed, int64_t count) const {
	PackedFloat64Array result;
	nb::Rng rng((uint64_t)seed);
	for (int64_t i = 0; i < count; i++) {
		switch (i % 4) {
			case 0:
				result.push_back(rng.randf());
				break;
			case 1:
				result.push_back(rng.randf_range(-3.0, 7.0));
				break;
			case 2:
				result.push_back((double)rng.randi());
				break;
			default:
				result.push_back((double)rng.randi_range(1, 5));
				break;
		}
	}
	return result;
}

String NativeBands::version() const {
	return "band_body 1 (RoomBands.band_body() and SideKindBands of 2026-10-09)";
}

} // namespace godot
