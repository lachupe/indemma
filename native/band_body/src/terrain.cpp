#include "common.h"

namespace nb {

namespace {

constexpr int LAND_AT = 11;
constexpr int LIFT_AT = 12;
constexpr int LAND_MASK = (1 << 9) - 1;
constexpr int BANK_AT = 9;
constexpr int BANK_MASK = (1 << 4) - 1;
constexpr int WAY_AT = 13;
constexpr int WAY_MASK = (1 << 4) - 1;
constexpr int BUILT_AT = 17;
constexpr double RELIEF_FLAT = 4.4;
constexpr double RELIEF_FULL = 7.6;
constexpr double KNOLL_SHARE = 0.6;
constexpr double KNOLL_OFFSET = 4.5;
const double KNOLL_RADIUS_X = f32(3.0), KNOLL_RADIUS_Y = f32(6.5);
const double KNOLL_HEIGHT_X = f32(0.4), KNOLL_HEIGHT_Y = f32(1.2);
constexpr double RELIEF_STEP = 1.0;
constexpr double WAY_LEVEL = 2.3;
constexpr double WAY_EASE = 5.4;
constexpr double WAY_WOBBLE = 0.45;
constexpr double WAY_START = 4.0;
const double WAY_LAND_LINE_X = f32(0.8), WAY_LAND_LINE_Y = f32(0.995);
constexpr double WAY_SHARPNESS = 6.0;
constexpr double BANK_WHOLE = 3.5;
constexpr double BANK_GONE = 7.0;
constexpr double LAND_FADE = 2.0;
constexpr double EDGE_WANDER = 3.6;
constexpr double PLAY_RADIUS = 3.0;
constexpr double EASE_TAPER = 4.0;
constexpr double EASE_REACH = 12.0;
constexpr int EDGE_LATTICE = 5;
constexpr double EDGE_STEP = 4.0;
constexpr int EDGE_BITS = 2 + EDGE_LATTICE * EDGE_LATTICE;
constexpr int EDGE_MASK = EDGE_BITS + 1;
constexpr int EDGE_SIZE = EDGE_MASK + 1;
constexpr int SHOULDER_AT = EDGE_SIZE;
constexpr int SHOULDER_SIZE = EDGE_SIZE + 4 * EDGE_LATTICE;
constexpr double SHOULDER_REACH = 6.0;
const double SHOULDER_PLAY_X = f32(PLAY_RADIUS), SHOULDER_PLAY_Y = f32(PLAY_RADIUS + 2.0);
constexpr double LEVEL_MIDDLE = 4.4;
constexpr int ABUTMENT_CODE = 4;
constexpr int STRAIGHT_CODE = 8;
constexpr int RAMP_CODE = 16;
constexpr double LINE_LEVEL = 0.875;
constexpr double RAMP_LEVEL = 0.375;
constexpr double RAMP_CHEEK = 0.125;
constexpr double RAMP_REACH = 5.0;
constexpr double WALL_REACH = 1.0;

double lattice(double x, double y) {
	return godot::Math::fposmod(std::sin(x * 127.1 + y * 311.7) * 43758.5453, 1.0);
}

double relief_noise(Vector2 p) {
	Vector2 cell((float)std::floor((double)p.x), (float)std::floor((double)p.y));
	Vector2 f = p - cell;
	f = f * f * (Vector2(3.0, 3.0) - f * 2.0f);
	double a = lattice(cell.x, cell.y);
	double b = lattice((double)cell.x + 1.0, cell.y);
	double c = lattice(cell.x, (double)cell.y + 1.0);
	double d = lattice((double)cell.x + 1.0, (double)cell.y + 1.0);
	return glerp(glerp(a, b, f.x), glerp(c, d, f.x), f.y);
}

uint32_t edge_hash(int64_t x, int64_t y) {
	uint32_t h = (uint32_t)x * 1597334677u ^ (uint32_t)y * 3812015801u;
	h ^= h >> 15;
	h = h * 2246822519u;
	h ^= h >> 13;
	return h;
}

double edge_hash_f(int64_t x, int64_t y) {
	return (double)(edge_hash(x, y) & 16777215u) / 16777215.0;
}

double edge_noise(Vector2 p) {
	Vector2 i((float)std::floor((double)p.x), (float)std::floor((double)p.y));
	Vector2 f = p - i;
	f = f * f * (Vector2(3.0, 3.0) - f * 2.0f);
	int64_t cx = (int64_t)i.x;
	int64_t cy = (int64_t)i.y;
	return glerp(glerp(edge_hash_f(cx, cy), edge_hash_f(cx + 1, cy), f.x),
			glerp(edge_hash_f(cx, cy + 1), edge_hash_f(cx + 1, cy + 1), f.x), f.y);
}

double knolls(Vector2 world) {
	double size = GRID;
	double best = 0.0;
	Vector2 base((float)std::floor(((double)world.x + size * 0.5) / size), (float)std::floor(((double)world.y + size * 0.5) / size));
	for (int dy = 0; dy < 2; dy++) {
		for (int dx = 0; dx < 2; dx++) {
			Vector2 corner = (base + Vector2(dx, dy)) * (float)size - Vector2(size, size) * 0.5f;
			for (int k = 0; k < 2; k++) {
				Vector2 seed((double)corner.x / size + 131.0 * k, (double)corner.y / size - 71.0 * k);
				if (lattice((double)seed.x + 17.0, (double)seed.y - 5.0) > (k == 0 ? KNOLL_SHARE : KNOLL_SHARE * 0.45)) {
					continue;
				}
				double angle = lattice(seed.x, (double)seed.y + 41.0) * GD_TAU;
				Vector2 site = corner + Vector2(std::cos(angle), std::sin(angle)) * (float)KNOLL_OFFSET
						* (float)std::sqrt(lattice((double)seed.x - 23.0, seed.y));
				Vector2 middle = Vector2(std::round((double)site.x / size), std::round((double)site.y / size)) * (float)size;
				double room_space = (double)site.distance_to(middle) - RELIEF_FLAT - 0.6;
				double radius = gmin(glerp(KNOLL_RADIUS_X, KNOLL_RADIUS_Y, lattice((double)seed.x + 3.0, (double)seed.y + 7.0)), room_space);
				if (radius < 2.2) {
					continue;
				}
				double t = gclamp(1.0 - (double)world.distance_squared_to(site) / (radius * radius), 0.0, 1.0);
				best = gmax(best, t * t * glerp(KNOLL_HEIGHT_X, KNOLL_HEIGHT_Y, lattice((double)seed.x - 9.0, (double)seed.y + 13.0)));
			}
		}
	}
	return best;
}

int way_bits(const Floats &relief) {
	return relief.size() > LAND_AT ? ((int64_t)relief[LAND_AT] >> WAY_AT) & WAY_MASK : 0;
}

double way_share(const Floats &relief, Vector2 local, int side, int ways) {
	double toward = side == 0 ? -(double)local.x : side == 1 ? -(double)local.y : side == 2 ? (double)local.x : (double)local.y;
	if (toward < 0.0) {
		return 0.0;
	}
	double off = std::fabs(side % 2 == 0 ? (double)local.y : (double)local.x);
	if (off >= WAY_EASE + WAY_WOBBLE) {
		return 0.0;
	}
	double wobble = (relief_noise(Vector2(relief[0] + local.x, relief[1] + local.y) * 0.23f + Vector2(41.0, 13.0)) - 0.5) * 2.0 * WAY_WOBBLE;
	double held = (ways & (1 << ((side + 2) % 4))) != 0 ? 1.0 : gsmooth(0.0, WAY_START, toward);
	return (1.0 - gsmooth(WAY_LEVEL + wobble, WAY_EASE + wobble, off)) * held;
}

double way_cover(const Floats &relief, Vector2 local) {
	int ways = way_bits(relief);
	if (ways == 0) {
		return 0.0;
	}
	double most = 0.0;
	for (int side = 0; side < 4; side++) {
		if ((ways & (1 << side)) != 0) {
			most = gmax(most, way_share(relief, local, side, ways));
		}
	}
	return most;
}

double hermite(double v0, double v1, double m0, double m1, double t) {
	double t2 = t * t;
	double t3 = t2 * t;
	return v0 * (1.0 - 3.0 * t2 + 2.0 * t3) + v1 * (3.0 * t2 - 2.0 * t3) + m0 * (t - 2.0 * t2 + t3) + m1 * (t3 - t2);
}

double limited_slope(double before, double after) {
	if (before * after <= 0.0) {
		return 0.0;
	}
	return 2.0 * before * after / (before + after);
}

double piece_height(double from, double to, double middle, double at_from, double at_to, double along) {
	double centre = (from + to) * 0.5;
	double half = gmax((to - from) * 0.5, 0.0001);
	double t = std::fabs(along - centre) / half;
	double outward = along >= centre ? 1.0 : -1.0;
	double end = along >= centre ? at_to : at_from;
	return hermite(middle, end, limited_slope(middle - at_from, at_to - middle) * outward, end - middle, t);
}

double straight_height(double from, double to, double middle, double at_from, double at_to, double along) {
	double centre = (from + to) * 0.5;
	double t = std::fabs(along - centre) / gmax((to - from) * 0.5, 0.0001);
	if (t <= LINE_LEVEL) {
		return middle;
	}
	return glerp(middle, along >= centre ? at_to : at_from, gmin((t - LINE_LEVEL) / (1.0 - LINE_LEVEL), 1.0));
}

bool held_side(const Floats &relief, int base, int side) {
	int64_t k = base + 10;
	while (k + 5 < relief.size()) {
		if ((int64_t)relief[k] == side + ABUTMENT_CODE) {
			return true;
		}
		k += 6;
	}
	return false;
}

double side_lift(const Floats &relief, int base, int side, double along) {
	double half = GRID * 0.5;
	double at = gclamp(along, -half, half);
	int64_t k = base + 10;
	while (k + 5 < relief.size()) {
		int64_t coded = (int64_t)relief[k];
		if (coded % ABUTMENT_CODE == side && at >= relief[k + 1] - 0.001 && at <= relief[k + 2] + 0.001) {
			if (coded >= STRAIGHT_CODE) {
				return straight_height(relief[k + 1], relief[k + 2], relief[k + 3], relief[k + 4], relief[k + 5], along);
			}
			if (coded >= ABUTMENT_CODE) {
				double t = gclamp((at - relief[k + 1]) / gmax(relief[k + 2] - relief[k + 1], 0.0001), 0.0, 1.0);
				return glerp(relief[k + 4], relief[k + 5], gsmooth(0.0, 1.0, t));
			}
			return piece_height(relief[k + 1], relief[k + 2], relief[k + 3], relief[k + 4], relief[k + 5], along);
		}
		k += 6;
	}
	static const int ENDS[4][2] = { { 5, 8 }, { 5, 6 }, { 6, 7 }, { 8, 7 } };
	return piece_height(-half, half, relief[base + 1 + side], relief[base + ENDS[side][0]], relief[base + ENDS[side][1]], along);
}

double lift_at(const Floats &relief, int base, Vector2 local, bool level_middle) {
	if (relief.size() < base + 9) {
		return 0.0;
	}
	if (level_middle) {
		double share_x = gsmooth(LEVEL_MIDDLE, GRID * 0.5, std::fabs((double)local.x));
		double share_z = gsmooth(LEVEL_MIDDLE, GRID * 0.5, std::fabs((double)local.y));
		double keep = 1.0 - (1.0 - share_x * share_x * share_x) * (1.0 - share_z * share_z * share_z);
		return relief[base] + (lift_at(relief, base, local, false) - relief[base]) * keep;
	}
	bool east = local.x >= 0.0f;
	bool south = local.y >= 0.0f;
	double tx = std::fabs((double)local.x) / (GRID * 0.5);
	double ty = std::fabs((double)local.y) / (GRID * 0.5);
	double centre = relief[base];
	double across_x = relief[base + (east ? 3 : 1)];
	double opposite_x = relief[base + (east ? 1 : 3)];
	double across_z = relief[base + (south ? 4 : 2)];
	double opposite_z = relief[base + (south ? 2 : 4)];
	double corner = relief[base + (east ? (south ? 7 : 6) : (south ? 8 : 5))];
	double corner_along_x = relief[base + (east ? (south ? 6 : 7) : (south ? 5 : 8))];
	double corner_along_z = relief[base + (east ? (south ? 8 : 5) : (south ? 7 : 6))];
	double middle_x = limited_slope(centre - opposite_x, across_x - centre);
	double middle_z = limited_slope(centre - opposite_z, across_z - centre);
	if (relief.size() > base + 10) {
		bool held = false;
		for (int side = 0; side < 4; side++) {
			held = held || held_side(relief, base, side);
		}
		double start = held ? LEVEL_MIDDLE / (GRID * 0.5) : 0.0;
		double u = gsmooth(start, 1.0, tx);
		double v = gsmooth(start, 1.0, ty);
		if (held) {
			u *= u;
			v *= v;
		}
		double line_x = hermite(centre, across_x, middle_x, across_x - centre, tx);
		double line_z = hermite(centre, across_z, middle_z, across_z - centre, ty);
		double along_x = side_lift(relief, base, east ? 2 : 0, local.y);
		double along_z = side_lift(relief, base, south ? 3 : 1, local.x);
		return (1.0 - u) * line_z + u * along_x + (1.0 - v) * line_x + v * along_z
				- (centre * (1.0 - u) * (1.0 - v) + across_x * u * (1.0 - v) + across_z * (1.0 - u) * v + corner * u * v);
	}
	double ax[2] = { 1.0 - 3.0 * tx * tx + 2.0 * tx * tx * tx, 3.0 * tx * tx - 2.0 * tx * tx * tx };
	double bx[2] = { tx - 2.0 * tx * tx + tx * tx * tx, tx * tx * tx - tx * tx };
	double az[2] = { 1.0 - 3.0 * ty * ty + 2.0 * ty * ty * ty, 3.0 * ty * ty - 2.0 * ty * ty * ty };
	double bz[2] = { ty - 2.0 * ty * ty + ty * ty * ty, ty * ty * ty - ty * ty };
	double points[4][3] = {
		{ centre, middle_x, middle_z },
		{ across_x, across_x - centre, limited_slope(across_x - corner_along_x, corner - across_x) },
		{ across_z, limited_slope(across_z - corner_along_z, corner - across_z), across_z - centre },
		{ corner, corner - across_z, corner - across_x },
	};
	double total = 0.0;
	for (int k = 0; k < 4; k++) {
		int i = k % 2;
		int j = k / 2;
		total += points[k][0] * ax[i] * az[j] + points[k][1] * bx[i] * az[j] + points[k][2] * ax[i] * bz[j];
	}
	return total;
}

double bank_half(double side_height) {
	return gclamp(std::fabs(side_height) * 2.0, 1.5, 3.0);
}

double bank_profile(double side_height, double from_side, double half) {
	double reach = half > 0.0 ? half : bank_half(side_height);
	if (from_side < 0.0) {
		return 2.0 * side_height - bank_profile(side_height, -from_side, reach);
	}
	double s = gclamp(1.0 - from_side / reach, 0.0, 1.0);
	return side_height * s * s * (1.5 - 0.5 * s);
}

double bank_lift(const Floats &relief, Vector2 local, int banks) {
	double total = 0.0;
	for (int side = 0; side < 4; side++) {
		if ((banks & (1 << side)) == 0) {
			continue;
		}
		double toward = side == 0 ? -(double)local.x : side == 1 ? -(double)local.y : side == 2 ? (double)local.x : (double)local.y;
		if (toward <= 0.0) {
			continue;
		}
		double along = side % 2 == 0 ? (double)local.y : (double)local.x;
		double weight = 1.0 - gsmooth(BANK_WHOLE, BANK_GONE, std::fabs(along));
		if (weight <= 0.0) {
			continue;
		}
		double side_height = relief[LIFT_AT + 1 + side] - relief[LIFT_AT];
		double map_along = along + (side % 2 == 0 ? relief[1] : relief[0]);
		double half = bank_half(side_height) * (0.8 + 0.4 * relief_noise(Vector2(map_along * 0.31, 7.3)));
		double t = toward / (GRID * 0.5);
		total += weight * (bank_profile(side_height, GRID * 0.5 - toward, half) - side_height * (2.0 * t * t - t * t * t));
	}
	return total;
}

double lift_lie(const Floats &relief, Vector2 local) {
	double lift = lift_at(relief, LIFT_AT, local, relief[2] < 0.0);
	int banks = ((int64_t)relief[LAND_AT] >> BANK_AT) & BANK_MASK;
	if (banks == 0 || relief[2] < 0.0) {
		return lift;
	}
	return lift + bank_lift(relief, local, banks);
}

bool built_floor(const Floats &relief) {
	return relief.size() > LAND_AT && (((int64_t)relief[LAND_AT] >> BUILT_AT) & 1) == 1;
}

double ramp_height(const Floats &relief, int64_t k, Vector2 local) {
	int side = (int)((int64_t)relief[k] % ABUTMENT_CODE);
	double middle = relief[k + 3];
	double toward = side == 0 ? -(double)local.x : side == 1 ? -(double)local.y : side == 2 ? (double)local.x : (double)local.y;
	double along = side % 2 == 0 ? (double)local.y : (double)local.x;
	double reach = gclamp(std::ceil(2.0 * middle - 0.001), WALL_REACH, RAMP_REACH);
	double rise = gclamp(1.0 - (GRID * 0.5 - toward) / reach, 0.0, 1.0);
	double t = std::fabs(along - ((double)relief[k + 1] + (double)relief[k + 2]) * 0.5) / gmax(((double)relief[k + 2] - (double)relief[k + 1]) * 0.5, 0.0001);
	return middle * rise * gclamp((RAMP_LEVEL + RAMP_CHEEK - t) / RAMP_CHEEK, 0.0, 1.0);
}

double built_lift(const Floats &relief, int base, Vector2 local) {
	bool east = local.x >= 0.0f;
	bool south = local.y >= 0.0f;
	double u = gclamp(1.0 - (GRID * 0.5 - std::fabs((double)local.x)) / WALL_REACH, 0.0, 1.0);
	double v = gclamp(1.0 - (GRID * 0.5 - std::fabs((double)local.y)) / WALL_REACH, 0.0, 1.0);
	double corner = relief[base + (east ? (south ? 7 : 6) : (south ? 8 : 5))];
	double lift = u * side_lift(relief, base, east ? 2 : 0, local.y) + v * side_lift(relief, base, south ? 3 : 1, local.x) - u * v * corner;
	int64_t k = base + 10;
	while (k + 5 < relief.size()) {
		if ((int64_t)relief[k] >= RAMP_CODE) {
			lift = gmax(lift, ramp_height(relief, k, local));
		}
		k += 6;
	}
	return lift;
}

double lift_height(const Floats &relief, Vector2 local) {
	if (relief.size() < LIFT_AT + 9) {
		return 0.0;
	}
	if (built_floor(relief)) {
		return built_lift(relief, LIFT_AT, local);
	}
	double lift = lift_lie(relief, local);
	int ways = way_bits(relief);
	if (ways == 0 || relief[2] < 0.0) {
		return lift;
	}
	double most = 0.0;
	double weights = 0.0;
	double bed = 0.0;
	for (int side = 0; side < 4; side++) {
		if ((ways & (1 << side)) == 0) {
			continue;
		}
		double share = way_share(relief, local, side, ways);
		if (share <= 0.0) {
			continue;
		}
		double weight = std::pow(share, WAY_SHARPNESS);
		most = gmax(most, share);
		weights += weight;
		bed += weight * lift_lie(relief, side % 2 == 0 ? Vector2(local.x, 0.0) : Vector2(0.0, local.y));
	}
	if (weights <= 0.0) {
		return lift;
	}
	return glerp(lift, bed / weights, most);
}

double land_fade(const Floats &relief, Vector2 local, Vector2 world) {
	int bits = relief.size() > LAND_AT ? ((int64_t)relief[LAND_AT] & LAND_MASK) : 0;
	if (bits == 0) {
		return 1.0;
	}
	double to_land = INF;
	for (int k = 0; k < 9; k++) {
		if ((bits & (1 << k)) == 0) {
			continue;
		}
		Vector2 middle((k % 3 - 1) * GRID, -(k / 3 - 1) * GRID);
		Vector2 outside = ((local - middle).abs() - Vector2(1, 1) * (float)GRID * 0.5f).max(Vector2(0, 0));
		to_land = gmin(to_land, outside.length());
	}
	if (to_land >= EDGE_WANDER + RELIEF_STEP + LAND_FADE) {
		return 1.0;
	}
	return gsmooth(RELIEF_STEP, RELIEF_STEP + LAND_FADE, to_land - edge_reach(world));
}

double hill_height(const Floats &relief, Vector2 local) {
	if (relief.size() < 11 || relief[2] < 0.0) {
		return 0.0;
	}
	Vector2 world(relief[0] + local.x, relief[1] + local.y);
	double mask = gsmooth(RELIEF_FLAT + relief_noise(world * 0.19f) * 0.6, RELIEF_FULL, local.length());
	if (mask <= 0.0) {
		return 0.0;
	}
	double u = gsmooth(0.0, 1.0, std::fabs((double)local.x) / 8.0);
	double v = gsmooth(0.0, 1.0, std::fabs((double)local.y) / 8.0);
	double across = local.x >= 0.0f ? relief[5] : relief[3];
	double along = local.y >= 0.0f ? relief[6] : relief[4];
	double corner = local.x >= 0.0f ? (local.y >= 0.0f ? relief[9] : relief[8]) : (local.y >= 0.0f ? relief[10] : relief[7]);
	double rise = relief[2] * (1.0 - u) * (1.0 - v) + across * u * (1.0 - v) + along * (1.0 - u) * v + corner * u * v;
	if (rise <= 0.0) {
		return 0.0;
	}
	double swell = relief_noise(world * 0.043f) * 0.6 + relief_noise(world * 0.11f) * 0.28 + relief_noise(world * 0.29f) * 0.12;
	double shape = 0.05 + gsmooth(0.3, 0.72, swell) * 0.15 + knolls(world);
	return rise * mask * shape * land_fade(relief, local, world) * (1.0 - way_cover(relief, local));
}

double relief_height(const Floats &relief, Vector2 local) {
	if (relief.size() < 11) {
		return 0.0;
	}
	return hill_height(relief, local) + lift_height(relief, local);
}

double shoulder_height(const Floats &edge, Vector2 local) {
	double room = gsmooth(SHOULDER_PLAY_X, SHOULDER_PLAY_Y, local.length());
	if (room <= 0.0) {
		return 0.0;
	}
	double from_side[4] = { (double)local.x + 8.0, (double)local.y + 8.0, 8.0 - local.x, 8.0 - local.y };
	double sag = 0.0;
	double rise = 0.0;
	double reach = edge.size() > SHOULDER_SIZE ? edge[SHOULDER_SIZE] : SHOULDER_REACH;
	for (int side = 0; side < 4; side++) {
		double from = from_side[side];
		if (from >= reach) {
			continue;
		}
		double along = gclamp(((side % 2 == 0 ? (double)local.y : (double)local.x) + GRID / 2.0) / EDGE_STEP, 0.0, EDGE_LATTICE - 1.0);
		int64_t low = gmini(gfloori(along), EDGE_LATTICE - 2);
		int64_t at = SHOULDER_AT + side * EDGE_LATTICE + low;
		double value = glerp(edge[at], edge[at + 1], gsmooth(0.0, 1.0, along - low));
		if (value == 0.0) {
			continue;
		}
		value *= 1.0 - gsmooth(0.0, reach, gmax(from, 0.0));
		sag = gmin(sag, value);
		rise = gmax(rise, value);
	}
	return (sag + rise) * room;
}

double ease_weight(const Floats &edge, Vector2 local) {
	int64_t bits = (int64_t)edge[EDGE_BITS];
	double to_land = INF;
	for (int k = 0; k < 9; k++) {
		if ((bits & (1 << k)) == 0) {
			continue;
		}
		Vector2 middle((k % 3 - 1) * GRID, -(k / 3 - 1) * GRID);
		Vector2 outside = ((local - middle).abs() - Vector2(1, 1) * (float)GRID * 0.5f).max(Vector2(0, 0));
		to_land = gmin(to_land, outside.length());
	}
	if (to_land == INF) {
		return 0.0;
	}
	Vector2 world(edge[0] + local.x, edge[1] + local.y);
	double past = to_land - edge_reach(world);
	double weight = 1.0;
	if (past > 0.0) {
		double room = gmax((double)local.length() - PLAY_RADIUS, 0.0);
		weight = room <= 0.0 ? 0.0 : 1.0 - gsmooth(0.0, 1.0, past / (past + room));
		weight *= 1.0 - gsmooth(EASE_REACH - 4.0, EASE_REACH, past);
	}
	int64_t mask = (int64_t)edge[EDGE_MASK];
	if (mask != 0 && weight > 0.0) {
		for (int k = 0; k < 9; k++) {
			if ((mask & (1 << k)) == 0) {
				continue;
			}
			Vector2 middle((k % 3 - 1) * GRID, -(k / 3 - 1) * GRID);
			Vector2 outside = ((local - middle).abs() - Vector2(1, 1) * (float)GRID * 0.5f).max(Vector2(0, 0));
			weight *= gsmooth(0.0, EASE_TAPER, outside.length());
		}
	}
	return weight;
}

double edge_target(const Floats &edge, Vector2 local) {
	double fx = gclamp(((double)local.x + 8.0) / EDGE_STEP, 0.0, EDGE_LATTICE - 1);
	double fy = gclamp(((double)local.y + 8.0) / EDGE_STEP, 0.0, EDGE_LATTICE - 1);
	int64_t i0 = gmini(gfloori(fx), EDGE_LATTICE - 2);
	int64_t j0 = gmini(gfloori(fy), EDGE_LATTICE - 2);
	double tx = fx - i0;
	double ty = fy - j0;
	auto at = [&](int64_t i, int64_t j) { return edge[2 + j * EDGE_LATTICE + i]; };
	return glerp(glerp(at(i0, j0), at(i0 + 1, j0), tx), glerp(at(i0, j0 + 1), at(i0 + 1, j0 + 1), tx), ty);
}

int64_t hedge_lattice_bits(int64_t x, int64_t y) {
	// GDScript's ints are 64 bits and wrap: the products are taken as the engine takes them, then masked.
	uint64_t h = ((uint64_t)x * 374761393ull + (uint64_t)y * 668265263ull) & 0xFFFFFFFFull;
	h = ((h ^ (h >> 13)) * 1274126177ull) & 0xFFFFFFFFull;
	h = h ^ (h >> 16);
	return (int64_t)h;
}

double hedge_lattice(int64_t x, int64_t y) {
	return (double)(hedge_lattice_bits(x, y) & 0xFFFFFF) / (double)0xFFFFFF;
}

} // namespace

double edge_reach(Vector2 p) {
	double n = edge_noise(p * 0.19f) * 0.7 + edge_noise(p * 0.71f + Vector2(17.0, 5.0)) * 0.3;
	return EDGE_WANDER * gsmooth(0.18, 0.82, n);
}

double cliff_noise(Vector2 p) {
	return edge_noise(p * 0.045f) * 0.35 + edge_noise(p * 0.27f + Vector2(-11.0, 23.0)) * 0.40 + edge_noise(p * 0.55f + Vector2(5.0, -17.0)) * 0.25;
}

// TerrainFacts.grid_height(): the grid edge of a room whose floor is the ground's (docs/tasks/height-field/SPEC.md section 2):
// the room's map origin (2), its floor (1), then GRID_COUNT x GRID_COUNT heights over that floor, RELIEF_STEP apart, read
// bilinear and clamped at the lattice's edge.
constexpr int GRID_REACH = 9;
constexpr int GRID_COUNT = 2 * GRID_REACH + 1;
constexpr int GRID_AT = 3;
constexpr int GRID_EDGE_SIZE = GRID_AT + GRID_COUNT * GRID_COUNT;

double grid_height(const Floats &edge, Vector2 local) {
	Vector2 p = (local / (float)RELIEF_STEP) + Vector2(1.0f, 1.0f) * (float)GRID_REACH;
	Vector2 corner = p.floor();
	Vector2 f = p - corner;
	int x0 = (int)gclamp((double)(int)corner.x, 0.0, (double)(GRID_COUNT - 1));
	int z0 = (int)gclamp((double)(int)corner.y, 0.0, (double)(GRID_COUNT - 1));
	int x1 = x0 + 1 < GRID_COUNT - 1 ? x0 + 1 : GRID_COUNT - 1;
	int z1 = z0 + 1 < GRID_COUNT - 1 ? z0 + 1 : GRID_COUNT - 1;
	double top = glerp(edge[GRID_AT + z0 * GRID_COUNT + x0], edge[GRID_AT + z0 * GRID_COUNT + x1], (double)f.x);
	double bottom = glerp(edge[GRID_AT + z1 * GRID_COUNT + x0], edge[GRID_AT + z1 * GRID_COUNT + x1], (double)f.x);
	return glerp(top, bottom, (double)f.y);
}

double native_cell_hash(int64_t a, int64_t b) {
	return edge_hash_f(a, b);
}

double native_lattice24(int64_t x, int64_t y) {
	return hedge_lattice(x, y);
}

double ground_height(const Floats &relief, const Floats &edge, Vector2 local) {
	if (edge.size() == GRID_EDGE_SIZE) {
		return grid_height(edge, local);
	}
	double own = relief_height(relief, local);
	if (edge.size() < EDGE_SIZE) {
		return own;
	}
	double cover = way_cover(relief, local);
	if (edge.size() >= SHOULDER_SIZE) {
		own += shoulder_height(edge, local) * (1.0 - cover);
	}
	double weight = ease_weight(edge, local);
	weight *= 1.0 - cover * (1.0 - gsmooth(WAY_LAND_LINE_X, WAY_LAND_LINE_Y, weight));
	if (weight <= 0.0) {
		return own;
	}
	return glerp(own, edge_target(edge, local), weight);
}

double drawn_height(const Floats &relief, const Floats &edge, Vector2 at) {
	double step = RELIEF_STEP;
	double x0 = -8.0 + std::floor(((double)at.x + 8.0) / step) * step;
	double z0 = -8.0 + std::floor(((double)at.y + 8.0) / step) * step;
	double fx = ((double)at.x - x0) / step;
	double fz = ((double)at.y - z0) / step;
	double a = ground_height(relief, edge, Vector2(x0, z0));
	double c = ground_height(relief, edge, Vector2(x0 + step, z0 + step));
	if (fx >= fz) {
		double b = ground_height(relief, edge, Vector2(x0 + step, z0));
		return a + fx * (b - a) + fz * (c - b);
	}
	double d = ground_height(relief, edge, Vector2(x0, z0 + step));
	return a + fz * (d - a) + fx * (c - d);
}

double hedge_noise(Vector2 p) {
	int64_t x = gfloori(p.x);
	int64_t y = gfloori(p.y);
	Vector2 f((double)p.x - x, (double)p.y - y);
	f = f * f * (Vector2(3.0, 3.0) - f * 2.0f);
	double near = glerp(hedge_lattice(x, y), hedge_lattice(x + 1, y), f.x);
	double far = glerp(hedge_lattice(x, y + 1), hedge_lattice(x + 1, y + 1), f.x);
	return glerp(near, far, f.y) * 2.0 - 1.0;
}

} // namespace nb
