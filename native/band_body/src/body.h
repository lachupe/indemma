// The bands' bodies in C++ (body.cpp).
#pragma once

#include "common.h"

namespace nb {

// Takes the kit's lists and checks the band numbers (NativeBands.configure()): "" when ready, else why not. Until it has, band_body() is false.
String configure(const Dictionary &spec);
// RoomBands.band_body(ctx) into ctx "out".
bool band_body(Dictionary ctx);
double native_hedge_noise(Vector2 p);
// terrain.cpp's edge_hash (ValueHash.cell(a, b)) and hedge_lattice (ValueHash.lattice24()), for the parity test.
double native_cell_hash(int64_t a, int64_t b);
double native_lattice24(int64_t x, int64_t y);

} // namespace nb
