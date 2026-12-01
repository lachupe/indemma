// The bands' bodies in C++: what every file shares. GDScript's numbers to the bit: a GDScript `float` is a double here,
// a Vector2 or Vector3 holds floats (godot-cpp's own types, whose arithmetic is the engine's), and a GDScript operation
// on two vector components (`a.x * b.x`) is done in double, as GDScript does it, by casting first.
#pragma once

#include <godot_cpp/core/math.hpp>
#include <godot_cpp/variant/aabb.hpp>
#include <godot_cpp/variant/array.hpp>
#include <godot_cpp/variant/basis.hpp>
#include <godot_cpp/variant/dictionary.hpp>
#include <godot_cpp/variant/packed_float32_array.hpp>
#include <godot_cpp/variant/quaternion.hpp>
#include <godot_cpp/variant/rect2.hpp>
#include <godot_cpp/variant/string.hpp>
#include <godot_cpp/variant/transform3d.hpp>
#include <godot_cpp/variant/variant.hpp>
#include <godot_cpp/variant/vector2.hpp>
#include <godot_cpp/variant/vector3.hpp>

#include <cmath>
#include <cstdint>
#include <limits>

namespace nb {

using godot::AABB;
using godot::Array;
using godot::Basis;
using godot::Dictionary;
using godot::PackedFloat32Array;
using godot::Quaternion;
using godot::Rect2;
using godot::String;
using godot::Transform3D;
using godot::Variant;
using godot::Vector2;
using godot::Vector3;

constexpr double INF = std::numeric_limits<double>::infinity();
constexpr double GD_PI = 3.1415926535897932384626433833;
constexpr double GD_TAU = 6.2831853071795864769252867666;
constexpr double GRID = 16.0;

// GDScript's minf, maxf, clampf, lerpf, smoothstep, signf, as the engine writes them.
inline double gmin(double a, double b) { return a < b ? a : b; }
inline double gmax(double a, double b) { return a > b ? a : b; }
inline double gclamp(double x, double lo, double hi) { return x < lo ? lo : (x > hi ? hi : x); }
inline int64_t gmini(int64_t a, int64_t b) { return a < b ? a : b; }
inline double glerp(double a, double b, double t) { return a + (b - a) * t; }
inline double gsmooth(double from, double to, double s) { return godot::Math::smoothstep(from, to, s); }
inline double gsign(double x) { return x > 0 ? 1.0 : (x < 0 ? -1.0 : 0.0); }
inline double ginvlerp(double a, double b, double v) { return (v - a) / (b - a); }
inline int64_t gfloori(double x) { return (int64_t)std::floor(x); }
// A constant GDScript keeps in a Vector2 or Vector3: rounded to a float.
inline double f32(double x) { return (double)(float)x; }

// A relief or an edge (PackedFloat32Array), read as GDScript reads it: each value a float widened to a double.
struct Floats {
	const float *p = nullptr;
	int64_t n = 0;
	Floats() {}
	explicit Floats(const PackedFloat32Array &a) : p(a.ptr()), n(a.size()) {}
	double operator[](int64_t i) const { return (double)p[i]; }
	int64_t size() const { return n; }
};

// TerrainFacts' ground (terrain.cpp).
double ground_height(const Floats &relief, const Floats &edge, Vector2 local);
double drawn_height(const Floats &relief, const Floats &edge, Vector2 at);
double cliff_noise(Vector2 p);
double edge_reach(Vector2 p);
// RoomHedges.hedge_noise().
double hedge_noise(Vector2 p);

// Godot's RandomNumberGenerator (core/math/random_pcg.h): PCG32 with the engine's default stream.
struct Rng {
	uint64_t state = 0;
	uint64_t inc = 0;
	static constexpr uint64_t DEFAULT_INC = 1442695040888963407ULL;
	static constexpr uint64_t DEFAULT_SEED = 12047754176567800795ULL;
	Rng() { seed(DEFAULT_SEED); }
	explicit Rng(uint64_t s) { seed(s); }
	uint32_t next() {
		uint64_t old = state;
		state = old * 6364136223846793005ULL + inc;
		uint32_t shifted = (uint32_t)(((old >> 18u) ^ old) >> 27u);
		uint32_t rot = (uint32_t)(old >> 59u);
		return (shifted >> rot) | (shifted << ((-rot) & 31));
	}
	void seed(uint64_t s) {
		state = 0;
		inc = (DEFAULT_INC << 1u) | 1u;
		next();
		state += s;
		next();
	}
	// randi(): a uint32, as GDScript's int.
	int64_t randi() { return (int64_t)next(); }
	float randf_f() {
		uint32_t proto = next();
		if (proto == 0) {
			return 0;
		}
		return std::ldexp((float)(next() | 0x80000001u), -32 - __builtin_clz(proto));
	}
	double randf() { return (double)randf_f(); }
	// randf_range(from, to): its bounds handed over as floats, worked in float.
	double randf_range(double from, double to) {
		float a = (float)from;
		float b = (float)to;
		return (double)(randf_f() * (b - a) + a);
	}
	uint32_t bounded(uint32_t bound) {
		uint32_t threshold = (-bound) % bound;
		for (;;) {
			uint32_t r = next();
			if (r >= threshold) {
				return r % bound;
			}
		}
	}
	int64_t randi_range(int from, int to) {
		if (from == to) {
			return from;
		}
		int64_t lo = from < to ? from : to;
		int64_t hi = from < to ? to : from;
		uint32_t diff = (uint32_t)(hi - lo);
		if (diff == UINT32_MAX) {
			return (int64_t)next() + lo;
		}
		return (int64_t)bounded(diff + 1u) + lo;
	}
};

// String.hash() of GDScript, as a seed.
inline uint64_t seed_of(const String &text) { return (uint64_t)(uint32_t)text.hash(); }

} // namespace nb
